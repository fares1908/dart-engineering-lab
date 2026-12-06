import 'dart:async';

/// Records the deterministic execution order of synchronous code, microtasks,
/// and event-queue callbacks.
Future<List<String>> traceEventLoopOrder() async {
  final log = <String>[];

  log.add('1. sync: start');

  // Event Queue: scheduled via Future(...) (equivalent to Timer.run).
  Future(() => log.add('4. event: Future 1'));

  // Microtask Queue: runs after synchronous code finishes, before Event Queue.
  scheduleMicrotask(() => log.add('3. microtask: scheduleMicrotask 1'));

  // Event Queue: second event queued after Future 1.
  Future(() => log.add('5. event: Future 2'));

  log.add('2. sync: end');

  // Wait for queued microtasks and events to drain before returning the log.
  await Future<void>.delayed(Duration.zero);
  return log;
}

/// Records execution order when microtasks and futures are nested inside
/// another event callback.
Future<List<String>> traceNestedExecutionOrder() async {
  final log = <String>[];

  log.add('1. sync: start');

  Future(() {
    log.add('3. event A: start');
    scheduleMicrotask(() => log.add('4. microtask inside event A'));
    Future(() => log.add('6. event C: scheduled inside event A'));
    log.add('3b. event A: end');
  });

  Future(() {
    log.add('5. event B: already queued before event A ran');
  });

  scheduleMicrotask(() => log.add('2. top-level microtask'));

  log.add('1b. sync: end');

  // Drain all scheduled turns cleanly.
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  return log;
}
