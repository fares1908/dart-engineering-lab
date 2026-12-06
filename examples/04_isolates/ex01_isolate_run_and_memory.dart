/// Module 04 — Example 01: Isolate.run, Parallelism & Isolated Memory
///
/// Shows that `Isolate.run` executes CPU-bound work in parallel on a separate
/// isolate whose memory heap is isolated from the Main Isolate.
library;

import 'dart:async';
import 'dart:isolate';

import 'package:dart_engineering_lab/frame_budget.dart';

Future<void> main() async {
  final mainList = <int>[1, 2, 3];
  print('Main before Isolate.run: mainList = $mainList');

  final workerList = await Isolate.run(() {
    // Mutates only the worker isolate's copy of the list.
    mainList.add(99);
    return mainList;
  });

  print('Worker returned modified copy: $workerList');
  print('Main after Isolate.run:  mainList = $mainList (unchanged!)');

  // Prove Main Isolate stays responsive during heavy CPU work in Isolate.run.
  var ticks = 0;
  final ticker = Timer.periodic(
    const Duration(milliseconds: 8),
    (_) => ticks++,
  );
  final primes = await Isolate.run(() => countPrimesUpTo(300000));
  ticker.cancel();
  print(
    'Isolate.run counted $primes primes while Main delivered $ticks ~8ms ticks.',
  );
}
