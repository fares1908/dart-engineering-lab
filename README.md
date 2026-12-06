# Dart Engineering Lab — Phase 1: Async & Concurrency

> Hands-on Dart engineering experiments covering asynchronous programming, event loops, concurrency, isolates, and background workers through executable examples and automated tests.

This Pure Dart learning repository was built as structured preparation for **Mid-Level Flutter Developer** and **Mobile Software Engineer** interviews. Every concept is taught progressively through minimal executable programs, deterministic automated tests, Mermaid architecture diagrams, and bilingual study guides.

---

## Modules Overview

| Module | Topic | Key Concepts Covered | Examples |
| :--- | :--- | :--- | :--- |
| **01** | [Event Loop](bin/01_event_loop/) | Sync execution, Microtask Queue priority, Event Queue, nested scheduling, prediction checks | `ex01_sync_vs_event_vs_microtask.dart`, `ex02_nested_async_execution.dart` |
| **02** | [Future & Async/Await](bin/02_async_await/) | Future lifecycle, sync execution before first `await`, suspension, `Future.wait`, error handling, blocking vs non-blocking | `ex01_future_lifecycle_and_sync_start.dart`, `ex02_sequential_vs_concurrent.dart`, `ex03_error_handling_and_blocking.dart` |
| **03** | [Isolate Fundamentals](bin/03_isolate_fundamentals/) | Main Isolate, CPU-bound vs I/O-bound, isolated memory, `Isolate.run`, 60/90/120 Hz frame budgets | `ex01_async_is_not_parallel.dart`, `ex02_isolate_run_and_isolated_memory.dart`, `ex03_frame_budgets_and_jank.dart` |
| **04** | [Isolate Communication](bin/04_isolate_communication/) | `Isolate.spawn`, `SendPort`, `ReceivePort`, one-way & two-way messaging, initialization handshake | `ex01_one_way_communication.dart`, `ex02_two_way_communication.dart`, `ex03_worker_initialization_handshake.dart` |
| **05** | [Completer](bin/05_completer/) | Manual `Future` lifecycle, `complete()`, `completeError()`, `isCompleted`, double completion, callback-to-Future, `Completer<void>`, timeout & retry | `ex01_completer_basics_and_errors.dart`, `ex02_callback_to_future_and_void.dart`, `ex03_timeout_and_retry_completer.dart` |
| **06** | [Persistent Worker](bin/06_persistent_worker/) | Single long-lived isolate, `Completer` handshake, task correlation, CPU batching, error propagation, bounded waiting, graceful shutdown | `ex01_simple_math_worker.dart`, `ex02_cpu_task_worker_and_shutdown.dart` |

---

## Repository Structure

```text
dart-engineering-lab/
├── bin/
│   ├── 01_event_loop/
│   ├── 02_async_await/
│   ├── 03_isolate_fundamentals/
│   ├── 04_isolate_communication/
│   ├── 05_completer/
│   └── 06_persistent_worker/
├── lib/
│   ├── event_loop_tracer.dart
│   ├── isolate_math.dart
│   └── persistent_worker.dart
├── test/
│   ├── module_01_event_loop_test.dart
│   ├── module_02_async_await_test.dart
│   ├── module_03_isolate_fundamentals_test.dart
│   ├── module_04_isolate_communication_test.dart
│   ├── module_05_completer_test.dart
│   └── module_06_persistent_worker_test.dart
├── docs/
│   ├── diagrams/
│   │   └── async_concurrency_diagrams.md
│   ├── interview_questions.md
│   └── learning_guide_ar.md
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

---

## Getting Started

### Prerequisites
- Dart SDK (`^3.11.5`)

### Install Dependencies & Verify Quality Gates

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

### Run Executable Examples

```bash
# Module 01 — Event Loop
dart run bin/01_event_loop/ex01_sync_vs_event_vs_microtask.dart
dart run bin/01_event_loop/ex02_nested_async_execution.dart

# Module 02 — Future & Async/Await
dart run bin/02_async_await/ex01_future_lifecycle_and_sync_start.dart
dart run bin/02_async_await/ex02_sequential_vs_concurrent.dart
dart run bin/02_async_await/ex03_error_handling_and_blocking.dart

# Module 03 — Isolate Fundamentals
dart run bin/03_isolate_fundamentals/ex01_async_is_not_parallel.dart
dart run bin/03_isolate_fundamentals/ex02_isolate_run_and_isolated_memory.dart
dart run bin/03_isolate_fundamentals/ex03_frame_budgets_and_jank.dart

# Module 04 — Isolate Communication
dart run bin/04_isolate_communication/ex01_one_way_communication.dart
dart run bin/04_isolate_communication/ex02_two_way_communication.dart
dart run bin/04_isolate_communication/ex03_worker_initialization_handshake.dart

# Module 05 — Completer
dart run bin/05_completer/ex01_completer_basics_and_errors.dart
dart run bin/05_completer/ex02_callback_to_future_and_void.dart
dart run bin/05_completer/ex03_timeout_and_retry_completer.dart

# Module 06 — Persistent Worker
dart run bin/06_persistent_worker/ex01_simple_math_worker.dart
dart run bin/06_persistent_worker/ex02_cpu_task_worker_and_shutdown.dart
```

---

## Documentation & Interview Prep

- **Visual Diagrams (Mermaid):** [docs/diagrams/async_concurrency_diagrams.md](docs/diagrams/async_concurrency_diagrams.md)
- **Arabic Learning Guide (Egyptian Arabic):** [docs/learning_guide_ar.md](docs/learning_guide_ar.md)
- **Interview Questions & Pitfalls:** [docs/interview_questions.md](docs/interview_questions.md)

### Educational vs. Production Scope (Persistent Worker)
The `PersistentWorker` in [lib/persistent_worker.dart](lib/persistent_worker.dart) is intentionally kept clean and educational. Production worker pools additionally address:
- Worker crash detection and automatic restart (`Isolate.addOnExitListener` / `addErrorListener`)
- Queue capacity limits and backpressure policies
- Explicit task cancellation tokens
- `TransferableTypedData` for zero-copy large binary transfers

---

## Official References

- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Dart Isolates](https://dart.dev/language/isolates)
- [Completer API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [Dart `create` CLI](https://dart.dev/tools/dart-create)
- [Testing Dart Code](https://dart.dev/tools/testing)
