/// Module 01 — Example 01: Synchronous Execution vs Event Queue vs Microtask Queue
///
/// Purpose:
/// Demonstrate the smallest possible example showing how Dart's single-threaded
/// Event Loop orders synchronous code, Microtask Queue callbacks, and
/// Event Queue callbacks.
///
/// New APIs / Concepts Introduced:
/// - Synchronous code: runs immediately on the current call stack until finished.
/// - `scheduleMicrotask(fn)`: schedules `fn` on the Microtask Queue.
/// - `Future(fn)`: schedules `fn` on the Event Queue (runs after microtasks).
///
/// Expected Output:
/// ```text
/// 1. sync: start
/// 2. sync: end
/// 3. microtask: runs before any event
/// 4. event: Future A
/// 5. event: Future B
/// ```
///
/// Execution Order Explanation:
/// 1. All synchronous statements in `main()` run first (`1`, `2`).
/// 2. Before picking anything from the Event Queue, Dart drains the entire
///    Microtask Queue (`3`).
/// 3. Only after the Microtask Queue is empty does the Event Loop take events
///    from the Event Queue in FIFO order (`4`, `5`).
///
/// Common Mistakes:
/// - Assuming `Future(...)` runs immediately when created. It only queues work
///   on the Event Queue.
/// - Overusing `scheduleMicrotask` for heavy work, which starves the Event Queue
///   (including UI rendering events in Flutter).
///
/// Realistic Flutter Use Case:
/// Calling `WidgetsBinding.instance.addPostFrameCallback` vs `scheduleMicrotask`:
/// microtasks run before the next frame/event, while UI pointer and frame events
/// sit in the Event Queue.
library;

import 'dart:async';

void main() {
  print('1. sync: start');

  // Queued on the Event Queue.
  Future(() => print('4. event: Future A'));

  // Queued on the Microtask Queue (higher priority than Event Queue).
  scheduleMicrotask(() => print('3. microtask: runs before any event'));

  // Queued on the Event Queue after Future A.
  Future(() => print('5. event: Future B'));

  print('2. sync: end');
}
