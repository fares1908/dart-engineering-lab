import 'dart:isolate';

import 'package:dart_engineering_lab/isolate_math.dart';
import 'package:test/test.dart';

void main() {
  group('Module 03 — Isolate Fundamentals', () {
    test('Isolate.run keeps memory isolated from the main isolate', () async {
      final original = <int>[1, 2, 3];

      final modifiedCopy = await Isolate.run(() {
        original.add(42);
        return original;
      });

      expect(modifiedCopy, [1, 2, 3, 42]);
      expect(original, [1, 2, 3]);
    });

    test('Isolate.run computes prime counts accurately', () async {
      final primesUpTo100 = await Isolate.run(() => countPrimesUpTo(100));
      expect(primesUpTo100, 25);
    });

    test('calculates frame budgets for 60, 90, and 120 Hz', () {
      expect(frameBudgetMs(60), closeTo(16.67, 0.01));
      expect(frameBudgetMs(90), closeTo(11.11, 0.01));
      expect(frameBudgetMs(120), closeTo(8.33, 0.01));
    });
  });
}
