/// Module 05 — Example 03: Timeout Behavior & Creating a New Completer on Retry
///
/// Purpose:
/// Clarify a critical `Completer` subtlety: calling `.timeout(...)` on
/// `completer.future` does NOT complete the original `Completer`! Also show why
/// retries MUST create a fresh `Completer` instance.
///
/// New APIs / Concepts Introduced:
/// - `completer.future.timeout(duration)`: times out the returned `Future` view,
///   while leaving `completer.isCompleted == false`!
/// - Retry pattern: allocating a brand-new `Completer` for each attempt.
///
/// Expected Output:
/// ```text
/// Attempt 1 timed out!
/// Original completer.isCompleted right after timeout: false
/// Late callback checked isCompleted -> completed safely later: true
/// Attempt 2 (new Completer) succeeded -> Config v2
/// ```
///
/// Execution Order Explanation:
/// 1. Attempt 1 waits with a 15ms timeout on a callback that takes 40ms.
/// 2. At 15ms, `.timeout()` throws `TimeoutException`, yet `attempt1.isCompleted`
///    is STILL `false`.
/// 3. At 40ms, the late callback arrives and completes `attempt1` (if we did not
///    complete or guard it, any later `complete()` would need `isCompleted`).
/// 4. Attempt 2 creates a NEW `Completer` (`attempt2`) and succeeds cleanly.
///
/// Common Mistakes:
/// - Assuming `future.timeout()` marks the underlying `Completer` as completed.
/// - Reusing the timed-out `Completer` on retry, which crashes with `StateError`
///   when the late response from attempt 1 collides with attempt 2!
///
/// Realistic Flutter Use Case:
/// Retrying a Bluetooth handshake or payment confirmation callback after a
/// timeout without letting a stale callback from attempt 1 corrupt attempt 2.
library;

import 'dart:async';

Future<String> fetchWithTimeoutAndRetry({
  required Duration simulatedDelay,
  required Duration timeout,
  required String valueOnSuccess,
  void Function(Completer<String>)? inspectCompleter,
}) async {
  // Always create a fresh Completer per attempt!
  final completer = Completer<String>();
  inspectCompleter?.call(completer);

  Timer(simulatedDelay, () {
    if (!completer.isCompleted) {
      completer.complete(valueOnSuccess);
    }
  });

  return completer.future.timeout(timeout);
}

Future<void> main() async {
  late Completer<String> firstAttemptCompleter;

  // Attempt 1: times out because simulatedDelay (40ms) > timeout (15ms).
  try {
    await fetchWithTimeoutAndRetry(
      simulatedDelay: const Duration(milliseconds: 40),
      timeout: const Duration(milliseconds: 15),
      valueOnSuccess: 'Config v1',
      inspectCompleter: (c) => firstAttemptCompleter = c,
    );
  } on TimeoutException {
    print('Attempt 1 timed out!');
    print(
      'Original completer.isCompleted right after timeout: '
      '${firstAttemptCompleter.isCompleted}',
    );
  }

  // Wait for the late timer from Attempt 1 to observe its state.
  await Future<void>.delayed(const Duration(milliseconds: 35));
  print(
    'Late callback checked isCompleted -> completed safely later: '
    '${firstAttemptCompleter.isCompleted}',
  );

  // Attempt 2: creates a brand-new Completer and succeeds within timeout.
  final result = await fetchWithTimeoutAndRetry(
    simulatedDelay: const Duration(milliseconds: 10),
    timeout: const Duration(milliseconds: 50),
    valueOnSuccess: 'Config v2',
  );
  print('Attempt 2 (new Completer) succeeded -> $result');
}
