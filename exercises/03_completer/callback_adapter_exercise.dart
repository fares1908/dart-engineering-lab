/// Exercise 03 — Callback-to-Future Adapter with Completer
///
/// Goal:
/// Implement `readSensorAsync()` using `Completer<int>` to convert
/// `legacyReadSensor(onData: ..., onError: ...)` into a `Future<int>`.
/// Guard against double completion with `isCompleted`.
library;

import 'dart:async';

void legacyReadSensor({
  required void Function(int reading) onData,
  required void Function(Object error) onError,
  bool simulateFailure = false,
}) {
  Timer(const Duration(milliseconds: 15), () {
    if (simulateFailure) {
      onError(StateError('Sensor disconnected'));
    } else {
      onData(42);
      // Duplicate callback emission to test double-completion protection:
      onData(42);
    }
  });
}

Future<int> readSensorAsync({bool simulateFailure = false}) {
  // TODO: Create Completer<int>(), call legacyReadSensor, guard with
  // `!completer.isCompleted`, and return `completer.future`.
  throw UnimplementedError('Implement readSensorAsync with Completer<int>.');
}

Future<void> main() async {
  try {
    final value = await readSensorAsync();
    print('Sensor reading: $value');
  } on UnimplementedError catch (e) {
    print('Exercise pending: $e');
  }
}
