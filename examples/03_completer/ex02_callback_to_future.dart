/// Module 03 — Example 02: Callback-to-Future Conversion
///
/// Wraps a legacy callback-based API (`onSuccess` / `onError`) into a modern
/// `Future`-returning method using `Completer<T>`.
library;

import 'dart:async';

void legacyFetchAddress({
  required void Function(String address) onSuccess,
  required void Function(Object error) onError,
  bool shouldFail = false,
}) {
  Timer(const Duration(milliseconds: 15), () {
    if (shouldFail) {
      onError(StateError('GPS sensor unavailable'));
    } else {
      onSuccess('Cairo, Egypt');
    }
  });
}

Future<String> fetchAddressAsync({bool shouldFail = false}) {
  final completer = Completer<String>();

  legacyFetchAddress(
    shouldFail: shouldFail,
    onSuccess: (address) {
      if (!completer.isCompleted) completer.complete(address);
    },
    onError: (error) {
      if (!completer.isCompleted) completer.completeError(error);
    },
  );

  return completer.future;
}

Future<void> main() async {
  final city = await fetchAddressAsync();
  print('Resolved address: $city');

  try {
    await fetchAddressAsync(shouldFail: true);
  } on StateError catch (e) {
    print('Wrapped error caught cleanly: $e');
  }
}
