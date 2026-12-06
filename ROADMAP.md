**Navigation:** [English README](README.md) | [المصرية (Arabic README)](README.ar.md)

# Learning Roadmap — Dart Engineering Lab

This roadmap distinguishes clearly between **current Phase 1 topics** (studied, documented, implemented, and tested) and **future learning topics** (explicitly not yet implemented or claimed as mastered).

---

## Phase 1: Async & Concurrency Foundations (Current Scope)

| Module | Topics Covered | Status |
| :---: | :--- | :--- |
| **01** | **Event Loop:** Call stack, synchronous execution, Microtask Queue, Event Queue, `scheduleMicrotask`, `Future.microtask`, nested execution | Documented & Tested (Pending personal exercise completion) |
| **02** | **Futures & Async/Await:** Future lifecycle (pending/success/error), execution before/after `await`, awaited vs unawaited, sequential vs `Future.wait`, CPU vs I/O-bound, blocking vs non-blocking, 60/90/120 Hz frame budgets & jank | Documented & Tested (Pending personal exercise completion) |
| **03** | **Completer:** Why `Completer` exists, `Future` vs `Completer`, `Completer<T>`, `Completer<void>`, `complete`, `completeError`, `isCompleted`, double completion `StateError`, callback-to-Future conversion, retry with new `Completer`, timeout behavior | Documented & Tested (Pending personal exercise completion) |
| **04** | **Isolates:** Isolated memory & mutable state, concurrency vs parallelism, `Isolate.run`, Flutter `compute`, native vs web platform behavior, `Isolate.spawn`, `ReceivePort`, `SendPort`, one-way & two-way messaging, overhead & tradeoffs | Documented & Tested (Pending personal exercise completion) |
| **05** | **Persistent Worker Isolate:** Short-lived vs long-lived isolates, initialization, `SendPort` exchange handshake, `Completer<SendPort>` readiness, isolate creation vs application readiness, squaring integers across multiple tasks, graceful shutdown, closing `ReceivePort`s, educational limitations | Documented & Tested (Pending personal exercise completion) |

---

## Future Learning Topics (Not Yet Studied / Not Yet Implemented)

The topics below are intentionally excluded from Phase 1 implementations and marked as **future expansion**:

1. **Request Correlation & Out-of-Order Replies:** Correlating concurrent requests over a single `SendPort`/`ReceivePort` using unique request IDs (`Map<int, Completer>`).
2. **Advanced Worker Pools & Backpressure:** Managing multiple worker isolates, bounded task queues, load balancing, and `TransferableTypedData` zero-copy buffers.
3. **Worker Crash Recovery & Task Cancellation:** Handling fatal isolate errors (`addErrorListener` / `addOnExitListener`), automatic restarts, and cancellation tokens.
4. **Streams & Reactive Patterns:** `StreamController`, single-subscription vs broadcast streams, `StreamTransformer`, backpressure, and `async*` / `yield`.
5. **Flutter Platform Channels in Background Isolates:** `BackgroundIsolateBinaryMessenger` and plugin usage inside spawned isolates.
6. **Memory, Garbage Collection & Dart DevTools Profiling:** Heap snapshots, allocation tracking, and frame-rendering diagnostics.

