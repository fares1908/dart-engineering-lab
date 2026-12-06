**Language:** **English** | [المصرية (Egyptian Arabic)](README.ar.md) | [Root README](../../README.md) | [Roadmap](../../ROADMAP.md) | [Next: Module 02 →](../02-async-await/README.md)

# Module 01 — The Dart Event Loop

## 1. Learning Objectives
By the end of this chapter, you will be able to:
- Explain how the **Call Stack**, **Microtask Queue**, and **Event Queue** coordinate inside a single Dart isolate.
- Predict exact execution order when synchronous statements, `scheduleMicrotask`, `Future.microtask`, and `Future(...)` are mixed.
- Explain why microtasks queued *inside* an Event Queue callback preempt subsequent events.
- Identify microtask starvation bugs that freeze Flutter frame rendering.

## 2. Prerequisites
- Basic Dart syntax (functions, closures, `main()`, `print()`).
- No prior asynchronous programming knowledge is required—this is the starting foundation.

## 3. Technical Terminology
| Term | Definition |
| :--- | :--- |
| **Call Stack** | Last-In-First-Out (LIFO) stack tracking currently executing synchronous function calls. |
| **Synchronous Execution** | Code that runs immediately to completion on the Call Stack before the Event Loop regains control. |
| **Event Loop** | Single-threaded scheduling loop inside every Dart isolate that drains microtasks and processes queued events one by one. |
| **Microtask Queue** | High-priority FIFO queue for short, urgent tasks (`scheduleMicrotask`, `Future.microtask`, completed `Future` continuations). |
| **Event Queue** | Standard FIFO queue for external and deferred work (`Future(...)`, `Timer`, I/O callbacks, UI tap/frame events). |
| **FIFO (First-In, First-Out)** | Queue ordering where the first item inserted is the first item processed. |
| **Starvation** | Condition where lower-priority work (such as UI rendering on the Event Queue) cannot run because higher-priority work keeps refilling the Microtask Queue. |

## 4. Real-Life Analogy
Imagine a **cashier at a busy coffee shop**:
1. While taking the current customer's order (**Synchronous Code / Call Stack**), the cashier finishes ringing up every item before looking at any ticket on the counter.
2. Next to the register is an **"Urgent VIP Receipts" tray (Microtask Queue)**, and next to it is the **"Regular Line" (Event Queue)**.
3. Before serving the next person from the Regular Line, the cashier **must clear every single slip in the Urgent tray**.
4. Then the cashier serves **just one customer** from the Regular Line. If serving that customer drops two new urgent slips into the Urgent tray, the cashier clears those urgent slips *again* before calling the next regular customer!

**Predict before you read on.** In what order will the three letters appear? Write down your prediction before opening the answer.

```dart
import 'dart:async';

void main() {
  Future<void>(() {
    scheduleMicrotask(() => print('M'));
    print('A');
  });
  Future<void>(() => print('B'));
}
```

<details>
<summary>Check your prediction</summary>

A, M, B. The print inside A runs first. Once A returns, the microtask runs before the next event.

</details>

## 5. Beginner Explanation
Every Dart program starts running inside a single isolate (covered in detail in Module 04). Inside that isolate, only **one piece of Dart code executes at any instant**.

How does Dart manage timers, network callbacks, UI taps, and `.then()` callbacks without overlapping them randomly? Through **three stages**:
1. **Call Stack (Synchronous Code):** Runs immediately from top to bottom until `main()` (or the active callback) returns. Nothing from any queue can interrupt a synchronous function halfway through.
2. **Microtask Queue:** As soon as the Call Stack becomes empty, the Event Loop checks the Microtask Queue and runs *every* queued microtask until the Microtask Queue is empty.
3. **Event Queue:** Only when the Microtask Queue is completely empty does the Event Loop pop **one** item from the Event Queue, run it on the Call Stack, and then loop back to drain the Microtask Queue again!

## 6. Step-by-Step Execution
Trace what happens when you call `scheduleMicrotask` and `Future(...)`:
1. `print('1. sync: start')` runs immediately on the Call Stack.
2. `Future(() => ...)` does **not** run the callback now; it schedules the callback at the back of the **Event Queue**.
3. `scheduleMicrotask(() => ...)` schedules its callback at the back of the **Microtask Queue**.
4. `print('2. sync: end')` runs synchronously, emptying the Call Stack.
5. The Event Loop wakes up, sees an item in the Microtask Queue, and executes the microtask (`3. microtask`).
6. The Microtask Queue is now empty, so the Event Loop pops the first item from the Event Queue (`4. event: Future A`), then the second (`5. event: Future B`).

## 7. Internal Technical Behavior
- **Language Guarantee vs. Runtime Implementation:**
  - **Language / Standard Library Guarantee:** `dart:async` guarantees that a single isolate executes one Dart turn at a time without preemptive multi-threading over shared mutable state, that `scheduleMicrotask` and `Future.microtask` schedule work on the microtask queue, and that queued microtasks run before the next Event Queue turn.
  - **Runtime / VM Detail:** How the underlying OS event poller (`epoll`, `kqueue`, IOCP on Windows, or browser event loop on Web) wakes up the isolate and feeds native I/O or UI events into the Event Queue is runtime- and platform-dependent. Never depend on undocumented VM micro-timings for correctness.
- **`scheduleMicrotask(fn)` vs. `Future.microtask(fn)`:**
  - `scheduleMicrotask(fn)` schedules a `void Function()` directly on the microtask queue without allocating or returning a `Future`.
  - `Future.microtask(fn)` creates and returns a `Future<T>`, scheduling `fn` as a microtask and forwarding any return value or thrown error into that `Future` safely.

## 8. Intermediate & Advanced Explanations
### Nested Asynchronous Scheduling
The most common interview trap happens when an Event Queue callback schedules *both* a new microtask and a new `Future(...)`.

Suppose **Event A** and **Event B** are already sitting in the Event Queue. When Event A executes:
1. Event A runs its synchronous lines until Event A's callback returns.
2. Inside Event A, `Future.microtask(...)` pushes a microtask onto the Microtask Queue, and `Future(...)` pushes **Event C** onto the back of the Event Queue (behind Event B).
3. As soon as Event A finishes, the Event Loop checks the **Microtask Queue again** before popping Event B!
4. Therefore, Event A's microtask executes **before** Event B, even though Event B was queued much earlier!

## 9. Mermaid Diagrams & Execution Timelines

```mermaid
flowchart TD
    Sync["Execute Synchronous Code on Call Stack"] --> EmptyStack{"Call Stack empty?"}
    EmptyStack -- Yes --> CheckMicro{"Microtask Queue empty?"}
    CheckMicro -- No --> RunMicro["Pop and run 1 Microtask"]
    RunMicro --> CheckMicro
    CheckMicro -- Yes --> CheckEvent{"Event Queue empty?"}
    CheckEvent -- No --> RunEvent["Pop and run 1 Event callback"]
    RunEvent --> CheckMicro
    CheckEvent -- Yes --> Idle["Wait for OS events or exit if no open ports or timers"]
```

```mermaid
sequenceDiagram
    participant Stack as Call Stack
    participant Micro as Microtask Queue
    participant Event as Event Queue

    Note over Stack: main() runs sync lines (1, 2)
    Stack->>Event: enqueue Event A
    Stack->>Micro: enqueue Microtask 1
    Stack->>Event: enqueue Event B
    Note over Stack: Call Stack empty
    Micro->>Stack: run Microtask 1 (3)
    Event->>Stack: run Event A (4, 5)
    Stack->>Micro: enqueue Microtask inside A
    Stack->>Event: enqueue Event C
    Note over Micro: Drained BEFORE Event B!
    Micro->>Stack: run Microtask inside A (6)
    Event->>Stack: run Event B (7)
    Event->>Stack: run Event C (8)
```

## 10. Small Runnable Examples
- **Example 01:** [`examples/01_event_loop/ex01_sync_microtask_event.dart`](../../examples/01_event_loop/ex01_sync_microtask_event.dart) — minimal proof that sync runs first, then `scheduleMicrotask`, then `Future(...)`.
- **Example 02:** [`examples/01_event_loop/ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) — nested `Future.microtask` inside Event A preempting Event B.

## 11. Complete Practical Example
Below is the complete nested scheduling tracer from [`lib/event_loop_tracer.dart`](../../lib/event_loop_tracer.dart):

```dart
import 'dart:async';

Future<List<String>> traceNestedEventLoopOrder() async {
  final log = <String>[];

  log.add('1. sync: start');

  Future<void>(() {
    log.add('3. event A: start');
    Future<void>.microtask(() => log.add('4. microtask inside event A'));
    Future<void>(() => log.add('6. event C: scheduled inside event A'));
    log.add('3b. event A: end');
  });

  Future<void>(() {
    log.add('5. event B: queued at top-level');
  });

  scheduleMicrotask(() => log.add('2. top-level microtask'));

  log.add('1b. sync: end');

  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  return log;
}
```

## 12. Expected Output
Running [`ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) produces:

```text
1. sync: start
2. sync: end
3. microtask: top-level
4. event A: start
5. event A: end
6. microtask: queued inside event A
7. event B: queued at top level
8. event C: queued inside event A
```

**Why this exact order happens:**
- Lines `1` and `2` run synchronously on the Call Stack.
- Line `3` drains the Microtask Queue before any Event runs.
- Event A prints `4` and `5`, queues a nested microtask and Event C.
- Right after Event A ends, the Microtask Queue drains line `6` *before* Event B (`7`) gets a turn, followed by Event C (`8`).

## 13. Real-World Flutter Use Cases
- **Deferring state/overlay updates safely:** Using `Future.microtask` inside `initState` when you need a `Future` to run immediately after the current synchronous build/init frame turn finishes (though UI layout/size measurements normally use `WidgetsBinding.instance.addPostFrameCallback` on the Event/Frame pipeline).
- **Understanding `Future.then` timing:** Completed `Future` continuations run as microtasks—meaning chaining many `.then()` steps runs right after the current event before the next user tap or animation frame.

## 14. When to Use & When Not to Use
- **Use `scheduleMicrotask` / `Future.microtask`:** Only for tiny, fast cleanup or state propagation that genuinely must happen before the next Event Queue turn.
- **Do NOT use microtasks:** For CPU-heavy loops, repeated polling, or recursive self-scheduling (`void loop() => scheduleMicrotask(loop);`) which starves the Event Queue completely.

## 15. Common Mistakes & Misconceptions
1. **"Calling `Future(() => ...)` starts running immediately."** -> False; `Future(...)` places the callback on the Event Queue.
2. **"Event B runs right after Event A."** -> False if Event A queued microtasks; microtasks drain between *every* two events.
3. **"Microtasks run on a separate thread."** -> False; everything here runs sequentially on the same single isolate.

## 16. Performance Considerations
- Microtasks execute before UI input and frame-rendering callbacks in the Event Queue. Flooding the Microtask Queue delays frame scheduling and hurts UI responsiveness.
- Keep microtasks tiny (`O(1)` flags, lightweight callbacks).

## 17. Platform-Specific Limitations
- On both Native VM and Web (compiled to JS/Wasm), Dart preserves the guarantee that microtasks run before the next macrotask/event turn. On Web, Dart's microtask queue maps onto browser microtask semantics (such as `Promise` microtasks / `queueMicrotask`), while timers and DOM events sit on the browser task/event queue.

## 18. Best Practices
- Prefer `async` / `await` over raw `scheduleMicrotask` unless you explicitly need microtask scheduling priority.
- Prefer `Future.microtask` over `scheduleMicrotask` when you want a `Future` returned so callers can await or catch errors cleanly.

## 19. Interview Questions with Model Answers

### Q1: What is the difference between the Microtask Queue and the Event Queue in Dart?
- **Model Answer:** In a Dart isolate's single-threaded Event Loop, synchronous code on the Call Stack finishes first. Then the Event Loop drains the entire **Microtask Queue** (used for brief, high-priority continuations like `scheduleMicrotask`, `Future.microtask`, and completed `Future` callbacks) before picking **one** item from the **Event Queue** (`Future(...)`, `Timer`, I/O, UI events). After each event callback finishes, the Microtask Queue drains completely again before the next event runs.
- **Common Incorrect Answer:** *"Microtasks run in parallel on a background thread before events."* -> **Why wrong:** Both queues run sequentially on the **same** isolate thread; microtasks only have scheduling priority.

### Q2: If Event A schedules a `Future.microtask` while Event B is already waiting in the Event Queue, which runs next after Event A finishes?
- **Model Answer:** The `Future.microtask` scheduled inside Event A runs before Event B, because the Event Loop always drains the Microtask Queue completely after every event before dequeuing the next Event Queue item.
- **Common Incorrect Answer:** *"Event B runs first because it was queued earlier (FIFO)."* -> **Why wrong:** FIFO applies within each queue separately, not across queues; the Microtask Queue strictly preempts the Event Queue.

## 20. Practical Exercises & Solutions
- **Exercise:** [`exercises/01_event_loop/predict_order_exercise.dart`](../../exercises/01_event_loop/predict_order_exercise.dart) — Predict the exact execution sequence before running.
- **Solution:** [`solutions/01_event_loop/predict_order_solution.dart`](../../solutions/01_event_loop/predict_order_solution.dart) — Check only after making your prediction.
- **Automated Tests:** [`test/module_01_event_loop_test.dart`](../../test/module_01_event_loop_test.dart)

## 21. Key Takeaways
- Synchronous code runs to completion before any queue runs.
- Microtask Queue drains completely *before* the first event and *between* every event.
- Overusing microtasks starves the Event Queue and delays Flutter frames.

## 22. Official References
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Mermaid Diagrams](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)

