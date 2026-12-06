/// Solution 02 — Concurrent Dashboard Loading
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

Future<List<String>> loadDashboardConcurrently() {
  return Future.wait<String>([fetchUser(), fetchOrders(), fetchOffers()]);
}

Future<void> main() async {
  final watch = Stopwatch()..start();
  final items = await loadDashboardConcurrently();
  watch.stop();
  print('Loaded $items in ~${watch.elapsedMilliseconds} ms');
}
