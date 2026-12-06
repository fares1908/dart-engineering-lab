/// Solution 05 — Reusing SquareWorker for Multiple Tasks
library;

import 'package:dart_engineering_lab/persistent_worker.dart';

Future<List<int>> computeSquares(List<int> numbers) async {
  final worker = await SquareWorker.spawn();
  final results = <int>[];

  try {
    for (final n in numbers) {
      results.add(await worker.square(n));
    }
    return results;
  } finally {
    await worker.shutdown();
  }
}

Future<void> main() async {
  final squares = await computeSquares([2, 3, 5, 8]);
  print('Squares: $squares');
}
