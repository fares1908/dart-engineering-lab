/// Exercise 04 — Offload CPU Work with Isolate.run
///
/// Goal:
/// Implement `countPrimesInBackground(int limit)` using `Isolate.run` and
/// `countPrimesUpTo` from `package:dart_engineering_lab/frame_budget.dart`.
library;

import 'package:dart_engineering_lab/frame_budget.dart';

Future<int> countPrimesInBackground(int limit) async {
  // TODO: Offload `countPrimesUpTo(limit)` using `Isolate.run`.
  // Remove the direct synchronous call below once implemented.
  if (limit < 0) return countPrimesUpTo(0);
  throw UnimplementedError('Use Isolate.run(() => countPrimesUpTo(limit)).');
}

Future<void> main() async {
  try {
    final result = await countPrimesInBackground(10000);
    print('Primes up to 10000: $result');
  } on UnimplementedError catch (e) {
    print('Exercise pending: $e');
  }
}
