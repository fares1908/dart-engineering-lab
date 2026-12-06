/// Exercise 01 — Event Loop Order Prediction
///
/// Goal:
/// Predict the exact output list produced by `runSequence()`, then fill in
/// `expectedOrder()` and run this file to verify your prediction.
library;

import 'dart:async';

Future<List<String>> runSequence() async {
  final log = <String>[];

  log.add('A');
  Future<void>(() => log.add('B'));
  scheduleMicrotask(() {
    log.add('C');
    Future<void>(() => log.add('D'));
  });
  Future<void>.microtask(() => log.add('E'));
  log.add('F');

  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  return log;
}

List<String> expectedOrder() {
  // TODO: Replace this throw with the predicted List<String>, e.g. ['A', ...].
  throw UnimplementedError('Fill in your Event Loop prediction here.');
}

Future<void> main() async {
  final actual = await runSequence();
  try {
    final predicted = expectedOrder();
    print('Predicted: $predicted');
    print('Actual:    $actual');
    print('Match:     ${predicted.join(',') == actual.join(',')}');
  } on UnimplementedError catch (e) {
    print('Exercise pending: $e');
    print('Run solutions/01_event_loop/predict_order_solution.dart to check.');
  }
}
