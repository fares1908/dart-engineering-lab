/// Module 04 — Example 02: Two-Way Isolate Communication
///
/// Purpose:
/// Extend one-way messaging to two-way communication: Main sends a request to
/// the Worker, and the Worker processes it and replies back to Main.
///
/// New APIs / Concepts Introduced:
/// - Two-way messaging: Worker creates its own `ReceivePort` so Main can send
///   requests to it after spawning.
/// - Per-message reply port or shared port: Worker sends its `SendPort` to Main,
///   then Main sends `(value, replyPort)` or a task message.
///
/// Expected Output:
/// ```text
/// Main: received worker SendPort
/// Main: sending 7 to worker
/// Worker: doubling 7
/// Main: received result -> 14
/// Main & Worker ports closed cleanly.
/// ```
///
/// Execution Order Explanation:
/// 1. Main opens `mainReceivePort` and spawns `_worker`.
/// 2. `_worker` creates `workerReceivePort` and sends `workerReceivePort.sendPort`
///    to Main.
/// 3. Main receives `workerSendPort`, sends a task `{value: 7, replyPort: ...}`
///    plus a `shutdown` signal.
/// 4. `_worker` computes `7 * 2`, sends `14` back, then closes its `ReceivePort`
///    on `shutdown` so both isolates terminate cleanly.
///
/// Common Mistakes:
/// - Calling `await receivePort.first` and then trying to `listen()` on the same
///   `ReceivePort`! A `ReceivePort` is a single-subscription stream — use
///   `StreamIterator` or `.listen()` when reading multiple messages.
///
/// Realistic Flutter Use Case:
/// Sending search queries from a Flutter search bar to an index held in a
/// background isolate and receiving matching IDs back.
library;

import 'dart:async';
import 'dart:isolate';

void _worker(SendPort mainSendPort) {
  final workerReceivePort = ReceivePort();
  // Step 1: Send worker's SendPort so main can talk to us.
  mainSendPort.send(workerReceivePort.sendPort);

  workerReceivePort.listen((dynamic message) {
    if (message == 'shutdown') {
      workerReceivePort.close();
      return;
    }

    if (message is Map<String, Object?>) {
      final value = message['value'] as int;
      final replyPort = message['replyPort'] as SendPort;
      print('Worker: doubling $value');
      replyPort.send(value * 2);
    }
  });
}

Future<void> main() async {
  final mainReceivePort = ReceivePort();
  await Isolate.spawn(_worker, mainReceivePort.sendPort);

  // Use StreamIterator because ReceivePort is a single-subscription stream.
  final iterator = StreamIterator<dynamic>(mainReceivePort);
  await iterator.moveNext();
  final workerSendPort = iterator.current as SendPort;
  print('Main: received worker SendPort');

  final replyPort = ReceivePort();
  print('Main: sending 7 to worker');
  workerSendPort.send(<String, Object?>{
    'value': 7,
    'replyPort': replyPort.sendPort,
  });

  final result = await replyPort.first;
  print('Main: received result -> $result');

  // Clean shutdown: tell worker to close its port, and close ours.
  workerSendPort.send('shutdown');
  replyPort.close();
  await iterator.cancel();
  mainReceivePort.close();
  print('Main & Worker ports closed cleanly.');
}
