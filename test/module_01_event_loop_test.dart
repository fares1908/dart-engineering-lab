import 'package:dart_engineering_lab/event_loop_tracer.dart';
import 'package:test/test.dart';

void main() {
  group('Module 01 — Event Loop', () {
    test('runs sync code first, then microtasks, then event queue', () async {
      final log = await traceEventLoopOrder();

      expect(log, [
        '1. sync: start',
        '2. sync: end',
        '3. microtask: scheduleMicrotask 1',
        '4. event: Future 1',
        '5. event: Future 2',
      ]);
    });

    test(
      'drains microtasks scheduled inside an event before the next event',
      () async {
        final log = await traceNestedExecutionOrder();

        expect(log, [
          '1. sync: start',
          '1b. sync: end',
          '2. top-level microtask',
          '3. event A: start',
          '3b. event A: end',
          '4. microtask inside event A',
          '5. event B: already queued before event A ran',
          '6. event C: scheduled inside event A',
        ]);
      },
    );
  });
}
