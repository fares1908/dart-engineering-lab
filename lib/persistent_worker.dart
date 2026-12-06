import 'dart:async';
import 'dart:isolate';

/// Educational persistent background worker that stays alive across multiple
/// integer-squaring tasks.
///
/// Key concepts demonstrated:
/// 1. Spawning one long-lived worker isolate with [Isolate.spawn].
/// 2. Exchanging [SendPort] handles between Main and Worker isolates.
/// 3. Using [Completer<SendPort>] to distinguish isolate creation from
///    application-level worker readiness.
/// 4. Sending multiple sequential integer tasks and receiving their squares.
/// 5. Graceful shutdown and closing all [ReceivePort]s cleanly.
///
/// Educational scope & limitations:
/// - Handles one active task at a time; concurrent out-of-order requests
///   require request correlation (e.g., task IDs), which is a future topic.
/// - Production worker infrastructure would also cover worker pools, crash
///   recovery, backpressure, and cancellation tokens.
class SquareWorker {
  SquareWorker._(this._mainPort) {
    _subscription = _mainPort.listen(_handleWorkerMessage);
  }

  static const String _shutdownSignal = '__shutdown__';

  final ReceivePort _mainPort;
  late final StreamSubscription<Object?> _subscription;
  final Completer<SendPort> _readyCompleter = Completer<SendPort>();

  late final Isolate _isolate;
  late final SendPort _workerSendPort;
  Completer<int>? _activeTask;
  Future<void>? _shutdownFuture;

  /// Whether [shutdown] has been called on this worker.
  bool get isClosed => _shutdownFuture != null;

  /// Whether the worker is currently waiting for an in-flight task result.
  bool get isBusy => _activeTask != null;

  /// Spawns the worker isolate and waits until its [SendPort] handshake
  /// completes.
  static Future<SquareWorker> spawn({
    Duration startupTimeout = const Duration(seconds: 5),
  }) async {
    final mainPort = ReceivePort();
    final worker = SquareWorker._(mainPort);

    var spawned = false;
    try {
      worker._isolate = await Isolate.spawn(
        _workerEntryPoint,
        mainPort.sendPort,
        debugName: 'square_worker',
      );
      spawned = true;
      worker._workerSendPort = await worker._readyCompleter.future.timeout(
        startupTimeout,
      );
      return worker;
    } catch (e) {
      if (spawned) {
        worker._isolate.kill(priority: Isolate.immediate);
      }
      await worker._subscription.cancel();
      mainPort.close();
      rethrow;
    }
  }

  /// Sends [value] to the persistent worker isolate and awaits `value * value`.
  ///
  /// Throws [StateError] if the worker has shut down or if another task is
  /// currently in flight (request correlation is intentionally outside this
  /// basic educational implementation).
  Future<int> square(int value) {
    if (isClosed) {
      return Future<int>.error(
        StateError('Cannot submit task: SquareWorker is already shut down.'),
      );
    }
    if (_activeTask != null) {
      return Future<int>.error(
        StateError(
          'SquareWorker handles one task at a time; concurrent request '
          'correlation is a future topic.',
        ),
      );
    }

    final completer = Completer<int>();
    _activeTask = completer;
    _workerSendPort.send(value);
    return completer.future;
  }

  void _handleWorkerMessage(Object? message) {
    if (message is SendPort && !_readyCompleter.isCompleted) {
      _readyCompleter.complete(message);
      return;
    }

    if (message is int) {
      final task = _activeTask;
      _activeTask = null;
      if (task != null && !task.isCompleted) {
        task.complete(message);
      }
    }
  }

  /// Asks the worker isolate to close its [ReceivePort], cleans up the main
  /// isolate's [ReceivePort], and waits for clean termination.
  /// Repeated calls share the same cleanup future.
  Future<void> shutdown() => _shutdownFuture ??= _shutdown();

  Future<void> _shutdown() async {
    final pending = _activeTask;
    _activeTask = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(
        StateError('SquareWorker shut down before task completed.'),
      );
    }

    final exitPort = ReceivePort();
    _isolate.addOnExitListener(exitPort.sendPort);
    _workerSendPort.send(_shutdownSignal);

    try {
      await exitPort.first.timeout(const Duration(seconds: 2));
    } on TimeoutException {
      _isolate.kill(priority: Isolate.immediate);
    } finally {
      exitPort.close();
      await _subscription.cancel();
      _mainPort.close();
    }
  }

  static void _workerEntryPoint(SendPort mainSendPort) {
    // Worker setup happens before advertising readiness.
    final workerPort = ReceivePort();
    mainSendPort.send(workerPort.sendPort);

    workerPort.listen((Object? message) {
      if (message == _shutdownSignal) {
        workerPort.close();
        return;
      }
      if (message is int) {
        mainSendPort.send(message * message);
      }
    });
  }
}
