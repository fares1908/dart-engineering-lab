import 'package:test/test.dart';

void main() {
  group('Module 02 — Future and Async/Await', () {
    test('executes async body synchronously until the first await', () async {
      final steps = <String>[];

      Future<String> asyncTask() async {
        steps.add('inside:before-await');
        await Future<void>.value();
        steps.add('inside:after-await');
        return 'done';
      }

      steps.add('caller:before-call');
      final future = asyncTask();
      steps.add('caller:after-call');

      final result = await future;
      expect(result, 'done');
      expect(steps, [
        'caller:before-call',
        'inside:before-await',
        'caller:after-call',
        'inside:after-await',
      ]);
    });

    test(
      'Future.wait preserves result order across concurrent futures',
      () async {
        Future<String> make(String value) async {
          await Future<void>.value();
          return value;
        }

        final results = await Future.wait([
          make('first'),
          make('second'),
          make('third'),
        ]);

        expect(results, ['first', 'second', 'third']);
      },
    );

    test('try/catch catches errors thrown inside async functions', () async {
      Future<void> failing() async {
        await Future<void>.value();
        throw const FormatException('bad payload');
      }

      await expectLater(failing(), throwsA(isA<FormatException>()));
    });
  });
}
