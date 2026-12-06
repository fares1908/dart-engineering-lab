/// Module 03 — Example 03: Frame Budgets (60, 90, 120 Hz) & UI Jank
///
/// Purpose:
/// Connect isolate execution to Flutter UI responsiveness by calculating exact
/// frame budgets for 60, 90, and 120 Hz screens and comparing Main Isolate CPU
/// blocking against `Isolate.run` frame responsiveness.
///
/// New APIs / Concepts Introduced:
/// - Frame Budget: maximum time (`1000 / refreshRateHz` ms) available to build,
///   layout, and paint one frame without dropping frames (jank).
///   - 60 Hz  -> 16.67 ms
///   - 90 Hz  -> 11.11 ms
///   - 120 Hz ->  8.33 ms
///
/// Expected Output (timings vary by CPU):
/// ```text
/// Mobile Frame Budgets:
///   60 Hz  -> 16.67 ms per frame
///   90 Hz  -> 11.11 ms per frame
///   120 Hz -> 8.33 ms per frame
///
/// 1) Main Isolate blocked for <X> ms (primes: 33860) — exceeds 60/90/120 Hz frame budgets!
/// 2) Isolate.run completed in <Y> ms (primes: 33860) while main stayed responsive (<M> ~8ms ticks fired).
/// ```
///
/// Execution Order Explanation:
/// - A simulated 16 ms frame ticker (`Timer.periodic`) checks whether the Main
///   Isolate Event Loop stays responsive while computing primes.
/// - On the Main Isolate, the Event Loop freezes while computing, delaying ticks.
/// - With `Isolate.run`, the Main Isolate stays idle/responsive while waiting,
///   allowing frame ticks to run on schedule.
///
/// Common Mistakes:
/// - Testing only on a fast desktop emulator or 60 Hz device and ignoring that
///   120 Hz ProMotion/LTPO phones cut the frame budget in half (8.33 ms!).
///
/// Realistic Flutter Use Case:
/// Scrolling a `ListView` with complex filtering/sorting or decoding encrypted
/// local data on a 120 Hz phone without dropping frames.
library;

import 'dart:async';
import 'dart:isolate';

import 'package:dart_engineering_lab/isolate_math.dart';

Future<void> main() async {
  print('Mobile Frame Budgets:');
  for (final hz in [60, 90, 120]) {
    print('  $hz Hz  -> ${frameBudgetMs(hz).toStringAsFixed(2)} ms per frame');
  }
  print('');

  // 1) Run heavy work on the Main Isolate and see how long the main thread stalls.
  final mainWatch = Stopwatch()..start();
  final mainPrimes = countPrimesUpTo(400000);
  mainWatch.stop();
  print(
    '1) Main Isolate blocked for ${mainWatch.elapsedMilliseconds} ms '
    '(primes: $mainPrimes) — exceeds 60/90/120 Hz frame budgets!',
  );

  // 2) Offload the same CPU work to Isolate.run while main ticks every 8 ms.
  var deliveredTicks = 0;
  final frameTicker = Timer.periodic(
    const Duration(milliseconds: 8),
    (_) => deliveredTicks++,
  );

  final bgWatch = Stopwatch()..start();
  final bgPrimes = await Isolate.run(() => countPrimesUpTo(400000));
  bgWatch.stop();
  frameTicker.cancel();

  print(
    '2) Isolate.run completed in ${bgWatch.elapsedMilliseconds} ms '
    '(primes: $bgPrimes) while main stayed responsive '
    '($deliveredTicks ~8ms ticks fired).',
  );
}
