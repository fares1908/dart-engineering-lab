/// Module 02 — Example 03: Blocking vs Non-Blocking, CPU vs I/O & Frame Budgets
///
/// Proves that `async` alone does NOT move CPU-bound work to a background
/// thread, and shows frame budget thresholds at 60, 90, and 120 Hz.
library;

import 'dart:async';

import 'package:dart_engineering_lab/frame_budget.dart';

Future<void> nonBlockingIoWait() async {
  // Yields control back to the Event Loop while waiting.
  await Future<void>.delayed(const Duration(milliseconds: 45));
}

Future<int> cpuWorkMarkedAsync(int limit) async {
  // Synchronous loop before returning runs on the Main Isolate!
  return countPrimesUpTo(limit);
}

Future<void> main() async {
  print('Flutter Frame Budgets:');
  for (final hz in [60, 90, 120]) {
    print('  $hz Hz -> ${frameBudgetMs(hz).toStringAsFixed(2)} ms/frame');
  }

  var ioTicks = 0;
  final ioTimer = Timer.periodic(
    const Duration(milliseconds: 12),
    (_) => ioTicks++,
  );
  await nonBlockingIoWait();
  ioTimer.cancel();
  print('I/O-bound await allowed $ioTicks frame ticks while waiting.');

  var cpuTicks = 0;
  final cpuTimer = Timer.periodic(
    const Duration(milliseconds: 8),
    (_) => cpuTicks++,
  );
  final cpuWatch = Stopwatch()..start();
  final primes = await cpuWorkMarkedAsync(300000);
  cpuWatch.stop();
  cpuTimer.cancel();

  print(
    'CPU-bound async blocked Main Isolate for ${cpuWatch.elapsedMilliseconds} ms '
    '(primes: $primes, ticks during loop: $cpuTicks -> jank!).',
  );
}
