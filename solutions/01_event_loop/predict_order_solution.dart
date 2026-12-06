/// Solution 01 — Event Loop Order Prediction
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

List<String> expectedOrder() => ['A', 'F', 'C', 'E', 'B', 'D'];

Future<void> main() async {
  final actual = await runSequence();
  final predicted = expectedOrder();
  print('Predicted: $predicted');
  print('Actual:    $actual');
  print('Match:     ${predicted.join(',') == actual.join(',')}');
}
