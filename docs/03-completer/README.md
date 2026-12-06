**Language:** **English** | [المصرية (Egyptian Arabic)](README.ar.md) | [← Previous: Module 02](../02-async-await/README.md) | [Root README](../../README.md) | [Next: Module 04 →](../04-isolates/README.md)

# Module 03 — Completer

## 1. Learning Objectives
By the end of this chapter, you will be able to:
- Explain why `Completer<T>` exists alongside `Future<T>` (separating read-only waiting from write-side resolution).
- Use `Completer<T>`, `Completer<void>`, `future`, `complete()`, `completeError()`, and `isCompleted`.
- Prevent `StateError` caused by double completion.
- Convert callback-based and event-driven APIs into clean `Future`-returning functions.
- Explain why `completer.future.timeout(...)` neither completes the original `Completer` nor cancels the underlying operation, and implement safe retries using a fresh `Completer`.

## 2. Prerequisites
- [Module 01 — The Dart Event Loop](../01-event-loop/README.md)
- [Module 02 — Futures and Async/Await](../02-async-await/README.md)

## 3. Technical Terminology
| Term | Definition |
| :--- | :--- |
| **`Completer<T>`** | Producer-side controller in `dart:async` that creates a `Future<T>` and resolves or rejects it manually later. |
| **`completer.future`** | The read-only `Future<T>` handed to consumers so they can `await` or attach `.then()`. |
| **`complete([value])`** | Resolves `completer.future` with a value (or no argument for `Completer<void>`). |
| **`completeError(error, [stackTrace])`** | Rejects `completer.future` with an error (and optional `StackTrace`). |
| **`isCompleted`** | Boolean getter returning `true` once `complete()` or `completeError()` has been called. |
| **Double Completion** | Calling `complete()` or `completeError()` a second time on the same `Completer`, which throws `StateError`. |
| **Callback-to-Future Adapter** | Wrapping an `onSuccess`/`onError` callback API with a `Completer` to return a `Future`. |

## 4. Real-Life Analogy
Imagine a **sealed envelope and a remote trigger**:
- Normally (`async` function), the kitchen finishes cooking and hands over the meal directly via `return`.
- With a **`Completer`**, you hand the waiter an **empty claim ticket (`completer.future`)** while you keep the **control button (`completer`)** in your pocket.
- Anyone holding the ticket can *only wait* (`await`); they cannot write a fake result onto it.
- Later, from a totally different callback or event listener, you press `complete(value)` (success) or `completeError(error)` (failure)—**once and only once**.

**Predict before you read on.** A callback is due after 40 ms. You await `completer.future.timeout(...)` with a 15 ms limit. When the timeout fires, can the callback still complete the original future?

<details>
<summary>Check your prediction</summary>

Yes. The timeout completes the future you are awaiting with an error. The callback can still complete the original future at 40 ms.

</details>

## 5. Beginner Explanation
Why doesn't `Future<T>` have a `future.complete(value)` method directly on itself?
Because of **encapsulation (read/write separation)**:
- **Consumer side (`Future<T>`):** Read-only. Callers can `await`, `.then()`, or `.catchError()`, but cannot hijack or prematurely complete the future from outside.
- **Producer side (`Completer<T>`):** Write/control side. Held privately by the code responsible for producing the result.

When your code deals with an API that **does not return a `Future`**—such as a legacy `onSuccess`/`onError` callback SDK, a one-time stream/socket event, or an isolate handshake—you cannot directly `await` it. `Completer<T>` bridges that callback/event world into `async`/`await`.

## 6. Step-by-Step Execution
Trace converting a callback API in [`ex02_callback_to_future.dart`](../../examples/03_completer/ex02_callback_to_future.dart):
1. Caller calls `fetchAddressAsync()`.
2. `fetchAddressAsync()` creates `final completer = Completer<String>();` (`isCompleted` is `false`).
3. It calls `legacyFetchAddress(...)`, passing `onSuccess` and `onError` closures that capture `completer`.
4. `fetchAddressAsync()` immediately returns `completer.future` (still pending).
5. Caller pauses at `await fetchAddressAsync()`.
6. 15 ms later, `legacyFetchAddress` invokes `onSuccess('Cairo, Egypt')`.
7. Inside `onSuccess`, `if (!completer.isCompleted)` passes, `completer.complete('Cairo, Egypt')` executes, `isCompleted` flips to `true`, and the caller resumes with `'Cairo, Egypt'`.

## 7. Internal Technical Behavior
- **Language / Standard Library Guarantee:**
  - A new `Completer<T>()` exposes a pending `future`. Give that future to the caller and keep the completer with the code that will supply the result.
  - With the default `Completer()`, calling `complete(value)` immediately sets `isCompleted` to `true`. Code awaiting that value resumes asynchronously.
  - A second call to `complete()` or `completeError()` on the same completer throws a `StateError`.
- **Note on `Completer.sync()`:**
  - `dart:async` also provides `Completer.sync()`, which notifies listeners synchronously at the call site of `complete()`. Official Dart documentation recommends avoiding `Completer.sync()` unless completion occurs strictly in tail position of another async event, as misusing it breaks `Future` callback ordering invariants.
- **Timeout Behavior (`future.timeout(...)`):**
  - Calling `completer.future.timeout(duration)` creates a **derived `Future`** that throws `TimeoutException` if `completer.future` does not complete in time.
  - **Crucial detail:** Timing out that derived `Future` does **NOT** complete the original `Completer` (`completer.isCompleted` remains `false`), and does **NOT** automatically cancel the underlying `Timer`, network request, or SDK work!

## 8. Intermediate & Advanced Explanations
### `Completer<void>`
When you only need a readiness or completion signal without a return value (e.g., waiting for initialization to finish), use `Completer<void>()` and call `completer.complete()` with no argument.

### Safe Timeout & Retry Pattern
Because `.timeout()` leaves the original `Completer` pending and its underlying callback still alive:
1. **Never reuse the same `Completer` on retry!** If attempt 1's late callback fires during attempt 2, it could either resolve attempt 2 with stale data or crash with `StateError` if attempt 2 completes too.
2. **Create a brand-new `Completer` inside each retry attempt.**
3. **Always guard late callbacks** with `if (!completer.isCompleted)` so stale callbacks on attempt 1 finish harmlessly without throwing.
4. If the underlying operation supports cancellation (such as cancelling a `Timer` or `StreamSubscription`), cancel it explicitly in `onTimeout` or `try/catch`.

## 9. Mermaid Diagrams & Execution Timelines

```mermaid
stateDiagram-v2
    [*] --> Pending: "Completer<T>() created (isCompleted == false)"
    Pending --> CompletedValue: "complete(value)"
    Pending --> CompletedError: "completeError(error)"
    CompletedValue --> [*]: "isCompleted == true"
    CompletedError --> [*]: "isCompleted == true"
    Pending --> TimedOutDerivedFuture: "future.timeout() throws TimeoutException"
    TimedOutDerivedFuture --> Pending: "Original Completer is STILL pending!"
```

```mermaid
sequenceDiagram
    participant Caller
    participant Attempt1 as Completer #1
    participant Timer1 as Underlying Callback #1
    participant Attempt2 as Completer #2

    Caller->>Attempt1: await attempt1.future.timeout(15ms)
    Note over Caller,Attempt1: At 15ms: TimeoutException thrown!
    Note over Attempt1: attempt1.isCompleted is STILL false!
    Caller->>Attempt2: Retry creates NEW Completer #2
    Timer1-->>Attempt1: Late callback arrives at 40ms -> completes #1 harmlessly
    Attempt2-->>Caller: Completer #2 resolves cleanly with fresh result
```

## 10. Small Runnable Examples
- **Example 01:** [`examples/03_completer/ex01_completer_basics.dart`](../../examples/03_completer/ex01_completer_basics.dart) — `Completer<T>`, `Completer<void>`, `completeError`, and double completion `StateError`.
- **Example 02:** [`examples/03_completer/ex02_callback_to_future.dart`](../../examples/03_completer/ex02_callback_to_future.dart) — converting `onSuccess` / `onError` callbacks to a `Future`.
- **Example 03:** [`examples/03_completer/ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart) — proving timeout does not cancel/complete the original `Completer` and retrying with a fresh `Completer`.

## 11. Complete Practical Example
From [`examples/03_completer/ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart):

```dart
import 'dart:async';

Future<String> attemptOperation({
  required Duration operationDelay,
  required Duration timeout,
  required String resultLabel,
  required List<String> sideEffectLog,
  void Function(Completer<String>)? onCreated,
}) {
  final completer = Completer<String>();
  onCreated?.call(completer);

  Timer(operationDelay, () {
    sideEffectLog.add('Underlying callback for $resultLabel still ran!');
    if (!completer.isCompleted) {
      completer.complete(resultLabel);
    }
  });

  return completer.future.timeout(timeout);
}
```

## 12. Expected Output
Running [`ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart) produces:

```text
Attempt 1 timed out!
Original completer.isCompleted right after timeout: false
Late observation: Underlying callback for Attempt-1 still ran!
Attempt 1 completer.isCompleted after late callback: true
Retry succeeded with fresh Completer -> Attempt-2
```

**Why this happens:**
- At 15 ms, `.timeout()` rejects the derived future with `TimeoutException`, while `attempt1Completer.isCompleted` is still `false`.
- At 40 ms, the original timer still fires—proving `.timeout()` did not cancel the underlying operation.
- Attempt 2 runs cleanly on its own brand-new `Completer`.

## 13. Real-World Flutter Use Cases
- **Map / WebView Initialization:** Waiting for `GoogleMap`'s `onMapCreated(GoogleMapController controller)` callback using `Completer<GoogleMapController>()` before animating the camera.
- **Native / Bluetooth SDK Wrappers:** Bridging `onConnected` / `onFailed` listeners into `Future` methods used by BLoC/Cubit/Riverpod repositories.
- **Deterministic Widget/Unit Testing:** Returning `completer.future` from a mocked repository so a test can assert `LoadingState` before manually calling `completer.complete(data)`.

## 14. When to Use & When Not to Use
- **Use `Completer`:** When bridging callbacks, listeners, one-shot events, isolate handshakes, or deterministic test mocks into a `Future`.
- **Do NOT use `Completer`:** When the operation already returns a `Future`! Wrapping an `async` call in `Completer` is a classic anti-pattern that adds boilerplate and often forgets to forward errors.

## 15. Common Mistakes & Misconceptions
1. **Calling `complete()` twice without checking `isCompleted`:** Throws `StateError`.
2. **Forgetting to call `completeError()` in failure paths:** Leaves callers hanging at `await` forever.
3. **Reusing a timed-out `Completer` on retry:** Stale attempt 1 callbacks collide with attempt 2.
4. **Assuming `.timeout()` cancels the underlying SDK call or timer:** It does not; cancel explicitly if supported.

## 16. Performance Considerations
- `Completer` allocates one extra small wrapper around the underlying `_Future`, which is negligible for event/SDK bridging.
- Avoid leaving uncompleted `Completer`s referenced indefinitely with attached closures, as listeners stay retained until completed or garbage-collected.

## 17. Platform-Specific Limitations
- `Completer<T>` is part of core `dart:async` and works identically on Native VM (Android, iOS, Desktop) and Web.

## 18. Best Practices
- Keep the `Completer` private and expose only `completer.future`.
- Guard callbacks with `if (!completer.isCompleted)`.
- Always forward errors with `completeError(error, stackTrace)`.
- Create a fresh `Completer` on every retry attempt.

## 19. Interview Questions with Model Answers

### Q1: Why does `Completer` exist if we already have `async`/`await`, and when is using `Completer` wrong?
- **Model Answer:** `async`/`await` finishes automatically when the function returns or throws. `Completer` separates creating a `Future` (`completer.future`) from resolving it (`complete`/`completeError`), which is essential for converting callback/event APIs or isolate handshakes into `Future`s. Using `Completer` when you can simply `await` an existing `Future` is an anti-pattern that adds complexity and risks dropped errors.
- **Common Incorrect Answer:** *"Use `Completer` inside every repository method to control `Future` returns."* -> **Why wrong:** Wrapping existing `Future`s in `Completer` is redundant and error-prone.

### Q2: If `await completer.future.timeout(Duration(seconds: 2))` throws `TimeoutException`, what is `completer.isCompleted`, and does the underlying callback stop?
- **Model Answer:** `completer.isCompleted` is still `false`, and the underlying operation/timer does **not** automatically cancel. `.timeout()` only rejects the derived wrapper `Future`. To retry safely, create a brand-new `Completer` per attempt and guard stale callbacks with `if (!completer.isCompleted)`.
- **Common Incorrect Answer:** *"After timeout, the `Completer` is marked completed and any underlying operation stops."* -> **Why wrong:** Neither `isCompleted` changes nor does Dart cancel the producer's work automatically.

## 20. Practical Exercises & Solutions
- **Exercise:** [`exercises/03_completer/callback_adapter_exercise.dart`](../../exercises/03_completer/callback_adapter_exercise.dart)
- **Solution:** [`solutions/03_completer/callback_adapter_solution.dart`](../../solutions/03_completer/callback_adapter_solution.dart)
- **Automated Tests:** [`test/module_03_completer_test.dart`](../../test/module_03_completer_test.dart)

## 21. Key Takeaways
- `Future` is the read-only consumer view; `Completer` is the write-side controller.
- Double completion throws `StateError`—always check `isCompleted`.
- `.timeout()` neither cancels underlying work nor completes the original `Completer`.
- Always use a fresh `Completer` for retries.

## 22. Official References
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)

