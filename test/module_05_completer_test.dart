import 'dart:async';

import 'package:test/test.dart';

void main() {
  group('Module 05 — Completer', () {
    test(
      'completes successfully with a value and updates isCompleted',
      () async {
        final completer = Completer<int>();
        expect(completer.isCompleted, isFalse);

        scheduleMicrotask(() => completer.complete(42));

        expect(await completer.future, 42);
        expect(completer.isCompleted, isTrue);
      },
    );

    test('completes with error via completeError', () async {
      final completer = Completer<int>();
      scheduleMicrotask(() => completer.completeError(StateError('failed')));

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

    test('Completer<void> signals completion without a value', () async {
      final completer = Completer<void>();
      scheduleMicrotask(completer.complete);

      await expectLater(completer.future, completes);
      expect(completer.isCompleted, isTrue);
    });

    test(
      'future.timeout throws TimeoutException without completing the Completer',
      () async {
        final firstAttempt = Completer<String>();

        await expectLater(
          firstAttempt.future.timeout(Duration.zero),
          throwsA(isA<TimeoutException>()),
        );

        // Critical invariant: timing out the Future does NOT complete the Completer.
        expect(firstAttempt.isCompleted, isFalse);

        // Safe late completion checks isCompleted, and retry creates a new Completer.
        if (!firstAttempt.isCompleted) {
          firstAttempt.complete('stale');
        }
        expect(firstAttempt.isCompleted, isTrue);

        final retryAttempt = Completer<String>();
        scheduleMicrotask(() => retryAttempt.complete('fresh'));
        expect(await retryAttempt.future, 'fresh');
      },
    );
  });
}
