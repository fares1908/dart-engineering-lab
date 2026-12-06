/// Module 04 — Example 01: One-Way Isolate Communication
///
/// Purpose:
/// Demonstrate the smallest possible manual isolate communication using
/// `Isolate.spawn`, `ReceivePort`, and `SendPort` in one direction
/// (Worker Isolate -> Main Isolate).
///
/// New APIs / Concepts Introduced:
/// - `ReceivePort`: opens a mailbox on an isolate to receive messages as a Stream.
/// - `SendPort`: the write-only handle (`receivePort.sendPort`) safe to pass
///   across isolates to send messages back to that `ReceivePort`.
/// - `Isolate.spawn(entryPoint, message)`: starts a new isolate running a
///   top-level or static function with one initial argument.
///
/// Expected Output:
/// ```text
/// Main: spawning worker...
/// Worker: sending greeting to main
/// Main: received -> Hello from Worker Isolate!
/// Main: closed ReceivePort cleanly.
/// ```
///
/// Execution Order Explanation:
/// 1. Main creates `receivePort` and spawns `_worker`, passing `receivePort.sendPort`.
/// 2. Worker runs `_worker`, sends a String back via `sendPort.send(...)`, and exits.
/// 3. Main `await`s `receivePort.first`, prints the greeting, and closes
///    `receivePort` so the Dart process can terminate.
///
/// Common Mistakes:
/// - Forgetting to call `receivePort.close()`. An open `ReceivePort` keeps the
///   isolate alive and causes the Dart program or test to hang forever!
/// - Trying to pass an instance closure capturing non-sendable state into
///   `Isolate.spawn` instead of a top-level/static entry point.
///
/// Realistic Flutter Use Case:
/// Spawning a background isolate for a fire-and-forget log export or file
/// compression task that notifies the UI once finished.
library;

import 'dart:isolate';

void _worker(SendPort mainSendPort) {
  print('Worker: sending greeting to main');
  mainSendPort.send('Hello from Worker Isolate!');
}

Future<void> main() async {
  final receivePort = ReceivePort();

  print('Main: spawning worker...');
  await Isolate.spawn(_worker, receivePort.sendPort);

  final message = await receivePort.first;
  print('Main: received -> $message');

  // Always close ReceivePort when no more messages are expected.
  receivePort.close();
  print('Main: closed ReceivePort cleanly.');
}
