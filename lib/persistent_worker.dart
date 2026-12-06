import 'dart:async';
import 'dart:isolate';

import 'package:dart_engineering_lab/isolate_math.dart';

/// Supported task identifiers for [PersistentWorker].
enum WorkerTaskType { square, sumOfSquares, countPrimes, fail }

/// Educational persistent background worker backed by a single long-lived [Isolate].
///
/// Key concepts demonstrated:
/// 1. Spawning one worker isolate and reusing it for multiple tasks.
/// 2. Waiting for the worker's [SendPort] handshake via [Completer].
/// 3. Correlating requests and responses with a task ID and per-task [Completer].
/// 4. Bounded waiting using [Future.timeout] without double-completing.
/// 5. Graceful shutdown by signaling the worker and closing [ReceivePort]s.
///
/// Educational vs. production note:
/// This class intentionally avoids framework complexity. A production worker
/// pool would additionally handle:
/// - Crash recovery (`Isolate.addOnExitListener` / `addErrorListener` + restart)
/// - Bounded queues / backpressure when too many tasks are submitted
/// - Explicit task cancellation tokens
/// - `TransferableTypedData` for large binary payloads
class PersistentWorker {
  PersistentWorker._({
    required Isolate isolate,
    required ReceivePort responsePort,
    required SendPort workerSendPort,
  }) : _isolate = isolate,
       _responsePort = responsePort,
       _workerSendPort = workerSendPort {
    _responseSub = _responsePort.listen(_handleWorkerMessage);
  }

  final Isolate _isolate;
  final ReceivePort _responsePort;
  final SendPort _workerSendPort;
  late final StreamSubscription<dynamic> _responseSub;

  final Map<int, Completer<Object?>> _pending = {};
  int _nextTaskId = 0;
  bool _isClosed = false;

  /// Whether [shutdown] has already been called.
  bool get isClosed => _isClosed;

  /// Spawns the worker isolate and waits for its [SendPort] handshake.
  static Future<PersistentWorker> spawn({
    Duration startupTimeout = const Duration(seconds: 5),
  }) async {
    final handshakePort = ReceivePort();
    final readyCompleter = Completer<SendPort>();

    late final StreamSubscription<dynamic> handshakeSub;
    handshakeSub = handshakePort.listen((message) {
      if (message is SendPort && !readyCompleter.isCompleted) {
        readyCompleter.complete(message);
      }
    });

    Isolate? isolate;
    try {
      isolate = await Isolate.spawn(
        _workerEntryPoint,
        handshakePort.sendPort,
        debugName: 'persistent_worker',
      );
      final workerSendPort = await readyCompleter.future.timeout(
        startupTimeout,
      );
      await handshakeSub.cancel();
      handshakePort.close();

      return PersistentWorker._(
        isolate: isolate,
        responsePort: ReceivePort(),
        workerSendPort: workerSendPort,
      );
    } catch (e) {
      await handshakeSub.cancel();
      handshakePort.close();
      isolate?.kill(priority: Isolate.immediate);
      rethrow;
    }
  }

  /// Sends a numerical or CPU-bound task to the persistent worker.
  Future<int> runTask(
    WorkerTaskType type,
    int input, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    if (_isClosed) {
      return Future<int>.error(
        StateError('Cannot submit task: PersistentWorker is shut down.'),
      );
    }

    final taskId = _nextTaskId++;
    final completer = Completer<Object?>();
    _pending[taskId] = completer;

    _workerSendPort.send(<String, Object?>{
      'type': 'task',
      'id': taskId,
      'taskType': type.name,
      'input': input,
      'replyPort': _responsePort.sendPort,
    });

    return completer.future
        .timeout(
          timeout,
          onTimeout: () {
            // Remove the pending entry so a late worker reply does not
            // attempt to complete an already timed-out operation.
            _pending.remove(taskId);
            throw TimeoutException(
              'Worker task $taskId (${type.name}) exceeded $timeout',
              timeout,
            );
          },
        )
        .then((value) => value as int);
  }

  void _handleWorkerMessage(dynamic message) {
    if (message is! Map<Object?, Object?>) return;

    final id = message['id'] as int?;
    if (id == null) return;

    final completer = _pending.remove(id);
    if (completer == null || completer.isCompleted) return;

    final ok = message['ok'] as bool? ?? false;
    if (ok) {
      completer.complete(message['result']);
    } else {
      final errorMessage =
          message['error'] as String? ?? 'Unknown worker error';
      completer.completeError(StateError(errorMessage));
    }
  }

  /// Gracefully shuts down the worker by asking it to close its [ReceivePort],
  /// cancels pending tasks, and closes the main isolate's response port.
  Future<void> shutdown() async {
    if (_isClosed) return;
    _isClosed = true;

    for (final completer in _pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('PersistentWorker shut down before task completed.'),
        );
      }
    }
    _pending.clear();

    // Ask the worker isolate to close its ReceivePort so it exits cleanly.
    final exitPort = ReceivePort();
    _isolate.addOnExitListener(exitPort.sendPort);
    _workerSendPort.send(const <String, Object?>{'type': 'shutdown'});

    try {
      await exitPort.first.timeout(const Duration(seconds: 2));
    } on TimeoutException {
      _isolate.kill(priority: Isolate.immediate);
    } finally {
      exitPort.close();
      await _responseSub.cancel();
      _responsePort.close();
    }
  }

  static void _workerEntryPoint(SendPort handshakeSendPort) {
    final workerReceivePort = ReceivePort();
    handshakeSendPort.send(workerReceivePort.sendPort);

    workerReceivePort.listen((dynamic message) {
      if (message is! Map<Object?, Object?>) return;

      final type = message['type'] as String?;
      if (type == 'shutdown') {
        workerReceivePort.close();
        return;
      }

      if (type != 'task') return;

      final id = message['id'] as int;
      final taskName = message['taskType'] as String;
      final input = message['input'] as int;
      final replyPort = message['replyPort'] as SendPort;

      try {
        final result = _executeTask(taskName, input);
        replyPort.send(<String, Object?>{
          'id': id,
          'ok': true,
          'result': result,
        });
      } catch (e) {
        replyPort.send(<String, Object?>{
          'id': id,
          'ok': false,
          'error': e.toString(),
        });
      }
    });
  }

  static int _executeTask(String taskName, int input) {
    if (taskName == WorkerTaskType.square.name) {
      return input * input;
    }
    if (taskName == WorkerTaskType.sumOfSquares.name) {
      return sumOfSquares(input);
    }
    if (taskName == WorkerTaskType.countPrimes.name) {
      return countPrimesUpTo(input);
    }
    if (taskName == WorkerTaskType.fail.name) {
      throw ArgumentError('Simulated worker failure for input $input');
    }
    throw ArgumentError('Unsupported task: $taskName');
  }
}
