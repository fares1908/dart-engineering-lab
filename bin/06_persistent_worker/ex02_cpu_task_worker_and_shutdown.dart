/// Module 06 — Example 02: CPU-Intensive Persistent Worker, Errors & Shutdown
///
/// Purpose:
/// Build on the simple worker by running realistic CPU-intensive prime-counting
/// batches concurrently on the reused worker while handling worker errors,
/// bounded waiting (`timeout`), and post-shutdown guards.
///
/// New APIs / Concepts Introduced:
/// - Concurrent submission to a single worker: sending multiple `runTask`
///   futures with `Future.wait`, correlated by task IDs.
/// - Error propagation across isolates: worker catches exceptions and replies
///   with an error payload so the caller's `Completer` fails cleanly.
/// - Bounded waiting: `timeout` parameter prevents infinite hangs.
///
/// Educational vs. Production Distinction:
/// This `PersistentWorker` teaches core mechanics clearly. A production pool
/// would also add crash auto-restart (`addOnExitListener`), queue backpressure,
/// cancellation tokens, and `TransferableTypedData` for large buffers.
///
/// Expected Output:
/// ```text
/// Running 3 CPU-bound prime tasks on the reused worker...
/// Prime counts: [1229, 9592, 17984]
/// Worker error caught cleanly: Bad state: Invalid argument(s): Simulated worker failure for input -1
/// Post-shutdown submission blocked: Bad state: Cannot submit task: PersistentWorker is shut down.
/// ```
///
/// Execution Order Explanation:
/// 1. One persistent worker is spawned and processes three prime-count tasks
///    (`10,000`, `100,000`, `200,000`) sequentially inside the worker loop while
///    the Main Isolate stays completely unblocked.
/// 2. A failing task throws inside the worker, gets serialized as an error
///    reply, and completes the caller's `Future` with `StateError`.
/// 3. After `shutdown()`, submitting another task fails fast with `StateError`.
///
/// Common Mistakes:
/// - Letting an uncaught exception crash the worker isolate silently without
///   sending an error reply back to the pending `Completer` (causing the caller
///   to hang until timeout).
///
/// Realistic Flutter Use Case:
/// Running repeated image/PDF/crypto or offline SQLite sync tasks through a
/// single long-lived worker service with timeouts and clean disposal on logout.
library;

import 'package:dart_engineering_lab/persistent_worker.dart';

Future<void> main() async {
  final worker = await PersistentWorker.spawn();

  try {
    print('Running 3 CPU-bound prime tasks on the reused worker...');
    final primeCounts = await Future.wait([
      worker.runTask(
        WorkerTaskType.countPrimes,
        10000,
        timeout: const Duration(seconds: 5),
      ),
      worker.runTask(
        WorkerTaskType.countPrimes,
        100000,
        timeout: const Duration(seconds: 5),
      ),
      worker.runTask(
        WorkerTaskType.countPrimes,
        200000,
        timeout: const Duration(seconds: 5),
      ),
    ]);
    print('Prime counts: $primeCounts');

    // Demonstrate clean error propagation from worker back to main.
    try {
      await worker.runTask(WorkerTaskType.fail, -1);
    } on StateError catch (e) {
      print('Worker error caught cleanly: $e');
    }
  } finally {
    await worker.shutdown();
  }

  // Submitting after shutdown fails fast instead of hanging.
  try {
    await worker.runTask(WorkerTaskType.square, 5);
  } on StateError catch (e) {
    print('Post-shutdown submission blocked: $e');
  }
}
