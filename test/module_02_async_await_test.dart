import 'dart:async';

import 'package:dart_engineering_lab/frame_budget.dart';
import 'package:test/test.dart';

void main() {
  group('Module 02 — Futures and Async/Await', () {
    test('executes async body synchronously until the first await', () async {
      final steps = <String>[];

      Future<String> load() async {
        steps.add('inside:before-await');
        await Future<void>.value();
        steps.add('inside:after-await');
        return 'ok';
      }

      steps.add('caller:before-call');
      final pending = load();
      steps.add('caller:after-call');

      expect(await pending, 'ok');
      expect(steps, [
        'caller:before-call',
        'inside:before-await',
        'caller:after-call',
        'inside:after-await',
      ]);
    });

    test('Future.wait returns results in input order', () async {
      final a = Completer<String>();
      final b = Completer<String>();
      final c = Completer<String>();
      final results = Future.wait([a.future, b.future, c.future]);

      c.complete('C');
      b.complete('B');
      a.complete('A');
      expect(await results, ['A', 'B', 'C']);
    });

    test('try/catch catches async exceptions', () async {
      Future<void> fail() async {
        await Future<void>.value();
        throw const FormatException('invalid');
      }

      String? caughtMessage;
      try {
        await fail();
      } on FormatException catch (error) {
        caughtMessage = error.message;
      }
      expect(caughtMessage, 'invalid');
    });

    test('calculates frame budgets at 60, 90, and 120 Hz', () {
      expect(frameBudgetMs(60), closeTo(16.67, 0.01));
      expect(frameBudgetMs(90), closeTo(11.11, 0.01));
      expect(frameBudgetMs(120), closeTo(8.33, 0.01));
    });
  });
}
