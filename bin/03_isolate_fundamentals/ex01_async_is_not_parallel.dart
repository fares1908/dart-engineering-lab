/// Module 03 — Example 01: Why async/await Does Not Create Parallel Execution
///
/// Purpose:
/// Demonstrate that `async/await` runs on the SAME Main Isolate and uses
/// cooperative concurrency (ideal for I/O-bound waits), NOT parallel threads
/// for CPU-bound work.
///
/// New APIs / Concepts Introduced:
/// - Main Isolate: the single isolate where `main()` and Flutter's UI run.
/// - I/O-bound work: waiting for network, disk, or timers (`Future.delayed`).
/// - CPU-bound work: heavy computation (`countPrimesUpTo`) keeping the CPU busy.
///
/// Expected Output (exact tick counts/timings vary slightly):
/// ```text
/// --- Case A: I/O-bound async wait ---
/// Tick #1 during I/O wait
/// Tick #2 during I/O wait
/// Tick #3 during I/O wait
/// I/O work done (ticks observed while waiting: 3)
///
/// --- Case B: CPU-bound work inside an async function ---
/// CPU work done: primes = 17984 (ticks observed DURING CPU loop: 0)
/// Tick fired ONLY after CPU-bound async function finished!
/// ```
///
/// Execution Order Explanation:
/// - In Case A, `await Future.delayed(...)` yields control back to the Main
///   Isolate's Event Loop, so periodic timer ticks run smoothly.
/// - In Case B, even though `computePrimesAsync` is marked `async`, it has no
///   true async suspension inside the loop. The Main Isolate is 100% occupied,
///   so timer ticks cannot fire until the loop finishes.
///
/// Common Mistakes:
/// - Marking a heavy JSON parser or image processor `async` and expecting it
///   not to freeze the Flutter UI.
///
/// Realistic Flutter Use Case:
/// Fetching an API response (I/O-bound) works great with `async/await`, while
/// parsing a huge 10 MB JSON response or hashing files (CPU-bound) freezes UI
/// animations unless moved to another isolate.
library;

import 'dart:async';

import 'package:dart_engineering_lab/isolate_math.dart';

Future<void> ioBoundWork() async {
  // Simulates waiting for network/disk without occupying the CPU.
  await Future<void>.delayed(const Duration(milliseconds: 55));
}

Future<int> cpuBoundMarkedAsync(int limit) async {
  // `async` alone does NOT move this loop to another thread or isolate!
  return countPrimesUpTo(limit);
}

Future<void> main() async {
  print('--- Case A: I/O-bound async wait ---');
  var ioTicks = 0;
  final ioTimer = Timer.periodic(const Duration(milliseconds: 15), (_) {
    ioTicks++;
    print('Tick #$ioTicks during I/O wait');
  });
  await ioBoundWork();
  ioTimer.cancel();
  print('I/O work done (ticks observed while waiting: $ioTicks)\n');

  print('--- Case B: CPU-bound work inside an async function ---');
  var cpuTicks = 0;
  final cpuTimer = Timer(const Duration(milliseconds: 5), () {
    cpuTicks++;
    print('Tick fired ONLY after CPU-bound async function finished!');
  });

  // Note: even with `await`, the synchronous body before returning runs on
  // the Main Isolate and blocks the Event Loop.
  final primes = await cpuBoundMarkedAsync(200000);
  print(
    'CPU work done: primes = $primes '
    '(ticks observed DURING CPU loop: $cpuTicks)',
  );

  // Let the overdue timer fire before exiting.
  await Future<void>.delayed(const Duration(milliseconds: 20));
  cpuTimer.cancel();
}
