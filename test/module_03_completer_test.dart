import 'dart:async';

import 'package:test/test.dart';

void main() {
  group('Module 03 — Completer', () {
    test('completes with a value and updates isCompleted', () async {
      final completer = Completer<int>();
      expect(completer.isCompleted, isFalse);

      scheduleMicrotask(() => completer.complete(99));

      expect(await completer.future, 99);
      expect(completer.isCompleted, isTrue);
    });

    test('completes with an error via completeError', () async {
      final completer = Completer<int>();
      scheduleMicrotask(() => completer.completeError(StateError('boom')));

      await expectLater(completer.future, throwsStateError);
      expect(completer.isCompleted, isTrue);
    });

    test('throws StateError on double completion', () {
      final completer = Completer<String>();
      completer.complete('first');

      expect(() => completer.complete('second'), throwsStateError);
      expect(
        () => completer.completeError(Exception('late error')),
        throwsStateError,
      );
    });

    test('Completer<void> signals completion without a payload', () async {
      final completer = Completer<void>();
      scheduleMicrotask(completer.complete);

      await expectLater(completer.future, completes);
      expect(completer.isCompleted, isTrue);
    });

    test(
      'converts callback API safely even with duplicate callbacks',
      () async {
        Future<int> wrapDuplicateCallbacks() {
          final completer = Completer<int>();
          scheduleMicrotask(() {
            if (!completer.isCompleted) completer.complete(7);
            if (!completer.isCompleted) completer.complete(8);
          });
          return completer.future;
        }

        expect(await wrapDuplicateCallbacks(), 7);
      },
    );

    test(
      'future.timeout throws without completing original Completer; retry uses new Completer',
      () async {
        final attempt1 = Completer<String>();

        await expectLater(
          attempt1.future.timeout(Duration.zero),
          throwsA(isA<TimeoutException>()),
        );
        expect(attempt1.isCompleted, isFalse);

        // Late completion of attempt1 still works if guarded.
        if (!attempt1.isCompleted) {
          attempt1.complete('stale');
        }
        expect(attempt1.isCompleted, isTrue);

        final attempt2 = Completer<String>();
        scheduleMicrotask(() => attempt2.complete('fresh'));
        expect(await attempt2.future, 'fresh');
      },
    );
  });
}
