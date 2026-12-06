**Language:** **English** | [المصرية (Egyptian Arabic)](README.ar.md) | [← Previous: Module 04](../04-isolates/README.md) | [Root README](../../README.md) | [Roadmap](../../ROADMAP.md)

# Module 05 — Persistent Worker Isolate

## 1. Learning Objectives
By the end of this chapter, you will be able to:
- Contrast **short-lived** isolates (`Isolate.run`) with **long-lived (persistent)** isolates (`Isolate.spawn`).
- Distinguish **isolate creation** (`Isolate.spawn` completing) from **application-level worker readiness** (receiving the worker's `SendPort`).
- Implement a two-way `SendPort` handshake coordinated by `Completer<SendPort>`.
- Reuse a single persistent worker isolate across multiple integer-squaring tasks.
- Perform graceful shutdown by signaling the worker and closing all `ReceivePort`s cleanly.
- Explain the educational boundaries of this simple worker and identify **request correlation** and **worker pools** as future learning topics.

## 2. Prerequisites
- [Module 03 — Completer](../03-completer/README.md)
- [Module 04 — Isolates](../04-isolates/README.md)

## 3. Technical Terminology
| Term | Definition |
| :--- | :--- |
| **Short-Lived Isolate** | Isolate created for a single job and destroyed immediately after returning one result (e.g., `Isolate.run`). |
| **Long-Lived / Persistent Isolate** | Isolate spawned once that keeps a `ReceivePort` open to handle multiple tasks over time until explicitly shut down. |
| **Worker Initialization** | Setup inside the worker isolate (allocating state, opening its `ReceivePort`) before handling tasks. |
| **Handshake** | Protocol where Main and Worker exchange `SendPort` handles before exchanging task messages. |
| **Application-Level Readiness** | The moment Main receives the worker's `SendPort` (meaning initialization finished and the worker can accept tasks). |
| **Graceful Shutdown** | Asking the worker to close its `ReceivePort`, cancelling subscriptions, and closing Main's `ReceivePort` so both isolates exit cleanly. |
| **Request Correlation (Future Topic)** | Matching concurrent out-of-order responses using unique request IDs (`Map<int, Completer>`)—intentionally *not* implemented in this beginner worker. |

## 4. Real-Life Analogy
Think of **hiring a daily freelancer vs. hiring a dedicated full-time specialist**:
- **Short-Lived (`Isolate.run`):** Every time you have one calculation, you interview, onboard, pay, and dismiss a freelancer. Fine once in a while; wasteful if you need 200 calculations in a row.
- **Persistent Worker (`SquareWorker`):** You onboard **one** dedicated specialist once (**`Isolate.spawn`**), wait for them to sit at their desk and give you their internal phone extension (**`Completer<SendPort>` handshake**), send them multiple tasks (`4`, `9`, `15`) over the same line, and say "shift is over, close your desk" (**graceful `shutdown()`**) when done.

**Predict before you read on.** `await Isolate.spawn(...)` has returned, and you want to send the first number. Which message tells you the worker is ready to receive it?

<details>
<summary>Check your prediction</summary>

The worker sends its `SendPort` to main. Once main receives that port, it has the address for the first task.

</details>

## 5. Beginner Explanation
In Module 04, `Isolate.run` spun up a new isolate every single time we called it. If an app performs repeated background work (like encrypting chat messages or processing rapid search inputs), spawning a fresh isolate repeatedly wastes time and cannot keep state warm between calls.

A **Persistent Worker Isolate** solves this by:
1. Spawning **one** isolate once.
2. Keeping its `workerPort` open inside `.listen(...)` so the isolate stays alive.
3. Coordinating readiness with `Completer<SendPort>`.
4. Reusing that same isolate for task after task until `shutdown()` closes the ports.

To keep our educational scope focused and clear, our worker receives **integers**, computes their **squares** (`n * n`), and returns the results sequentially one task at a time.

## 6. Step-by-Step Execution
Trace [`ex01_raw_handshake_and_squares.dart`](../../examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart):
1. Main creates `mainPort = ReceivePort()`, `readyCompleter = Completer<SendPort>()`, and attaches `mainPort.listen(...)`.
2. Main calls `await Isolate.spawn(_squareWorkerEntry, mainPort.sendPort)`.
   - **Important distinction:** When `await Isolate.spawn(...)` returns, the isolate exists, **but Main still does NOT have `workerSendPort` yet!**
3. Inside `_squareWorkerEntry`, the worker creates `workerPort = ReceivePort()` and calls `mainSendPort.send(workerPort.sendPort)`.
4. Main's listener receives that `SendPort` and completes `readyCompleter.complete(message)`.
5. Now `await readyCompleter.future` resolves—**application-level readiness is achieved!**
6. Main sends `2`, `5`, and `9` to `workerSendPort`.
7. The same worker computes `4`, `25`, and `81`, returning them via `mainSendPort`.
8. Main sends `'shutdown'`, cancels `sub`, and calls `mainPort.close()`. The worker closes `workerPort` and terminates cleanly.

## 7. Internal Technical Behavior
- **Isolate Creation vs. Application-Level Readiness:**
  - `Isolate.spawn` resolves as soon as the VM starts the isolate and schedules its entry function. Any initialization work inside the entry function (loading tables, opening `workerPort`) happens *after* `spawn` starts.
  - Because `ReceivePort` delivers messages asynchronously on Main's Event Loop, `Completer<SendPort>` cleanly turns the arrival of the worker's `SendPort` message into an awaitable readiness gate (`await readyCompleter.future`).
- **Single-Subscription Stream Rule on `ReceivePort`:**
  - Notice that in [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart), `SquareWorker` keeps **one** persistent `.listen(...)` subscription on `_mainPort` rather than calling `.first` and then `.listen()`. Calling `.first` cancels the subscription and closes the `ReceivePort`.
- **Clean Shutdown Sequence:**
  - Sending `'__shutdown__'` asks the worker to call `workerPort.close()`, letting its Event Loop exit naturally.
  - `Isolate.addOnExitListener` lets `shutdown()` wait briefly for clean exit (with a kill fallback only on timeout) before cancelling `_subscription` and closing `_mainPort`.

## 8. Intermediate & Advanced Explanations
### Educational Boundaries vs. Future Topics
Our `SquareWorker` in [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart) intentionally handles **one active task at a time** (`if (_activeTask != null) throw StateError(...)`):
- Why? Because if you allow multiple concurrent calls over one `SendPort`/`ReceivePort` channel without tagging each message with a unique ID, you cannot guarantee which reply belongs to which `Completer` if tasks finish at different speeds.
- **Marked explicitly as Future Learning Topics (not implemented here):**
  1. **Request Correlation:** Attaching `taskId` and keeping `Map<int, Completer>` so concurrent out-of-order tasks resolve accurately.
  2. **Advanced Worker Pools:** Scaling multiple worker isolates with round-robin or least-busy scheduling.
  3. **Backpressure, Timeouts & Crash Recovery:** Bounded task queues, task cancellation tokens, and automatic worker restart via `addErrorListener` / `addOnExitListener`.

## 9. Mermaid Diagrams & Execution Timelines

```mermaid
sequenceDiagram
    participant Caller
    participant Main as Main Isolate (SquareWorker)
    participant Worker as Persistent Worker Isolate

    Caller->>Main: SquareWorker.spawn()
    Main->>Main: Open _mainPort + Completer<SendPort>
    Main->>Worker: Isolate.spawn(_workerEntryPoint, _mainPort.sendPort)
    Note over Main,Worker: Isolate created (NOT ready for tasks yet!)
    Worker->>Worker: Open workerPort
    Worker-->>Main: _mainPort.sendPort.send(workerPort.sendPort)
    Main->>Main: readyCompleter.complete(workerSendPort)
    Main-->>Caller: Worker ready!

    Caller->>Main: square(4)
    Main->>Worker: send 4
    Worker-->>Main: send 16
    Main-->>Caller: 16

    Caller->>Main: square(9)
    Main->>Worker: send 9
    Worker-->>Main: send 81
    Main-->>Caller: 81

    Caller->>Main: shutdown()
    Main->>Worker: send __shutdown__
    Worker->>Worker: workerPort.close() & isolate exits
    Main->>Main: cancel subscription & _mainPort.close()
```

```mermaid
flowchart TD
    Spawn["Isolate.spawn returns - VM started isolate"] --> Wait["Await Completer of SendPort"]
    Wait --> Ready["Worker Ready - SendPorts exchanged"]
    Ready --> Task["Send integer task"]
    Task --> Result["Receive squared integer"]
    Result --> More{"More tasks?"}
    More -- Yes --> Task
    More -- No --> Shutdown["Send shutdown signal"]
    Shutdown --> Close["Close workerPort & mainPort"]
```

## 10. Small Runnable Examples
- **Example 01:** [`examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart`](../../examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart) — minimal raw handshake with `Completer<SendPort>` and squaring `[2, 5, 9]`.
- **Example 02:** [`examples/05_persistent_worker/ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart) — clean `SquareWorker` lifecycle (`spawn` -> `square(4)`, `square(9)`, `square(15)` -> `shutdown`).

## 11. Complete Practical Example
From [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart) (usage in [`ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart)):

```dart
import 'package:dart_engineering_lab/persistent_worker.dart';

Future<void> main() async {
  print('Spawning SquareWorker once...');
  final worker = await SquareWorker.spawn();

  try {
    for (final input in [4, 9, 15]) {
      final squared = await worker.square(input);
      print('square($input) = $squared');
    }
  } finally {
    await worker.shutdown();
  }

  print('Worker closed cleanly: ${worker.isClosed}');
}
```

## 12. Expected Output
Running [`ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart) produces:

```text
Spawning SquareWorker once...
square(4) = 16
square(9) = 81
square(15) = 225
Worker closed cleanly: true
Post-shutdown guard triggered: Bad state: Cannot submit task: SquareWorker is already shut down.
```

**Execution breakdown:**
- `SquareWorker.spawn()` creates the isolate once and awaits `Completer<SendPort>`.
- Three sequential tasks run on that **same** isolate without respawning.
- `worker.shutdown()` closes both ports cleanly; any subsequent `square()` call fails fast with `StateError`.

## 13. Real-World Flutter Use Cases
- **Real-Time Search Filtering / Indexing:** Keeping a pre-parsed in-memory search index warm inside one persistent worker isolate while filtering on keystrokes.
- **Session Encryption Worker:** Encrypting/decrypting chat messages continuously during an active user session without paying isolate startup cost on every message.
- **Local Database / Background Sync Engine:** Holding database connection state inside one dedicated worker isolate until logout (`dispose()`).

## 14. When to Use & When Not to Use
- **Use a Persistent Worker when:** You send repeated CPU-bound tasks over time or need the worker to hold initialized state/caches across calls.
- **Do NOT use a Persistent Worker when:** You only run one occasional heavy task (use `Isolate.run` instead—simpler and leaves zero background resources open).

## 15. Common Mistakes & Misconceptions
1. **Thinking `await Isolate.spawn(...)` means the worker is ready to receive messages:** `spawn()` only starts the isolate; you still need the `SendPort` handshake!
2. **Calling `shutdown()` without `try / finally`:** An exception mid-flow leaks the worker isolate and open `ReceivePort`.
3. **Submitting concurrent overlapping tasks without request correlation:** Without task IDs, replies cannot be matched safely to callers.
4. **Forgetting to close `workerPort` inside the worker on shutdown:** Even if Main drops references, an open `workerPort` keeps the worker isolate alive.

## 16. Performance Considerations
- Amortizes isolate startup cost across many tasks and eliminates repeated initialization (like loading lookup tables).
- Still remember cross-isolate message passing cost—batch very tiny calls if needed rather than sending thousands of micro-messages per frame.

## 17. Platform-Specific Limitations
- Like Module 04, persistent `Isolate.spawn` workers rely on `dart:isolate` and therefore work on **Native VM platforms (Android, iOS, Desktop)** only. On **Web**, persistent background workers require browser **Web Workers** rather than `dart:isolate`.

## 18. Best Practices
- Always await a readiness `Completer<SendPort>` before exposing the worker handle to callers.
- Clean up resources on errors inside `spawn()` so failed startups do not leak open ports or isolates.
- Always pair `spawn()` with `shutdown()` in `try / finally` or controller `dispose()`.
- Explicitly guard unsupported features (like overlapping calls before implementing request correlation).

## 19. Interview Questions with Model Answers

### Q1: Why is `await Isolate.spawn(...)` completing NOT enough to know a worker is ready?
- **Model Answer:** `Isolate.spawn` only starts the isolate and schedules its entry point. The worker's initialization code and `workerPort = ReceivePort()` run asynchronously inside the new isolate afterward. Main needs an application-level handshake (waiting via `Completer<SendPort>` for the worker to send its `SendPort`) before submitting tasks.
- **Common Incorrect Answer:** *"Once `await Isolate.spawn(...)` finishes, the worker's `ReceivePort` is already open and ready."* -> **Why wrong:** `spawn` returns before you even possess the worker's `SendPort` or know its initialization finished.

### Q2: How do you ensure a persistent worker isolate shuts down cleanly without hanging tests or leaking memory?
- **Model Answer:** Send an explicit shutdown message so the worker calls `workerPort.close()` and exits its Event Loop, cancel Main's stream subscription, and call `mainPort.close()` (ideally inside `try / finally` or `addTearDown`).
- **Common Incorrect Answer:** *"Just set the worker variable to `null` and let garbage collection clean it up."* -> **Why wrong:** Open `ReceivePort`s keep isolates alive and prevent automatic GC termination.

### Q3: What limitation does a simple single-channel worker have without request correlation?
- **Model Answer:** Without tagging each task with a unique correlation ID (`Map<int, Completer>`), the worker should only process one in-flight task at a time; otherwise, concurrent or variable-duration replies cannot be safely matched to the right caller. (Request correlation and worker pools are advanced topics beyond this basic educational worker.)
- **Common Incorrect Answer:** *"One `Completer` variable works fine for 10 simultaneous tasks on the same port."* -> **Why wrong:** A `Completer` can only be completed once, and simultaneous tasks would overwrite or collide.

## 20. Practical Exercises & Solutions
- **Exercise:** [`exercises/05_persistent_worker/square_worker_exercise.dart`](../../exercises/05_persistent_worker/square_worker_exercise.dart)
- **Solution:** [`solutions/05_persistent_worker/square_worker_solution.dart`](../../solutions/05_persistent_worker/square_worker_solution.dart)
- **Automated Tests:** [`test/module_05_persistent_worker_test.dart`](../../test/module_05_persistent_worker_test.dart)

## 21. Key Takeaways
- Persistent workers spawn once and reuse one isolate across many tasks.
- `Isolate.spawn` = isolate exists; `Completer<SendPort>` = application readiness.
- Always exchange `SendPort`s cleanly and close both `ReceivePort`s during `shutdown()`.
- Request correlation and worker pools belong to the next learning phase—keep basic implementations honest and well-bounded.

## 22. Official References
- [Dart Isolates](https://dart.dev/language/isolates)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
