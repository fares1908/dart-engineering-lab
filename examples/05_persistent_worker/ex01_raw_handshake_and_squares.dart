/// Module 05 — Example 01: Raw Handshake & Squaring Integers on a Persistent Worker
///
/// Shows how to spawn ONE worker isolate, distinguish `Isolate.spawn` returning
/// (isolate created) from `Completer<SendPort>` completing (application-level
/// worker ready), send multiple integers to square, and shut down cleanly.
library;

import 'dart:async';
import 'dart:isolate';

void _squareWorkerEntry(SendPort mainSendPort) {
  // Initialization happens before advertising readiness.
  final workerPort = ReceivePort();
  mainSendPort.send(workerPort.sendPort);

  workerPort.listen((Object? message) {
    if (message == 'shutdown') {
      workerPort.close();
      return;
    }
    if (message is int) {
      mainSendPort.send(message * message);
    }
  });
}

Future<void> main() async {
  final mainPort = ReceivePort();
  final readyCompleter = Completer<SendPort>();
  final results = <int>[];
  final allResultsDone = Completer<void>();

  const inputs = [2, 5, 9];

  late final StreamSubscription<Object?> sub;
  sub = mainPort.listen((Object? message) {
    if (message is SendPort && !readyCompleter.isCompleted) {
      readyCompleter.complete(message);
    } else if (message is int) {
      results.add(message);
      if (results.length == inputs.length && !allResultsDone.isCompleted) {
        allResultsDone.complete();
      }
    }
  });

  await Isolate.spawn(_squareWorkerEntry, mainPort.sendPort);
  print(
    '1. Isolate.spawn completed (OS isolate exists; awaiting handshake)...',
  );

  final workerSendPort = await readyCompleter.future;
  print('2. Application handshake complete! Received worker SendPort.');

  for (final n in inputs) {
    workerSendPort.send(n);
  }

  await allResultsDone.future;
  print('3. Squared results from reused worker: $results');

  workerSendPort.send('shutdown');
  await sub.cancel();
  mainPort.close();
  print('4. Graceful shutdown complete.');
}
