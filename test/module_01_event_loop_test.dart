import 'package:dart_engineering_lab/event_loop_tracer.dart';
import 'package:test/test.dart';

void main() {
  group('Module 01 — Event Loop', () {
    test('runs sync code first, then microtasks, then event queue', () async {
      final log = await traceBasicEventLoopOrder();

      expect(log, [
        '1. sync: start',
        '2. sync: end',
        '3. microtask: scheduleMicrotask 1',
        '4. event: Future 1',
        '5. event: Future 2',
      ]);
    });

    test(
      'drains newly queued microtasks after an event before the next event',
      () async {
        final log = await traceNestedEventLoopOrder();

        expect(log, [
          '1. sync: start',
          '1b. sync: end',
          '2. top-level microtask',
          '3. event A: start',
          '3b. event A: end',
          '4. microtask inside event A',
          '5. event B: queued at top-level',
          '6. event C: scheduled inside event A',
        ]);
      },
    );
  });
}
