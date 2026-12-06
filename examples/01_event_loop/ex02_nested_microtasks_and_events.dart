/// Module 01 — Example 02: Nested Microtasks and Events
///
/// Shows that after EVERY Event Queue callback finishes, Dart drains all
/// newly queued microtasks BEFORE moving to the next event in the Event Queue.
library;

import 'dart:async';

void main() {
  print('1. sync: start');

  Future<void>(() {
    print('4. event A: start');
    Future<void>.microtask(() => print('6. microtask: queued inside event A'));
    Future<void>(() => print('8. event C: queued inside event A'));
    print('5. event A: end');
  });

  Future<void>(() {
    print('7. event B: queued at top level');
  });

  Future<void>.microtask(() => print('3. microtask: top-level'));

  print('2. sync: end');
}
