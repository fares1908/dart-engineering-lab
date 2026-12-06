/// Module 04 — Example 03: Worker Initialization & Handshake
///
/// Purpose:
/// Show a clean isolate initialization handshake where the worker performs setup
/// (e.g., loading an in-memory lookup table) BEFORE announcing it is ready by
/// sending its `SendPort` to the Main Isolate.
///
/// New APIs / Concepts Introduced:
/// - Initialization Handshake: worker completes startup setup first, then sends
///   a readiness payload `(workerSendPort, metadata)` back to Main.
/// - Encapsulating a worker client class (`GreeterClient`) around the handshake.
///
/// Expected Output:
/// ```text
/// Main: waiting for worker initialization handshake...
/// Worker: initializing lookup table...
/// Main: handshake complete! Worker status = "ready (3 entries)"
/// Main: worker response -> Greeting for Alice [verified]
/// Main: worker closed.
/// ```
///
/// Execution Order Explanation:
/// 1. Main spawns `_workerEntry` and awaits the handshake message.
/// 2. Worker runs synchronous initialization first, creates `workerPort`, and
///    sends `{sendPort, status}` only after initialization succeeds.
/// 3. Main can now safely send requests knowing worker state is initialized.
/// 4. Main sends a request, receives the response, and closes everything cleanly.
///
/// Common Mistakes:
/// - Sending messages before the worker finishes initializing or assuming
///   `Isolate.spawn` returning means the worker's `ReceivePort` is ready.
///   `Isolate.spawn` completes when the isolate starts, NOT after your setup!
///
/// Realistic Flutter Use Case:
/// Opening an encrypted SQLite/isar database or loading ML model weights in a
/// background isolate and waiting until initialization finishes before querying.
library;

import 'dart:async';
import 'dart:isolate';

void _workerEntry(SendPort handshakePort) {
  print('Worker: initializing lookup table...');
  final verifiedUsers = <String>{'Alice', 'Bob', 'Charlie'};

  final workerReceivePort = ReceivePort();
  handshakePort.send(<String, Object?>{
    'sendPort': workerReceivePort.sendPort,
    'status': 'ready (${verifiedUsers.length} entries)',
  });

  workerReceivePort.listen((dynamic message) {
    if (message == 'close') {
      workerReceivePort.close();
      return;
    }

    if (message is Map<String, Object?>) {
      final name = message['name'] as String;
      final replyPort = message['replyPort'] as SendPort;
      final tag = verifiedUsers.contains(name) ? 'verified' : 'guest';
      replyPort.send('Greeting for $name [$tag]');
    }
  });
}

Future<void> main() async {
  final handshakePort = ReceivePort();

  print('Main: waiting for worker initialization handshake...');
  await Isolate.spawn(_workerEntry, handshakePort.sendPort);

  final handshake = await handshakePort.first as Map<Object?, Object?>;
  handshakePort.close();

  final workerSendPort = handshake['sendPort'] as SendPort;
  final status = handshake['status'] as String;
  print('Main: handshake complete! Worker status = "$status"');

  final replyPort = ReceivePort();
  workerSendPort.send(<String, Object?>{
    'name': 'Alice',
    'replyPort': replyPort.sendPort,
  });

  final response = await replyPort.first;
  print('Main: worker response -> $response');

  replyPort.close();
  workerSendPort.send('close');
  print('Main: worker closed.');
}
