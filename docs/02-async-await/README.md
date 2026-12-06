**Language:** **English** | [المصرية (Egyptian Arabic)](README.ar.md) | [← Previous: Module 01](../01-event-loop/README.md) | [Root README](../../README.md) | [Next: Module 03 →](../03-completer/README.md)

# Module 02 — Futures and Async/Await

## 1. Learning Objectives
By the end of this chapter, you will be able to:
- Explain the three states of a `Future<T>` lifecycle (**pending**, **completed with value**, **completed with error**).
- Trace exactly what executes *before* and *after* an `await` expression.
- Distinguish awaited operations from intentionally `unawaited` operations.
- Choose between sequential `await` and concurrent `Future.wait`.
- Explain why `async`/`await` handles **I/O-bound** waiting cleanly yet fails to prevent UI **jank** for **CPU-bound** work on Flutter's Main Isolate.
- Calculate frame budgets at **60 Hz**, **90 Hz**, and **120 Hz**.

## 2. Prerequisites
- [Module 01 — The Dart Event Loop](../01-event-loop/README.md)

## 3. Technical Terminology
| Term | Definition |
| :--- | :--- |
| **`Future<T>`** | Object representing a single asynchronous computation that will later resolve to a value of type `T` or an error. |
| **Suspension (`await`)** | Pausing the current `async` function and returning control to the Event Loop without blocking the thread until the awaited `Future` completes. |
| **Unawaited Future** | A `Future` started without awaiting its completion (explicitly documented with `unawaited(...)` from `dart:async` when intentional). |
| **I/O-Bound Operation** | Work limited by waiting on external I/O (network requests, disk reads, database queries, timers) where the CPU is mostly idle. |
| **CPU-Bound Operation** | Work limited by raw CPU calculation speed (large loops, encryption, heavy JSON parsing, image processing). |
| **Blocking vs. Non-Blocking** | Blocking keeps the isolate thread occupied so nothing else can run; non-blocking yields to the Event Loop while waiting. |
| **Frame Budget** | Maximum time (`1000 / refreshRateHz` ms) Flutter has to build, layout, and paint one frame cleanly. |
| **UI Jank** | Visible stutter or dropped animation frames caused by missing the display's frame budget. |

## 4. Real-Life Analogy
Ordering food at a restaurant:
- **Blocking:** You stand frozen at the counter staring at the chef until the burger is cooked. Nobody else in line can order.
- **Non-Blocking (`Future` + `await`):** The cashier hands you a buzzer (**pending `Future`**), and you sit down so other customers can order while the kitchen cooks.
- If you wait for the burger before ordering fries, you wait twice. If you place the second order right away, preparation can overlap. `Future.wait` is like waiting until both orders are ready.
- **Why `async` is NOT a new thread:** Putting a "buzzer" label on a job where *you yourself* must chop 500 onions (**CPU-bound**) does not hire a second chef—your hands are still busy chopping!

**Predict before you read on.** You call `load()` and immediately print `caller`. Inside `load()`, you print `start`, await `Future<void>.value()`, then print `end`. Which line appears last?

<details>
<summary>Check your prediction</summary>

You get `start`, `caller`, `end`. Even with an already completed future, execution after this `await` resumes later.

</details>

## 5. Beginner Explanation
A **`Future<T>`** is always in one of three states:
1. **Uncompleted (Pending):** The work is still in progress.
2. **Completed with Value:** The work succeeded and holds a value of type `T`.
3. **Completed with Error:** The work failed and holds an error + `StackTrace`.

When you mark a function `async`:
- It **always** returns a `Future`.
- It **does NOT** jump to another thread or defer its start!
- Every line **before the first `await`** runs **synchronously** the instant you call the function.
- At `await`, the function suspends and its caller can continue. Even with `await Future.value(42)`, the code after the `await` resumes later.

## 6. Step-by-Step Execution
Trace calling `fetchProfile()` in `ex01_future_lifecycle_and_await.dart`:
1. `main()` prints `'1. main: calling fetchProfile()'`.
2. `fetchProfile()` starts **synchronously** and immediately prints `'2. fetchProfile: started synchronously before first await'`.
3. `fetchProfile()` hits `await Future.delayed(...)`, suspends, and immediately returns a **pending** `Future<String>` to `main()`.
4. `main()` stores it in `pendingFuture` and prints `'3. main: received pending Future immediately'`.
5. `main()` reaches `await pendingFuture` and suspends until the 20 ms timer fires.
6. The timer fires -> `fetchProfile()` resumes, prints `'4. fetchProfile: resumed after await'`, and returns `'Profile(Fares)'`, completing `pendingFuture`.
7. `main()` resumes and prints `'5. main: awaited result -> Profile(Fares)'`.

## 7. Internal Technical Behavior
- **Execution order and collecting results**
  - **Language Guarantee:** Dart specifies that an `async` function runs synchronously up to its first `await` expression, and that `await e` suspends execution until `e` completes without blocking other turns on the isolate.
  - By default, if a request fails, `Future.wait` waits for all the futures to settle before reporting the first error. With `eagerError: true`, it reports that error sooner while the other operations continue.
- **Unawaited Operations (`unawaited(...)`):**
  - If you call an async function without `await`, it still starts synchronously up to its first `await`, then finishes independently later. Unhandled errors inside an unawaited `Future` escape to the current `Zone`'s uncaught error handler! Use `unawaited(myFuture)` from `dart:async` only for intentional fire-and-forget work whose errors are handled internally.

## 8. Intermediate & Advanced Explanations
### Sequential vs. Concurrent Execution
- **Sequential (`await a(); await b();`):** `b()` does not even *start* until `a()` finishes. Total duration ≈ `time(a) + time(b)`. Necessary when `b()` depends on `a()`'s result.
- In `Future.wait([a(), b()])`, Dart calls `a()` first. As soon as it returns its future, Dart calls `b()`. Their I/O waits can overlap. `Future.wait` collects the results in input order. Heavy synchronous work at the start of `a()` delays the call to `b()`.

### Why `async` Does Not Prevent UI Jank for CPU-Bound Work
`async`/`await` provides **cooperative concurrency on one isolate** (the Main/UI Isolate in Flutter). It works wonders for **I/O-bound** waits because the OS handles network/disk waiting while Dart's Event Loop keeps drawing frames.

However, a heavy **CPU-bound** calculation inside an `async` function does not yield while looping! It blocks the Main Isolate completely, causing Flutter to miss its frame budget:
- **60 Hz:** `1000 / 60` ≈ **16.67 ms** per frame
- **90 Hz:** `1000 / 90` ≈ **11.11 ms** per frame
- **120 Hz:** `1000 / 120` ≈ **8.33 ms** per frame

Any synchronous work exceeding `8.33 ms` on a 120 Hz screen drops frames and produces visible **jank**.

## 9. Mermaid Diagrams & Execution Timelines

```mermaid
stateDiagram-v2
    [*] --> Pending: "async function called or Future created"
    Pending --> CompletedValue: "returns value T"
    Pending --> CompletedError: "throws error"
    CompletedValue --> [*]
    CompletedError --> [*]
```

```mermaid
sequenceDiagram
    participant Main as Main Isolate
    participant A as fetchEndpoint(UserProfile, 40ms)
    participant B as fetchEndpoint(Notifications, 40ms)

    Note over Main,B: Sequential (~80ms total)
    Main->>A: start
    A-->>Main: UserProfile (40ms)
    Main->>B: start
    B-->>Main: Notifications (80ms)

    Note over Main,B: Concurrent with Future.wait (~40ms total)
    Main->>A: start
    Main->>B: start
    A-->>Main: UserProfile (40ms)
    B-->>Main: Notifications (40ms)
```

## 10. Small Runnable Examples
- **Example 01:** [`examples/02_async_await/ex01_future_lifecycle_and_await.dart`](../../examples/02_async_await/ex01_future_lifecycle_and_await.dart) — lifecycle states, sync execution before first `await`, `unawaited`.
- **Example 02:** [`examples/02_async_await/ex02_sequential_vs_concurrent.dart`](../../examples/02_async_await/ex02_sequential_vs_concurrent.dart) — sequential vs `Future.wait` timing comparison.
- **Example 03:** [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) — I/O wait vs CPU blocking and 60/90/120 Hz budgets.

## 11. Complete Practical Example
From [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart):

```dart
import 'dart:async';
import 'package:dart_engineering_lab/frame_budget.dart';

Future<void> nonBlockingIoWait() async {
  await Future<void>.delayed(const Duration(milliseconds: 45));
}

Future<int> cpuWorkMarkedAsync(int limit) async {
  return countPrimesUpTo(limit);
}

Future<void> main() async {
  for (final hz in [60, 90, 120]) {
    print('  $hz Hz -> ${frameBudgetMs(hz).toStringAsFixed(2)} ms/frame');
  }
  // Timer ticks fire smoothly during nonBlockingIoWait(),
  // but observe 0 ticks during cpuWorkMarkedAsync(300000).
}
```

## 12. Expected Output
Running [`ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) outputs (exact ms/ticks depend on machine speed):

```text
Flutter Frame Budgets:
  60 Hz -> 16.67 ms/frame
  90 Hz -> 11.11 ms/frame
  120 Hz -> 8.33 ms/frame
I/O-bound await allowed 4 frame ticks while waiting.
CPU-bound async blocked Main Isolate for 48 ms (primes: 25997, ticks during loop: 0 -> jank!).
```

## 13. Real-World Flutter Use Cases
- **Dashboard initial load.** Start the profile, cart, and banner requests without awaiting each one in turn. Use `Future.wait` to render the dashboard once all three results arrive.
- **Pre-`await` State Setup:** Calling `setState(() => isLoading = true)` or emitting a loading state *before* the first `await` inside an `async` Cubit/controller method works immediately because code before the first `await` is synchronous.
- **Diagnosing Scroll Jank:** Moving large `jsonDecode` or cryptographic hashing off the Main Isolate (Module 04) because `async` alone exceeds the `8.33 ms` 120 Hz budget.

## 14. When to Use & When Not to Use
- **Use `async` / `await`:** For network HTTP requests, local disk/database I/O, timers, and user-driven async workflows.
- **Use `Future.wait`:** When multiple independent futures can run concurrently.
- **Do NOT rely on `async` alone:** For heavy CPU loops—offload to an `Isolate` (Module 04).

## 15. Common Mistakes & Misconceptions
1. **Thinking `async` moves code to a background thread:** Wrong—everything runs on the caller's isolate, and lines before the first `await` run synchronously.
2. **Forgetting `await` accidentally:** Causes race conditions or silently missed errors.
3. **Unbounded `Future.wait` on thousands of HTTP calls:** Can overwhelm sockets or hit API rate limits; batch large workloads instead.
4. **Assuming `Future.wait` cancels remaining futures or fails immediately by default:** `eagerError` defaults to `false`, and completed futures cannot be forcibly cancelled by `Future.wait` alone.

## 16. Performance Considerations
- Every `Future` allocation and closure suspension has negligible cost compared to network I/O, so favor readability with `async`/`await`.
- Keep synchronous work on the UI isolate well below `8.33 ms` on 120 Hz devices.

## 17. Platform-Specific Limitations
- On both Native and Web, `async`/`await` schedules continuations on the single event loop without creating threads. On Web, blocking synchronous loops freeze the browser tab's UI thread identically to freezing Flutter's Main Isolate on mobile.

## 18. Best Practices
- Always handle errors cleanly around `await` with `try` / `on SpecificException catch`.
- Mark intentional fire-and-forget calls explicitly with `unawaited(...)` and handle errors inside them.
- Group independent I/O calls with `Future.wait` (or Dart 3 records `.wait` extension where appropriate).

## 19. Interview Questions with Model Answers

### Q1: When does an `async` function pause, and what executes synchronously?
- **Model Answer:** An `async` function executes synchronously from its first line right up until the first `await` expression on an uncompleted `Future`. At that `await`, it suspends and immediately returns an uncompleted `Future` to the caller so the Event Loop can continue running other tasks.
- **Common Incorrect Answer:** *"Adding `async` pushes the whole function onto the Event Queue or a background thread."* -> **Why wrong:** Code before the first `await` runs immediately and synchronously on the current isolate.

### Q2: Why does wrapping a 50 ms `jsonDecode` in `Future(() => jsonDecode(bigJson))` still cause Flutter UI jank?
- **Model Answer:** `Future(...)` schedules the work on the **same** Main Isolate's Event Queue. Once it starts running, `jsonDecode` holds the Main Isolate CPU for 50 ms without yielding—exceeding the `16.67 ms` (60 Hz) and `8.33 ms` (120 Hz) frame budgets.
- **Common Incorrect Answer:** *"`Future(...)` runs the JSON decode in the background while frames keep rendering."* -> **Why wrong:** A `Future` does not create another isolate or OS thread.

## 20. Practical Exercises & Solutions
- **Exercise:** [`exercises/02_async_await/concurrent_dashboard_exercise.dart`](../../exercises/02_async_await/concurrent_dashboard_exercise.dart)
- **Solution:** [`solutions/02_async_await/concurrent_dashboard_solution.dart`](../../solutions/02_async_await/concurrent_dashboard_solution.dart)
- **Automated Tests:** [`test/module_02_async_await_test.dart`](../../test/module_02_async_await_test.dart)

## 21. Key Takeaways
- Code before the first `await` runs synchronously.
- `await` suspends without blocking the isolate; loops block the isolate.
- Use `Future.wait` for independent concurrent I/O (`eagerError` defaults to `false`).
- Keep Main Isolate CPU work under `16.67 ms` (60 Hz) / `8.33 ms` (120 Hz).

## 22. Official References
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)

