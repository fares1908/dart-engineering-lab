**Language:** **English** | [المصرية (Egyptian Arabic)](README.ar.md) | [← Previous: Module 03](../03-completer/README.md) | [Root README](../../README.md) | [Next: Module 05 →](../05-persistent-worker/README.md)

# Module 04 — Isolates

## 1. Learning Objectives
By the end of this chapter, you will be able to:
- Explain what a Dart **Isolate** is and why every isolate owns a private memory heap and Event Loop.
- Contrast **concurrency** (single-isolate `async`/`await`) with **parallelism** (multiple isolates on separate CPU cores).
- Offload CPU-intensive tasks using `Isolate.run` and explain Flutter's `compute` wrapper.
- Prove that mutating a captured object inside a worker isolate does not mutate the Main Isolate's copy.
- Implement one-way and two-way isolate communication using `Isolate.spawn`, `ReceivePort`, and `SendPort`.
- Describe Native vs. Web platform differences and decide when isolates help versus when overhead hurts.

## 2. Prerequisites
- [Module 01 — The Dart Event Loop](../01-event-loop/README.md)
- [Module 02 — Futures and Async/Await](../02-async-await/README.md)
- [Module 03 — Completer](../03-completer/README.md)

## 3. Technical Terminology
| Term | Definition |
| :--- | :--- |
| **Isolate** | Independent Dart execution unit with its own private memory heap and single-threaded Event Loop. |
| **Main Isolate** | The default isolate where `main()` starts and where Flutter builds, lays out, and paints the UI. |
| **Isolated Memory** | Memory model where isolates never share mutable objects directly; globals/statics are separate per isolate. |
| **Concurrency vs. Parallelism** | Concurrency switches between tasks on one core (`async`/`await`); parallelism runs tasks literally simultaneously on multiple cores (isolates). |
| **`Isolate.run`** | High-level API that spawns a short-lived isolate, executes one closure, returns a `Future`, and shuts down automatically. |
| **`compute` (Flutter)** | Flutter helper that delegates work to a background isolate on native platforms and falls back to the main event loop on Web. |
| **`Isolate.spawn`** | Low-level API that starts an isolate at a top-level or static entry function with an initial message. |
| **`ReceivePort` / `SendPort`** | Mailbox (`ReceivePort`, a `Stream`) and write handle (`SendPort`) used for cross-isolate message passing. |

## 4. Real-Life Analogy
Imagine **two separate restaurant kitchens across the street**:
- Each kitchen (**Isolate**) has its **own fridge and prep table (Private Memory Heap)** and **its own head chef (Event Loop)**.
- Chefs never reach across into the other kitchen's fridge, so two chefs never accidentally grab or corrupt the same bowl at the same time (no shared-memory data races or locks!).
- How do they coordinate? By **sending sealed delivery boxes (`SendPort` -> `ReceivePort`)**. If Kitchen 2 modifies the sandwich inside its box, Kitchen 1's original bread stays untouched.

**Predict before you read on.** The main isolate holds `[1, 2, 3]`. An `Isolate.run` callback appends `99` to the captured list and returns it. What will you see if you print both lists?

<details>
<summary>Check your prediction</summary>

The original still contains `[1, 2, 3]`. The returned list contains `[1, 2, 3, 99]`. The worker changed its own copy.

</details>

## 5. Beginner Explanation
In languages like Java or Kotlin, threads share the same memory—which requires mutexes/locks and causes tricky race conditions. Dart takes a safer approach: **Isolates**.

- Every Dart app begins with the **Main Isolate**.
- Each isolate has **its own memory** and **its own Event Loop**.
- If your Main Isolate needs to count primes up to 300,000 or parse a huge JSON payload, running it with `async`/`await` still keeps it on the Main Isolate (no parallelism!).
- Moving that heavy CPU loop into **`Isolate.run(...)`** runs it on a separate isolate (potentially another CPU core), keeping the Main Isolate free to draw smooth 60/120 Hz frames.

## 6. Step-by-Step Execution
Trace [`ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart):
1. Main creates `mainList = [1, 2, 3]`.
2. Main calls `await Isolate.run(() { mainList.add(99); return mainList; })`.
3. Dart sends a message copy of `mainList` to the spawned worker isolate.
4. The worker mutates *its own* `[1, 2, 3]` into `[1, 2, 3, 99]` and sends it back.
5. Main receives `[1, 2, 3, 99]`, while `mainList` on Main is **still `[1, 2, 3]`**.
6. Meanwhile, Main's periodic 8 ms timer keeps firing smoothly while the second `Isolate.run` counts primes up to 300,000!

## 7. Internal Technical Behavior
- **Language Guarantee vs. Runtime Implementation:**
  - **Language / Model Guarantee:** Isolates never share mutable Dart objects; communication happens strictly via message passing (`SendPort` / `ReceivePort`), and every isolate owns independent static/global variables.
  - **Runtime Detail:** On the Dart VM, isolates are backed by VM-managed threads/thread pools, and simple messages are copied unless the runtime optimizes immutable or exit-transferred data (`Isolate.exit()` / `TransferableTypedData`). Exact OS thread scheduling and zero-copy optimizations are runtime details—not shared mutable references.
- **Why Open `ReceivePort`s Prevent Exit:**
  - Any isolate with an unclosed `ReceivePort` stays alive because Dart assumes external messages might still arrive. Always call `port.close()` (and `cancel()` active subscriptions) when finished.

## 8. Intermediate & Advanced Explanations
### One-Way vs. Two-Way Communication (`Isolate.spawn`)
While `Isolate.run` handles one-shot tasks cleanly, manual `Isolate.spawn` teaches the underlying port mechanism:
- **One-Way (Worker -> Main):** Main creates `ReceivePort()`, passes `port.sendPort` to `Isolate.spawn(_worker, port.sendPort)`, awaits `port.first`, and calls `port.close()`.
- **Two-Way (Main <-> Worker):** Main passes `mainPort.sendPort` during `Isolate.spawn`. Inside `_worker`, the worker creates its own `workerPort = ReceivePort()` and sends `workerPort.sendPort` back to Main! Now Main can send tasks to `workerSendPort`, and Worker replies via `mainSendPort`.
- **Entry-Point Requirement:** `Isolate.spawn` requires a top-level or `static` entry function (plus sendable arguments—avoid capturing unsendable handles like `ReceivePort`, `Socket`, or UI widgets).

### Creation & Communication Overhead
Spawning an isolate takes startup time and memory, and sending huge objects across ports incurs copying/serialization overhead. Sending a trivial `1 + 1` calculation to `Isolate.run` will actually be **slower** than running it directly on Main!

## 9. Mermaid Diagrams & Execution Timelines

```mermaid
flowchart LR
    subgraph MainIsolate["Main Isolate (Private Heap)"]
        MR["mainReceivePort"]
        WSP["workerSendPort (handle)"]
    end
    subgraph WorkerIsolate["Worker Isolate (Private Heap)"]
        WR["workerReceivePort"]
        MSP["mainSendPort (handle)"]
    end

    WSP -- "Requests sent" --> WR
    MSP -- "Replies sent" --> MR
```

```mermaid
sequenceDiagram
    participant Main as Main Isolate
    participant Worker as Worker Isolate

    Main->>Main: Open mainPort (ReceivePort)
    Main->>Worker: Isolate.spawn(_twoWayWorker, mainPort.sendPort)
    Worker->>Worker: Open workerPort (ReceivePort)
    Worker-->>Main: mainSendPort.send(workerPort.sendPort)
    Main->>Worker: workerSendPort.send(7)
    Worker-->>Main: mainSendPort.send(70)
    Main->>Worker: workerSendPort.send('stop')
    Worker->>Worker: workerPort.close() & isolate exits
    Main->>Main: mainPort.close()
```

## 10. Small Runnable Examples
- **Example 01:** [`examples/04_isolates/ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) — isolated memory proof and parallel prime counting without blocking Main.
- **Example 02:** [`examples/04_isolates/ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart) — manual `Isolate.spawn`, `ReceivePort`, `SendPort`, and port cleanup.

## 11. Complete Practical Example
From [`examples/04_isolates/ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart):

```dart
void _twoWayWorker(SendPort mainSendPort) {
  final workerPort = ReceivePort();
  mainSendPort.send(workerPort.sendPort);

  workerPort.listen((Object? message) {
    if (message == 'stop') {
      workerPort.close();
      return;
    }
    if (message is int) {
      mainSendPort.send(message * 10);
    }
  });
}
```

## 12. Expected Output
Running [`ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart) produces:

```text
Part 1 (one-way): One-way ping from worker!
Part 2 (two-way): worker returned 70
Ports closed cleanly.
```

Running [`ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) produces (tick count varies slightly by CPU):

```text
Main before Isolate.run: mainList = [1, 2, 3]
Worker returned modified copy: [1, 2, 3, 99]
Main after Isolate.run:  mainList = [1, 2, 3] (unchanged!)
Isolate.run counted 25997 primes while Main delivered 3 ~8ms ticks.
```

## 13. Real-World Flutter Use Cases
- **Large JSON / CSV Parsing:** Offloading `jsonDecode` + model mapping of a multi-megabyte API payload with `Isolate.run` (or Flutter's `compute`).
- **Image Processing / Hashing:** Compressing, resizing, or hashing user photos before upload without stuttering scroll animations.
- **Encryption / Decryption:** Running CPU-intensive cryptographic operations off the UI isolate.

## 14. When to Use & When Not to Use
- **Use Isolates when:** CPU-bound work threatens the `16.67 ms` (60 Hz) / `8.33 ms` (120 Hz) frame budget (e.g., heavy parsing, image manipulation, sorting tens of thousands of items, crypto).
- **Do NOT use Isolates when:** Work is **I/O-bound** (normal HTTP calls, small SharedPreferences reads—use `async`/`await`), or the task takes <1 ms (isolate startup and message copying cost more than the work itself!).

## 15. Common Mistakes & Misconceptions
1. **Expecting a singleton (`AuthCache.token`) updated inside `Isolate.run` to update Main:** Each isolate has separate static/global memory.
2. **Forgetting to close `ReceivePort`:** Causes processes and unit tests to hang indefinitely.
3. **Reading `receivePort.first` and then trying `receivePort.listen(...)`:** `ReceivePort` is a single-subscription stream—use `StreamIterator` or `.listen(...)` for multiple messages.
4. **Assuming `Isolate.run` works identically on Flutter Web:** It throws unsupported errors on Web because `dart:isolate` is unavailable in browsers.

## 16. Performance Considerations
- **Spawn Cost:** Short-lived `Isolate.run` pays isolate startup/teardown cost every call—great for occasional heavy jobs, poor for tiny tasks invoked 50 times per second (which motivates Module 05: Persistent Worker Isolate).
- **Serialization / Copy Cost:** Passing huge nested object graphs across ports takes time; keep cross-isolate payloads compact.

## 17. Platform-Specific Limitations
- **Native Platforms (Android, iOS, macOS, Windows, Linux):** Full `dart:isolate` support (`Isolate.run`, `Isolate.spawn`, `ReceivePort`, `SendPort`). Note in Flutter apps that spawned isolates cannot directly call `dart:ui` painting APIs or access `rootBundle` / plugins without passing data or initializing background platform messengers (`BackgroundIsolateBinaryMessenger`).
- **Web Platform (JS / Wasm):** `dart:isolate` (`Isolate.run` and `Isolate.spawn`) is **not supported** on Dart Web (`UnsupportedError`). Flutter's **`compute()`** helper hides this difference by running on a background isolate on Native platforms while gracefully falling back to executing on the main event loop on Web (meaning Web does **not** gain parallel isolate speed from `compute()`, and truly parallel browser background work requires Web Workers).

## 18. Best Practices
- Prefer `Isolate.run` for one-off CPU-heavy tasks—it handles spawning, error forwarding, and teardown automatically.
- Always pair `ReceivePort` creation with `close()` (or `addTearDown(port.close)` in tests).
- Keep messages small and sendable (primitives, `List`, `Map`, simple immutable DTOs, `SendPort`).

## 19. Interview Questions with Model Answers

### Q1: What happens if you modify a `List` or a static singleton inside `Isolate.run`?
- **Model Answer:** Only the worker isolate's private copy (or its separate static memory) changes. Because isolates have isolated heaps and never share mutable memory, the Main Isolate's `List` and singletons remain untouched unless the worker returns the new data and Main applies it.
- **Common Incorrect Answer:** *"Static singletons are shared across the app, so updating one in `Isolate.run` updates Main too."* -> **Why wrong:** Every isolate initializes its own independent static/global state.

### Q2: Why does a program using `Isolate.spawn` sometimes hang forever after completing its calculation?
- **Model Answer:** An open `ReceivePort` keeps an isolate's Event Loop alive indefinitely waiting for future messages. If either Main or a persistent Worker leaves its `ReceivePort` open without calling `.close()` (or cancelling its subscription), the process or test runner will not exit.
- **Common Incorrect Answer:** *"Once the worker finishes sending its message, Dart automatically destroys all `ReceivePort`s."* -> **Why wrong:** Ports stay open until explicitly closed or their isolate is killed.

### Q3: How does Flutter's `compute()` behave differently on Mobile vs. Web?
- **Model Answer:** On Mobile/Desktop (Native VM), `compute()` runs the callback in a separate background isolate (like `Isolate.run`). On Web, `dart:isolate` is unsupported, so `compute()` runs the callback on the main event loop without parallel isolation.
- **Common Incorrect Answer:** *"`compute()` automatically uses browser Web Workers to give true parallelism on Flutter Web."* -> **Why wrong:** Out of the box, Flutter Web falls back to the main loop unless Web Workers are explicitly used.

## 20. Practical Exercises & Solutions
- **Exercise:** [`exercises/04_isolates/offload_primes_exercise.dart`](../../exercises/04_isolates/offload_primes_exercise.dart)
- **Solution:** [`solutions/04_isolates/offload_primes_solution.dart`](../../solutions/04_isolates/offload_primes_solution.dart)
- **Automated Tests:** [`test/module_04_isolates_test.dart`](../../test/module_04_isolates_test.dart)

## 21. Key Takeaways
- Concurrency (`async`/`await`) interleaves work on one isolate; parallelism (Isolates) runs across cores.
- Isolates have isolated heaps—zero shared mutable state, communication strictly via message passing.
- Use `Isolate.run` (or Flutter `compute`) for one-off CPU-heavy work; avoid isolates for normal I/O or tiny tasks.
- Always close `ReceivePort`s when communication ends.

## 22. Official References
- [Dart Isolates](https://dart.dev/language/isolates)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)

