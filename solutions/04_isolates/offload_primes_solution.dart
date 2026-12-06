/// Solution 04 — Offload CPU Work with Isolate.run
library;

import 'dart:isolate';

import 'package:dart_engineering_lab/frame_budget.dart';

Future<int> countPrimesInBackground(int limit) {
  return Isolate.run(() => countPrimesUpTo(limit));
}

Future<void> main() async {
  final result = await countPrimesInBackground(10000);
  print('Primes up to 10000: $result');
}
