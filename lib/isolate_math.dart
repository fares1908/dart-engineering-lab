/// Pure-Dart numerical helpers used to demonstrate CPU-bound workloads
/// across async, Isolate.run, and PersistentWorker examples.
library;

/// Returns the frame budget in milliseconds for a given display refresh rate.
///
/// Common mobile refresh rates:
/// - 60 Hz -> ~16.67 ms
/// - 90 Hz -> ~11.11 ms
/// - 120 Hz -> ~8.33 ms
double frameBudgetMs(int refreshRateHz) {
  if (refreshRateHz <= 0) {
    throw ArgumentError.value(refreshRateHz, 'refreshRateHz', 'Must be > 0');
  }
  return 1000.0 / refreshRateHz;
}

/// Counts prime numbers from 2 up to [limit] (inclusive) using trial division.
///
/// Trial division is intentionally used here as a simple, self-contained
/// CPU-bound operation so isolate offloading benefits are easy to observe.
int countPrimesUpTo(int limit) {
  if (limit < 2) return 0;

  var count = 0;
  for (var candidate = 2; candidate <= limit; candidate++) {
    if (_isPrime(candidate)) {
      count++;
    }
  }
  return count;
}

bool _isPrime(int n) {
  if (n < 2) return false;
  if (n == 2) return true;
  if (n.isEven) return false;
  for (var divisor = 3; divisor * divisor <= n; divisor += 2) {
    if (n % divisor == 0) return false;
  }
  return true;
}

/// Computes the sum of squares `1^2 + 2^2 + ... + n^2`.
///
/// Used as a lightweight numerical task in persistent worker examples.
int sumOfSquares(int n) {
  if (n < 0) {
    throw ArgumentError.value(n, 'n', 'Must be non-negative');
  }
  var total = 0;
  for (var i = 1; i <= n; i++) {
    total += i * i;
  }
  return total;
}
