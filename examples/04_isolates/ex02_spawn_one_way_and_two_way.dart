/// Module 04 — Example 02: Isolate.spawn One-Way & Two-Way Communication
///
/// Demonstrates manual isolate communication with `Isolate.spawn`,
/// `ReceivePort`, and `SendPort`, including proper port cleanup.
library;

import 'dart:async';
import 'dart:isolate';

void _oneWayWorker(SendPort mainSendPort) {
  mainSendPort.send('One-way ping from worker!');
}

void _twoWayWorker(SendPort mainSendPort) {
  final workerPort = ReceivePort();
  // Send worker's SendPort to Main so Main can send requests back.
  mainSendPort.send(workerPort.sendPort);

  workerPort.listen((Object? message) {
    if (message == 'stop') {
      workerPort.close();
      return;
    }
    if (message is int) {
      mainSendPort.send(message * 10);
    }
  });
}

Future<void> main() async {
  // Part 1: One-way communication.
  final oneWayPort = ReceivePort();
  await Isolate.spawn(_oneWayWorker, oneWayPort.sendPort);
  final greeting = await oneWayPort.first;
  oneWayPort.close();
  print('Part 1 (one-way): $greeting');

  // Part 2: Two-way communication.
  final mainPort = ReceivePort();
  await Isolate.spawn(_twoWayWorker, mainPort.sendPort);

  final iterator = StreamIterator<Object?>(mainPort);
  await iterator.moveNext();
  final workerSendPort = iterator.current as SendPort;

  workerSendPort.send(7);
  await iterator.moveNext();
  print('Part 2 (two-way): worker returned ${iterator.current}');

  workerSendPort.send('stop');
  await iterator.cancel();
  mainPort.close();
  print('Ports closed cleanly.');
}
