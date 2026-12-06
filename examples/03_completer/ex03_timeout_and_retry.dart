/// Module 03 — Example 03: Future Timeout Behavior & Safe Retry
///
/// Proves two critical points:
/// 1. `completer.future.timeout(...)` does NOT complete or cancel the original
///    `Completer` or underlying operation.
/// 2. Retries must create a brand-new `Completer` per attempt.
library;

import 'dart:async';

Future<String> attemptOperation({
  required Duration operationDelay,
  required Duration timeout,
  required String resultLabel,
  required List<String> sideEffectLog,
  void Function(Completer<String>)? onCreated,
}) {
  final completer = Completer<String>();
  onCreated?.call(completer);

  Timer(operationDelay, () {
    // Note: timeout() did NOT cancel this timer or underlying work.
    sideEffectLog.add('Underlying callback for $resultLabel still ran!');
    if (!completer.isCompleted) {
      completer.complete(resultLabel);
    }
  });

  return completer.future.timeout(timeout);
}

Future<void> main() async {
  final sideEffectLog = <String>[];
  late Completer<String> attempt1Completer;

  try {
    await attemptOperation(
      operationDelay: const Duration(milliseconds: 40),
      timeout: const Duration(milliseconds: 15),
      resultLabel: 'Attempt-1',
      sideEffectLog: sideEffectLog,
      onCreated: (c) => attempt1Completer = c,
    );
  } on TimeoutException {
    print('Attempt 1 timed out!');
    print(
      'Original completer.isCompleted right after timeout: '
      '${attempt1Completer.isCompleted}',
    );
  }

  // Wait so we can observe the late callback from Attempt 1 still completing.
  await Future<void>.delayed(const Duration(milliseconds: 35));
  print('Late observation: ${sideEffectLog.first}');
  print(
    'Attempt 1 completer.isCompleted after late callback: '
    '${attempt1Completer.isCompleted}',
  );

  // Retry safely using a fresh Completer instance.
  final retryResult = await attemptOperation(
    operationDelay: const Duration(milliseconds: 10),
    timeout: const Duration(milliseconds: 50),
    resultLabel: 'Attempt-2',
    sideEffectLog: sideEffectLog,
  );
  print('Retry succeeded with fresh Completer -> $retryResult');
}
