import 'dart:async';

import 'package:dart_engineering_lab/persistent_worker.dart';
import 'package:test/test.dart';

void main() {
  group('Module 06 — PersistentWorker', () {
    test('reuses a single worker isolate across multiple tasks', () async {
      final worker = await PersistentWorker.spawn();
      addTearDown(worker.shutdown);

      final r1 = await worker.runTask(WorkerTaskType.square, 9);
      final r2 = await worker.runTask(WorkerTaskType.sumOfSquares, 5);
      final r3 = await worker.runTask(WorkerTaskType.countPrimes, 100);

      expect(r1, 81);
      expect(r2, 55);
      expect(r3, 25);
    });

    test('handles concurrent tasks on the same worker cleanly', () async {
      final worker = await PersistentWorker.spawn();
      addTearDown(worker.shutdown);

      final results = await Future.wait([
        worker.runTask(WorkerTaskType.square, 3),
        worker.runTask(WorkerTaskType.square, 4),
        worker.runTask(WorkerTaskType.countPrimes, 50),
      ]);

      expect(results, [9, 16, 15]);
    });

    test('propagates worker errors without killing the worker', () async {
      final worker = await PersistentWorker.spawn();
      addTearDown(worker.shutdown);

      await expectLater(
        worker.runTask(WorkerTaskType.fail, -1),
        throwsStateError,
      );

      // Worker remains alive for subsequent tasks.
      expect(await worker.runTask(WorkerTaskType.square, 6), 36);
    });

    test('shuts down gracefully and rejects subsequent tasks', () async {
      final worker = await PersistentWorker.spawn();
      expect(await worker.runTask(WorkerTaskType.square, 5), 25);

      await worker.shutdown();
      expect(worker.isClosed, isTrue);

      // Calling shutdown a second time is a safe no-op.
      await worker.shutdown();

      await expectLater(
        worker.runTask(WorkerTaskType.square, 5),
        throwsStateError,
      );
    });

    test('bounds waiting with TimeoutException when timeout is zero', () async {
      final worker = await PersistentWorker.spawn();
      addTearDown(worker.shutdown);

      await expectLater(
        worker.runTask(
          WorkerTaskType.countPrimes,
          50000,
          timeout: Duration.zero,
        ),
        throwsA(isA<TimeoutException>()),
      );

      // Ensure worker remains responsive after a caller-side timeout.
      expect(await worker.runTask(WorkerTaskType.square, 4), 16);
    });
  });
}
