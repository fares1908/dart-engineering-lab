/// Solution 03 — Callback-to-Future Adapter with Completer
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
      onData(42);
    }
  });
}

Future<int> readSensorAsync({bool simulateFailure = false}) {
  final completer = Completer<int>();

  legacyReadSensor(
    simulateFailure: simulateFailure,
    onData: (reading) {
      if (!completer.isCompleted) {
        completer.complete(reading);
      }
    },
    onError: (error) {
      if (!completer.isCompleted) {
        completer.completeError(error);
      }
    },
  );

  return completer.future;
}

Future<void> main() async {
  final value = await readSensorAsync();
  print('Sensor reading: $value');

  try {
    await readSensorAsync(simulateFailure: true);
  } on StateError catch (e) {
    print('Caught failure: $e');
  }
}
