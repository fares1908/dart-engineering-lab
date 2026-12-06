/// Module 01 — Example 01: Synchronous Code, Microtask Queue, and Event Queue
///
/// Demonstrates the core Dart Event Loop execution priority:
/// 1. Synchronous code on the Call Stack finishes first.
/// 2. The Microtask Queue drains completely.
/// 3. The Event Queue runs one queued callback at a time.
library;

import 'dart:async';

void main() {
  print('1. sync: start');

  // Scheduled on the Event Queue.
  Future<void>(() => print('4. event: Future A'));

  // Scheduled on the Microtask Queue (higher priority than Event Queue).
  scheduleMicrotask(() => print('3. microtask: scheduleMicrotask'));

  // Scheduled on the Event Queue after Future A.
  Future<void>(() => print('5. event: Future B'));

  print('2. sync: end');
}
