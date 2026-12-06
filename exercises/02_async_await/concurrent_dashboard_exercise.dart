/// Exercise 02 — Concurrent Dashboard Loading
///
/// Goal:
/// Implement `loadDashboardConcurrently()` so `fetchUser()`, `fetchOrders()`,
/// and `fetchOffers()` start concurrently using `Future.wait` instead of waiting
/// sequentially.
library;

Future<String> fetchUser() async {
  await Future<void>.delayed(const Duration(milliseconds: 30));
  return 'User(Fares)';
}

Future<String> fetchOrders() async {
  await Future<void>.delayed(const Duration(milliseconds: 30));
  return 'Orders(3)';
}

Future<String> fetchOffers() async {
  await Future<void>.delayed(const Duration(milliseconds: 30));
  return 'Offers(5)';
}

Future<List<String>> loadDashboardConcurrently() async {
  // TODO: Replace sequential awaits with Future.wait([ ... ]).
  throw UnimplementedError('Implement concurrent loading with Future.wait.');
}

Future<void> main() async {
  try {
    final watch = Stopwatch()..start();
    final items = await loadDashboardConcurrently();
    watch.stop();
    print('Loaded $items in ${watch.elapsedMilliseconds} ms');
  } on UnimplementedError catch (e) {
    print('Exercise pending: $e');
  }
}
