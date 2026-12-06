/// Module 05 — Example 02: Callback-to-Future Conversion & `Completer<void>`
///
/// Purpose:
/// Show the classic real-world reason `Completer` exists: wrapping a legacy
/// callback-based API into a clean `Future`, including `Completer<void>` for
/// completion signals without a return value.
///
/// New APIs / Concepts Introduced:
/// - Callback-to-Future adapter: creating a `Completer<T>`, triggering the
///   callback API, calling `complete`/`completeError` inside callbacks, and
///   returning `completer.future`.
/// - `Completer<void>`: signals completion (`completer.complete()`) when no
///   payload value is needed.
///
/// Expected Output:
/// ```text
/// 1. Requesting location via Future wrapper...
/// 2. Location received: (30.0444, 31.2357)
/// 3. Waiting for void initialization signal...
/// 4. Initialization signal completed!
/// ```
///
/// Execution Order Explanation:
/// 1. `getLocationAsync()` creates a `Completer<String>()`, invokes the legacy
///    callback function `_legacyFetchLocation`, and returns `completer.future`.
/// 2. When `onSuccess` fires, `completer.complete(coords)` resolves the `Future`.
/// 3. `_waitForInitSignal()` uses `Completer<void>()` and calls `complete()`
///    with no arguments to notify callers that startup finished.
///
/// Common Mistakes:
/// - Using `Completer` when `async`/`await` or `Future.delayed` already returns
///   a `Future` directly (overusing `Completer` is an anti-pattern).
/// - Forgetting to wire `onError` to `completer.completeError`, leaving callers
///   hanging forever on failure.
///
/// Realistic Flutter Use Case:
/// Wrapping platform channel callbacks, legacy Bluetooth/GPS SDK listeners, or
/// waiting for `AnimationController.forward()` / first `onMapCreated` callback.
library;

import 'dart:async';

/// Simulates a legacy callback-based native SDK function.
void _legacyFetchLocation({
  required void Function(String coords) onSuccess,
  required void Function(Object error) onError,
}) {
  Timer(const Duration(milliseconds: 15), () {
    onSuccess('(30.0444, 31.2357)');
  });
}

Future<String> getLocationAsync() {
  final completer = Completer<String>();
  _legacyFetchLocation(
    onSuccess: (coords) {
      if (!completer.isCompleted) completer.complete(coords);
    },
    onError: (error) {
      if (!completer.isCompleted) completer.completeError(error);
    },
  );
  return completer.future;
}

Future<void> waitForInitSignal() {
  final completer = Completer<void>();
  Timer(const Duration(milliseconds: 15), () {
    if (!completer.isCompleted) completer.complete();
  });
  return completer.future;
}

Future<void> main() async {
  print('1. Requesting location via Future wrapper...');
  final coords = await getLocationAsync();
  print('2. Location received: $coords');

  print('3. Waiting for void initialization signal...');
  await waitForInitSignal();
  print('4. Initialization signal completed!');
}
