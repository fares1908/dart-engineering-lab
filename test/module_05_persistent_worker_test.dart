import 'package:dart_engineering_lab/persistent_worker.dart';
import 'package:test/test.dart';

void main() {
  group('Module 05 — Persistent Worker Isolate (SquareWorker)', () {
    test('spawns once and calculates squares for multiple tasks', () async {
      final worker = await SquareWorker.spawn();
      addTearDown(worker.shutdown);

      expect(await worker.square(4), 16);
      expect(await worker.square(9), 81);
      expect(await worker.square(-5), 25);
    });

    test(
      'rejects overlapping task when single-task worker is busy (no request correlation yet)',
      () async {
        final worker = await SquareWorker.spawn();
        addTearDown(worker.shutdown);

        final first = worker.square(6);
        expect(worker.isBusy, isTrue);

        await expectLater(worker.square(7), throwsStateError);
        expect(await first, 36);
        expect(worker.isBusy, isFalse);
      },
    );

    test('shuts down gracefully and rejects tasks afterward', () async {
      final worker = await SquareWorker.spawn();
      expect(await worker.square(5), 25);

      final closing = worker.shutdown();
      expect(worker.shutdown(), same(closing));
      await closing;
      expect(worker.isClosed, isTrue);

      // Idempotent shutdown.
      await worker.shutdown();

      await expectLater(worker.square(5), throwsStateError);
    });
  });
}
