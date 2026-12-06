/// Module 05 — Example 01: Completer Basics, Lifecycle, Errors & Double Completion
///
/// Purpose:
/// Introduce `Completer<T>` as a manual controller for a `Future<T>`, showing
/// pending state, `complete()`, `completeError()`, `isCompleted`, and why
/// completing the same `Completer` twice throws `StateError`.
///
/// New APIs / Concepts Introduced:
/// - `Completer<T>()`: creates a pair of `(completer, completer.future)`.
/// - `completer.isCompleted`: `false` while pending, `true` after `complete`
///   or `completeError` is called.
/// - `completer.complete(value)`: fulfills `completer.future` with a value.
/// - `completer.completeError(err)`: fails `completer.future` with an error.
///
/// Expected Output:
/// ```text
/// 1. Initial isCompleted: false
/// 2. Resolved value: Token-XYZ
/// 3. After complete(), isCompleted: true
/// 4. Double completion blocked with StateError: Bad state: Future already completed
/// 5. Error Completer caught: Exception: Network unreachable
/// ```
///
/// Execution Order Explanation:
/// 1. Creating `Completer<String>()` puts `completer.future` in the pending state.
/// 2. A `Timer` completes it with `'Token-XYZ'`, flipping `isCompleted` to `true`.
/// 3. Calling `complete()` a second time immediately throws `StateError`.
/// 4. A second `Completer` demonstrates failing a future via `completeError()`.
///
/// Common Mistakes:
/// - Calling `completer.complete(...)` inside a listener or timeout callback
///   without checking `if (!completer.isCompleted)`.
/// - Reusing a completed `Completer` across multiple operations.
///
/// Realistic Flutter Use Case:
/// Bridging a single-shot SDK initialization event or user dialog result into
/// an `async` repository method that returns `Future<AuthToken>`.
library;

import 'dart:async';

Future<void> main() async {
  final completer = Completer<String>();
  print('1. Initial isCompleted: ${completer.isCompleted}');

  // Simulate an external async event completing the Future.
  Timer(const Duration(milliseconds: 10), () {
    completer.complete('Token-XYZ');
  });

  final token = await completer.future;
  print('2. Resolved value: $token');
  print('3. After complete(), isCompleted: ${completer.isCompleted}');

  // Attempting to complete the same Completer twice throws StateError.
  try {
    completer.complete('Duplicate');
  } on StateError catch (e) {
    print('4. Double completion blocked with StateError: $e');
  }

  // Demonstrating completeError().
  final failingCompleter = Completer<String>();
  Timer(const Duration(milliseconds: 10), () {
    failingCompleter.completeError(Exception('Network unreachable'));
  });

  try {
    await failingCompleter.future;
  } catch (e) {
    print('5. Error Completer caught: $e');
  }
}
