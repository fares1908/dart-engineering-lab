/// Module 03 — Example 02: Isolate.run & Isolated Memory
///
/// Purpose:
/// Show how `Isolate.run` executes CPU-bound work in a separate background
/// isolate in parallel AND prove that isolates do NOT share mutable memory.
///
/// New APIs / Concepts Introduced:
/// - `Isolate.run(() => ...)`: spawns a short-lived isolate, runs one function,
///   returns its result as a `Future`, and automatically shuts down the isolate.
/// - Isolated Memory: each isolate has its own private heap; captured objects
///   are copied/sent rather than shared mutably.
///
/// Expected Output:
/// ```text
/// Main isolate before Isolate.run: sharedList = [1, 2, 3]
/// Background isolate modified its own copy: [1, 2, 3, 99]
/// Main isolate after Isolate.run:  sharedList = [1, 2, 3]
/// Background prime count up to 200000: 17984
/// ```
///
/// Execution Order Explanation:
/// 1. `sharedList` lives in the Main Isolate's memory (`[1, 2, 3]`).
/// 2. Inside `Isolate.run`, the closure receives a copy of `sharedList`. Appending
///    `99` mutates ONLY the worker isolate's heap.
/// 3. Back on the Main Isolate, `sharedList` is still `[1, 2, 3]`.
/// 4. A second `Isolate.run` computes primes in parallel without blocking main.
///
/// Common Mistakes:
/// - Expecting a global variable or singleton (like an auth token cache) updated
///   inside `Isolate.run` to be visible in the Main Isolate.
/// - Capturing unsendable objects (like `ReceivePort`, `Socket`, or huge UI state)
///   inside the `Isolate.run` closure.
///
/// Realistic Flutter Use Case:
/// Offloading `jsonDecode` of a large response or image thumbnail resizing with
/// `Isolate.run(() => parseLargeJson(rawBody))` so Flutter stays at 60/120 FPS.
library;

import 'dart:isolate';

import 'package:dart_engineering_lab/isolate_math.dart';

Future<void> main() async {
  final sharedList = <int>[1, 2, 3];
  print('Main isolate before Isolate.run: sharedList = $sharedList');

  final workerCopy = await Isolate.run(() {
    // Runs in a separate isolate with its own memory heap.
    sharedList.add(99);
    return sharedList;
  });

  print('Background isolate modified its own copy: $workerCopy');
  print('Main isolate after Isolate.run:  sharedList = $sharedList');

  final primeCount = await Isolate.run(() => countPrimesUpTo(200000));
  print('Background prime count up to 200000: $primeCount');
}
