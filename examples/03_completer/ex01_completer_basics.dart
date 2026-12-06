/// Module 03 — Example 01: Completer Basics, `Completer<void>` & Double Completion
///
/// Demonstrates `Completer<T>`, `Completer<void>`, `future`, `complete`,
/// `completeError`, `isCompleted`, and `StateError` on double completion.
library;

import 'dart:async';

Future<void> main() async {
  // 1. Standard Completer<T>.
  final completer = Completer<String>();
  print('1. Initial isCompleted: ${completer.isCompleted}');

  Timer(const Duration(milliseconds: 10), () {
    completer.complete('SessionToken-123');
  });

  final token = await completer.future;
  print('2. Resolved value: $token');
  print('3. After complete(), isCompleted: ${completer.isCompleted}');

  // 2. Double completion throws StateError.
  try {
    completer.complete('Duplicate');
  } on StateError catch (e) {
    print('4. Double completion threw StateError: $e');
  }

  // 3. Error completion via completeError().
  final failingCompleter = Completer<String>();
  Timer(const Duration(milliseconds: 10), () {
    failingCompleter.completeError(Exception('Handshake rejected'));
  });

  try {
    await failingCompleter.future;
  } catch (e) {
    print('5. Error completion caught: $e');
  }

  // 4. Completer<void> as a completion signal without a value.
  final readySignal = Completer<void>();
  scheduleMicrotask(() {
    if (!readySignal.isCompleted) readySignal.complete();
  });
  await readySignal.future;
  print('6. Completer<void> signal completed!');
}
