import 'dart:async';
import 'dart:isolate';

import 'package:dart_engineering_lab/frame_budget.dart';
import 'package:test/test.dart';

void _oneWayWorker(SendPort mainSendPort) {
  mainSendPort.send('hello-from-isolate');
}

void _twoWayWorker(SendPort mainSendPort) {
  final workerPort = ReceivePort();
  mainSendPort.send(workerPort.sendPort);

  workerPort.listen((Object? message) {
    if (message == 'stop') {
      workerPort.close();
      return;
    }
    if (message is int) {
      mainSendPort.send(message * 3);
    }
  });
}

void main() {
  group('Module 04 — Isolates', () {
    test('Isolate.run keeps memory isolated from Main Isolate', () async {
      final list = <int>[1, 2, 3];

      final workerCopy = await Isolate.run(() {
        list.add(42);
        return list;
      });

      expect(workerCopy, [1, 2, 3, 42]);
      expect(list, [1, 2, 3]);
    });

    test('Isolate.run computes primes accurately', () async {
      expect(await Isolate.run(() => countPrimesUpTo(100)), 25);
    });

    test('supports one-way SendPort/ReceivePort messaging', () async {
      final port = ReceivePort();
      addTearDown(port.close);

      await Isolate.spawn(_oneWayWorker, port.sendPort);
      expect(await port.first, 'hello-from-isolate');
    });

    test('supports two-way SendPort exchange and clean teardown', () async {
      final mainPort = ReceivePort();
      await Isolate.spawn(_twoWayWorker, mainPort.sendPort);

      final iterator = StreamIterator<Object?>(mainPort);
      expect(await iterator.moveNext(), isTrue);
      final workerSendPort = iterator.current as SendPort;

      workerSendPort.send(5);
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current, 15);

      workerSendPort.send('stop');
      await iterator.cancel();
      mainPort.close();
    });
  });
}
