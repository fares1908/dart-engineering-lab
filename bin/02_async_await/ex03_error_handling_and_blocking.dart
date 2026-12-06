/// Module 02 — Example 03: Error Handling & Blocking vs Non-Blocking Operations
///
/// Purpose:
/// Show how `try/catch` handles errors in `async` functions and clarify the
/// difference between a non-blocking `await` (yielding to the Event Loop) and
/// a synchronous blocking loop (freezing the Event Loop).
///
/// New APIs / Concepts Introduced:
/// - `try / catch` / `on ExceptionType catch`: catches asynchronous errors
///   from awaited futures just like synchronous code.
/// - Throwing inside an `async` function: completes its `Future` with an error.
/// - Non-blocking wait (`Future.delayed`) vs blocking CPU loop (`while`).
///
/// Expected Output:
/// ```text
/// 1. Caught async error: FormatException: Invalid JSON payload
/// 2. Tick while non-blocking Future.delayed is waiting
/// 3. Non-blocking wait finished cleanly
/// 4. Starting short blocking loop (30 ms)...
/// 5. Timer tick was delayed until AFTER blocking loop finished!
/// ```
///
/// Execution Order Explanation:
/// - During `await Future.delayed(30ms)`, the Event Loop is free, so the 10ms
///   timer tick (`2`) fires BEFORE the 30ms wait completes (`3`).
/// - During a synchronous `while` loop (`4`), the thread never returns to the
///   Event Loop, so the 5ms timer tick cannot run until the loop ends (`5`).
///
/// Common Mistakes:
/// - Mixing `.then().catchError()` with `try/catch` awkwardly instead of using
///   clean `try/catch` with `await`.
/// - Assuming `async` prevents a heavy synchronous loop inside the function
///   from blocking the UI thread.
///
/// Realistic Flutter Use Case:
/// Wrapping an API call in `try/catch` to show a Snackbar on failure, and
/// keeping heavy synchronous loops off the main isolate so animations stay smooth.
library;

import 'dart:async';

Future<String> parseRemoteConfig({required bool fail}) async {
  await Future<void>.delayed(const Duration(milliseconds: 10));
  if (fail) {
    throw const FormatException('Invalid JSON payload');
  }
  return '{"theme": "dark"}';
}

void blockThreadSync(Duration duration) {
  final watch = Stopwatch()..start();
  while (watch.elapsed < duration) {
    // Busy wait: keeps the current isolate thread occupied.
  }
}

Future<void> main() async {
  // 1. Async error handling with try / catch.
  try {
    await parseRemoteConfig(fail: true);
  } on FormatException catch (e) {
    print('1. Caught async error: $e');
  }

  // 2. Non-blocking wait lets other Event Loop callbacks run.
  Timer(
    const Duration(milliseconds: 10),
    () => print('2. Tick while non-blocking Future.delayed is waiting'),
  );
  await Future<void>.delayed(const Duration(milliseconds: 30));
  print('3. Non-blocking wait finished cleanly');

  // 3. Blocking loop starves timers queued on the same isolate.
  print('4. Starting short blocking loop (30 ms)...');
  Timer(
    const Duration(milliseconds: 5),
    () =>
        print('5. Timer tick was delayed until AFTER blocking loop finished!'),
  );
  blockThreadSync(const Duration(milliseconds: 30));

  // Allow the delayed timer callback to print before main exits.
  await Future<void>.delayed(const Duration(milliseconds: 10));
}
