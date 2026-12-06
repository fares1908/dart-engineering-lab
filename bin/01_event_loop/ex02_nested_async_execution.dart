/// Module 01 — Example 02: Nested Asynchronous Execution & Predictions
///
/// Purpose:
/// Show how Dart drains all newly added microtasks after EVERY single event
/// callback before moving to the next event in the Event Queue.
///
/// New APIs / Concepts Introduced:
/// - Nested scheduling: queueing a microtask and a `Future` inside an active
///   event callback.
/// - `Future.microtask(fn)`: alternative API to schedule work on the Microtask Queue.
///
/// Expected Output:
/// ```text
/// Prediction check — actual order:
/// 1. sync: start
/// 2. sync: end
/// 3. microtask: top-level
/// 4. event A: start
/// 5. event A: end
/// 6. microtask: scheduled inside event A
/// 7. event B: queued at top-level
/// 8. event C: scheduled inside event A
/// ```
///
/// Execution Order Explanation:
/// 1. Top-level sync code runs (`1`, `2`).
/// 2. Top-level Microtask Queue drains (`3`).
/// 3. Event Loop pops Event A (`4`, `5`). Inside Event A, a microtask (`6`) and
///    Event C (`8`) are queued.
/// 4. Right after Event A finishes, the Event Loop checks the Microtask Queue
///    AGAIN before popping Event B! So (`6`) runs BEFORE Event B (`7`).
/// 5. Event B (`7`) runs next, followed by Event C (`8`).
///
/// Common Mistakes:
/// - Predicting that Event B runs right after Event A, forgetting that microtasks
///   scheduled inside Event A preempt Event B.
/// - Creating an infinite loop of `scheduleMicrotask` calls inside a microtask,
///   which freezes the Event Loop completely.
///
/// Realistic Flutter Use Case:
/// Completing a `Future` inside a stream listener or state notifier: `.then()`
/// continuations run as microtasks right after the current event, before the
/// next tap or frame event is processed.
library;

import 'dart:async';

void main() {
  print('Prediction check — actual order:');
  print('1. sync: start');

  Future(() {
    print('4. event A: start');
    Future.microtask(() => print('6. microtask: scheduled inside event A'));
    Future(() => print('8. event C: scheduled inside event A'));
    print('5. event A: end');
  });

  Future(() {
    print('7. event B: queued at top-level');
  });

  scheduleMicrotask(() => print('3. microtask: top-level'));

  print('2. sync: end');
}
