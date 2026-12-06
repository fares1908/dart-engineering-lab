import 'dart:async';
import 'dart:isolate';

import 'package:test/test.dart';

void _oneWayWorker(SendPort mainSendPort) {
  mainSendPort.send('ping-from-worker');
}

void _twoWayWorker(SendPort mainSendPort) {
  final workerPort = ReceivePort();
  mainSendPort.send(workerPort.sendPort);

  workerPort.listen((dynamic message) {
    if (message == 'stop') {
      workerPort.close();
      return;
    }
    if (message is Map<String, Object?>) {
      final n = message['n'] as int;
      final replyPort = message['replyPort'] as SendPort;
      replyPort.send(n * 10);
    }
  });
}

void main() {
  group('Module 04 — Isolate Communication', () {
    test('supports one-way SendPort/ReceivePort communication', () async {
      final port = ReceivePort();
      addTearDown(port.close);

      await Isolate.spawn(_oneWayWorker, port.sendPort);
      final received = await port.first;

      expect(received, 'ping-from-worker');
    });

    test('supports two-way handshake and request-reply', () async {
      final mainPort = ReceivePort();
      await Isolate.spawn(_twoWayWorker, mainPort.sendPort);

      final iterator = StreamIterator<dynamic>(mainPort);
      expect(await iterator.moveNext(), isTrue);
      final workerSendPort = iterator.current as SendPort;

      final replyPort = ReceivePort();
      workerSendPort.send(<String, Object?>{
        'n': 6,
        'replyPort': replyPort.sendPort,
      });

      final answer = await replyPort.first;
      expect(answer, 60);

      workerSendPort.send('stop');
      replyPort.close();
      await iterator.cancel();
      mainPort.close();
    });
  });
}
