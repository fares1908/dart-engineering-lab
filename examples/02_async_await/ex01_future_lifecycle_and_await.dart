/// Module 02 — Example 01: Future Lifecycle, Sync Start & Awaited vs Unawaited
///
/// Demonstrates:
/// - Future states: Pending -> Completed with value or Completed with error.
/// - Synchronous execution inside an `async` function before the first `await`.
/// - Suspension at `await` and awaited vs unawaited calls.
library;

import 'dart:async';

Future<String> fetchProfile({required bool shouldFail}) async {
  print('2. fetchProfile: started synchronously before first await');

  await Future<void>.delayed(const Duration(milliseconds: 20));
  if (shouldFail) {
    throw const FormatException('Corrupted profile JSON');
  }

  print('4. fetchProfile: resumed after await');
  return 'Profile(Fares)';
}

Future<void> logAnalyticsEvent() async {
  await Future<void>.delayed(const Duration(milliseconds: 5));
  print('6. unawaited background I/O finished later');
}

Future<void> main() async {
  print('1. main: calling fetchProfile()');
  final Future<String> pendingFuture = fetchProfile(shouldFail: false);
  print('3. main: received pending Future immediately');

  final profile = await pendingFuture;
  print('5. main: awaited result -> $profile');

  // Error completion example.
  try {
    await fetchProfile(shouldFail: true);
  } on FormatException catch (e) {
    print('Caught Future error state: $e');
  }

  // Fire-and-forget (explicitly marked with unawaited from dart:async).
  unawaited(logAnalyticsEvent());
  await Future<void>.delayed(const Duration(milliseconds: 20));
}
