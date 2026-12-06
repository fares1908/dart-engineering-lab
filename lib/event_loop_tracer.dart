import 'dart:async';

/// Traces deterministic Event Loop execution order for synchronous statements,
/// microtasks, and event-queue callbacks.
Future<List<String>> traceBasicEventLoopOrder() async {
  final log = <String>[];

  log.add('1. sync: start');

  // Queued on the Event Queue.
  Future<void>(() => log.add('4. event: Future 1'));

  // Queued on the Microtask Queue (drained before the Event Queue).
  scheduleMicrotask(() => log.add('3. microtask: scheduleMicrotask 1'));

  // Queued on the Event Queue after Future 1.
  Future<void>(() => log.add('5. event: Future 2'));

  log.add('2. sync: end');

  // Yield until queued microtasks and events have completed.
  await Future<void>.delayed(Duration.zero);
  return log;
}

/// Traces nested scheduling where an event callback queues both a microtask
/// and another event.
Future<List<String>> traceNestedEventLoopOrder() async {
  final log = <String>[];

  log.add('1. sync: start');

  Future<void>(() {
    log.add('3. event A: start');
    Future<void>.microtask(() => log.add('4. microtask inside event A'));
    Future<void>(() => log.add('6. event C: scheduled inside event A'));
    log.add('3b. event A: end');
  });

  Future<void>(() {
    log.add('5. event B: queued at top-level');
  });

  scheduleMicrotask(() => log.add('2. top-level microtask'));

  log.add('1b. sync: end');

  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  return log;
}
