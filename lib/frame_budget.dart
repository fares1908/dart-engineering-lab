/// Pure Dart utilities for demonstrating frame budgets and CPU-bound work.
library;

/// Returns the per-frame time budget in milliseconds for [refreshRateHz].
///
/// Examples:
/// - `60 Hz` -> ~`16.67 ms`
/// - `90 Hz` -> ~`11.11 ms`
/// - `120 Hz` -> ~`8.33 ms`
double frameBudgetMs(int refreshRateHz) {
  if (refreshRateHz <= 0) {
    throw ArgumentError.value(refreshRateHz, 'refreshRateHz', 'Must be > 0');
  }
  return 1000.0 / refreshRateHz;
}

/// Counts prime numbers from `2` up to [limit] (inclusive) using trial
/// division.
///
/// Kept intentionally simple as a deterministic CPU-bound workload for
/// comparing Main Isolate blocking against background isolate execution.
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
