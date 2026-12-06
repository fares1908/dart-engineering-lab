/// Exercise 05 — Reusing SquareWorker for Multiple Tasks
///
/// Goal:
/// Implement `computeSquares(List<int> numbers)` by spawning `SquareWorker` ONCE,
/// calling `worker.square(n)` for each item, and always shutting down inside
/// `try / finally`.
library;

import 'package:dart_engineering_lab/persistent_worker.dart';

Future<List<int>> computeSquares(List<int> numbers) async {
  // TODO: Spawn SquareWorker once, collect results in a List<int>, and call
  // `await worker.shutdown()` inside `finally`.
  if (numbers.isEmpty) {
    final worker = await SquareWorker.spawn();
    await worker.shutdown();
    return <int>[];
  }
  throw UnimplementedError('Implement computeSquares with SquareWorker.');
}

Future<void> main() async {
  try {
    final squares = await computeSquares([2, 3, 5, 8]);
    print('Squares: $squares');
  } on UnimplementedError catch (e) {
    print('Exercise pending: $e');
  }
}
