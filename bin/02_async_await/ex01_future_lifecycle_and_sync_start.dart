/// Module 02 — Example 01: Future Lifecycle & Sync Execution Before First Await
///
/// Purpose:
/// Introduce the `Future` lifecycle (uncompleted -> completed with value, with
/// error completion covered in Example 03) and prove that an `async` function
/// runs SYNCHRONOUSLY up until its first `await`.
///
/// New APIs / Concepts Introduced:
/// - `async` / `await`: syntactic support for pausing an async function until a
///   `Future` completes, without blocking the thread.
/// - `Future.delayed(duration)`: creates a `Future` that completes after a delay.
/// - `Future` lifecycle: Uncompleted (pending) -> Completed (with value or error).
///
/// Expected Output:
/// ```text
/// 1. main: calling fetchUser()
/// 2. fetchUser: started synchronously (before first await)
/// 3. main: fetchUser() returned a Future while still pending
/// 4. fetchUser: resumed after await
/// 5. main: received -> User(Alice)
/// ```
///
/// Execution Order Explanation:
/// 1. Calling `fetchUser()` immediately executes its body synchronously (`2`).
/// 2. When execution hits `await Future.delayed(...)`, `fetchUser()` suspends
///    and immediately returns an uncompleted `Future<String>` to `main()` (`3`).
/// 3. Once the timer fires, the remainder of `fetchUser()` resumes (`4`) and
///    completes the returned `Future`, resuming `main()` (`5`).
///
/// Common Mistakes:
/// - Thinking `async` makes the entire function run on another thread or defer
///   its first line automatically. Everything before the first `await` is sync!
/// - Forgetting `await` on an async call, causing the caller to continue before
///   the work finishes.
///
/// Realistic Flutter Use Case:
/// In a Flutter controller or `initState()`, calling an `async` method `loadData()`
/// runs synchronous setup (like setting `isLoading = true`) immediately before
/// the first `await httpClient.get(...)` suspends for network I/O.
library;

Future<String> fetchUser() async {
  print('2. fetchUser: started synchronously (before first await)');

  // Suspension point: control returns to the caller until this Future completes.
  await Future<void>.delayed(const Duration(milliseconds: 20));

  print('4. fetchUser: resumed after await');
  return 'User(Alice)';
}

Future<void> main() async {
  print('1. main: calling fetchUser()');

  final Future<String> userFuture = fetchUser();
  print('3. main: fetchUser() returned a Future while still pending');

  final user = await userFuture;
  print('5. main: received -> $user');
}
