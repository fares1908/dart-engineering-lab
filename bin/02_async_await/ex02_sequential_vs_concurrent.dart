/// Module 02 — Example 02: Sequential Await vs Concurrent Future.wait
///
/// Purpose:
/// Compare awaiting independent futures one-by-one (sequential) against
/// launching them together and waiting with `Future.wait` (concurrent).
///
/// New APIs / Concepts Introduced:
/// - Sequential `await`: starts task B only after task A finishes.
/// - `Future.wait(futures)`: waits concurrently for multiple independent futures
///   and returns a `List` of their results in the same order.
/// - `Stopwatch`: measures elapsed wall-clock time.
///
/// Expected Output (timings approximate):
/// ```text
/// Running sequentially...
/// Sequential results: [Profile, Notifications] in ~80 ms
/// Running concurrently with Future.wait...
/// Concurrent results: [Profile, Notifications] in ~40 ms
/// ```
///
/// Execution Order Explanation:
/// - Sequential: `fetchProfile` takes ~40ms, THEN `fetchNotifications` starts
///   and takes ~40ms -> total ~80ms.
/// - Concurrent: both futures are created before `await`, so both timers run
///   at the same time -> total equals the slowest task (~40ms).
///
/// Common Mistakes:
/// - Writing `await a(); await b();` when `b()` does not depend on `a()`'s
///   result, unnecessarily doubling screen load time.
/// - Using `Future.wait` when task B actually depends on task A's output.
///
/// Realistic Flutter Use Case:
/// Loading a Flutter Home screen that needs user profile, recent orders, and
/// feature flags from three independent API endpoints using `Future.wait`.
library;

Future<String> fetchItem(String label, Duration delay) async {
  await Future<void>.delayed(delay);
  return label;
}

Future<void> main() async {
  const delay = Duration(milliseconds: 40);

  print('Running sequentially...');
  final seqWatch = Stopwatch()..start();
  final profileSeq = await fetchItem('Profile', delay);
  final notifSeq = await fetchItem('Notifications', delay);
  seqWatch.stop();
  print(
    'Sequential results: [$profileSeq, $notifSeq] in ~${seqWatch.elapsedMilliseconds} ms',
  );

  print('Running concurrently with Future.wait...');
  final concWatch = Stopwatch()..start();
  final results = await Future.wait<String>([
    fetchItem('Profile', delay),
    fetchItem('Notifications', delay),
  ]);
  concWatch.stop();
  print('Concurrent results: $results in ~${concWatch.elapsedMilliseconds} ms');
}
