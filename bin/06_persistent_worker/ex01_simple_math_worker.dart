/// Module 06 — Example 01: Persistent Worker Isolate (Simple Numerical Tasks)
///
/// Purpose:
/// Demonstrate the smallest clear usage of a reusable `PersistentWorker`:
/// spawn the isolate ONCE, wait for its `SendPort` via `Completer`, send
/// multiple lightweight numerical tasks to the SAME worker, and shut it down
/// gracefully.
///
/// New APIs / Concepts Introduced:
/// - `PersistentWorker.spawn()`: spawns one worker isolate and awaits its
///   `SendPort` handshake using `Completer<SendPort>`.
/// - `worker.runTask(...)`: reuses the existing worker isolate without paying
///   isolate spawn overhead on every task.
/// - `worker.shutdown()`: gracefully closes worker and main `ReceivePort`s.
///
/// Expected Output:
/// ```text
/// Spawning persistent worker once...
/// Worker ready! Sending multiple numerical tasks to the same isolate...
/// Task 1: square(7) = 49
/// Task 2: square(12) = 144
/// Task 3: sumOfSquares(10) = 385
/// Shutting down worker...
/// Worker closed cleanly: true
/// ```
///
/// Execution Order Explanation:
/// 1. `PersistentWorker.spawn()` creates one isolate and awaits the handshake
///    `Completer`.
/// 2. Three sequential/reused numerical tasks travel over the worker's
///    `SendPort` and return via correlated task IDs + `Completer`s.
/// 3. `worker.shutdown()` closes the worker's `ReceivePort` and main's
///    `ReceivePort` so the process exits cleanly.
///
/// Common Mistakes:
/// - Spawning a new isolate with `Isolate.spawn` for tiny frequent jobs instead
///   of keeping one persistent worker alive.
/// - Forgetting to call `shutdown()` when a controller/Bloc/Riverpod provider
///   is disposed, leaking the background isolate and ports.
///
/// Realistic Flutter Use Case:
/// Keeping a single background worker alive during an app session to handle
/// repeated local search indexing, encryption, or sensor math without isolate
/// startup latency on each user keystroke.
library;

import 'package:dart_engineering_lab/persistent_worker.dart';

Future<void> main() async {
  print('Spawning persistent worker once...');
  final worker = await PersistentWorker.spawn();

  print(
    'Worker ready! Sending multiple numerical tasks to the same isolate...',
  );
  final r1 = await worker.runTask(WorkerTaskType.square, 7);
  print('Task 1: square(7) = $r1');

  final r2 = await worker.runTask(WorkerTaskType.square, 12);
  print('Task 2: square(12) = $r2');

  final r3 = await worker.runTask(WorkerTaskType.sumOfSquares, 10);
  print('Task 3: sumOfSquares(10) = $r3');

  print('Shutting down worker...');
  await worker.shutdown();
  print('Worker closed cleanly: ${worker.isClosed}');
}
