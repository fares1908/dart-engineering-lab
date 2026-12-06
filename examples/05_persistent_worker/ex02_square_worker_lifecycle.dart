/// Module 05 — Example 02: Using SquareWorker Lifecycle Class
///
/// Demonstrates `SquareWorker` from `lib/persistent_worker.dart`:
/// spawn once, send multiple integer-squaring tasks to the same isolate,
/// observe single-task scope limitation, and shut down gracefully.
library;

import 'package:dart_engineering_lab/persistent_worker.dart';

Future<void> main() async {
  print('Spawning SquareWorker once...');
  final worker = await SquareWorker.spawn();

  try {
    for (final input in [4, 9, 15]) {
      final squared = await worker.square(input);
      print('square($input) = $squared');
    }
  } finally {
    await worker.shutdown();
  }

  print('Worker closed cleanly: ${worker.isClosed}');

  try {
    await worker.square(3);
  } on StateError catch (e) {
    print('Post-shutdown guard triggered: $e');
  }
}
