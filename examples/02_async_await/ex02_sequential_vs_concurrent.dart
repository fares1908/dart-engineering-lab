/// Module 02 — Example 02: Sequential Await vs Concurrent Future.wait
///
/// Compares awaiting independent futures sequentially against running them
/// concurrently with `Future.wait`.
library;

Future<String> fetchEndpoint(String name, Duration delay) async {
  await Future<void>.delayed(delay);
  return name;
}

Future<void> main() async {
  const latency = Duration(milliseconds: 40);

  final seqWatch = Stopwatch()..start();
  final a = await fetchEndpoint('UserProfile', latency);
  final b = await fetchEndpoint('Notifications', latency);
  seqWatch.stop();
  print('Sequential [$a, $b] took ~${seqWatch.elapsedMilliseconds} ms');

  final concWatch = Stopwatch()..start();
  final results = await Future.wait<String>([
    fetchEndpoint('UserProfile', latency),
    fetchEndpoint('Notifications', latency),
  ]);
  concWatch.stop();
  print(
    'Concurrent Future.wait $results took ~${concWatch.elapsedMilliseconds} ms',
  );
}
