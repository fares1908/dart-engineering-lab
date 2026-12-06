**Language:** **English** | [المصرية (Egyptian Arabic)](README.ar.md)

# Dart Engineering Lab

[![Dart CI](https://github.com/fares1908/dart-engineering-lab/actions/workflows/dart.yml/badge.svg)](https://github.com/fares1908/dart-engineering-lab/actions/workflows/dart.yml)

A documentation-first, bilingual (**English** & **Egyptian Colloquial Arabic**) Pure Dart educational repository exploring asynchronous programming, Event Loop internals, `Future` / `async` / `await`, `Completer`, `Isolate` concurrency, and persistent background workers.

---

## Introduction & Purpose

Most learning repositories stop at short code snippets without explaining *why* execution behaves the way it does, what Dart guarantees at the language level versus runtime behavior, or what breaks in real Flutter applications.

**Dart Engineering Lab** bridges that gap through:

- Deep, progressive explanations in **English** and **Egyptian Arabic** (`README.md` + `README.ar.md` with equal technical depth).
- Minimal runnable Pure Dart programs in `examples/`.
- Hands-on practice tasks in `exercises/` with separate verified solutions in `solutions/`.
- Deterministic automated unit tests in `test/`.
- Mermaid diagrams, execution timelines, and Mid-Level Flutter interview preparation.

---

## Target Audience

- **Flutter & Dart Developers** preparing for Mid-Level Flutter Developer and Mobile Software Engineer interviews.
- **Arabic & Egyptian Developers** looking for clear, practical explanations in simple Egyptian Arabic while preserving accurate English engineering terminology.
- **Technical Recruiters & Interviewers** reviewing structured documentation, tested concurrency fundamentals, and clean Dart practices.

---

## Author

- **Name:** Fares Samy Mohamed
- **Role:** Flutter Developer | Mobile Software Engineer
- **GitHub:** [github.com/fares1908](https://github.com/fares1908)
- **LinkedIn:** [linkedin.com/in/fares1907](https://www.linkedin.com/in/fares1907)
- **Portfolio:** [fares-portfolio.rootflow.tech](https://fares-portfolio.rootflow.tech/)

---

## Learning Roadmap

```mermaid
flowchart LR
    M1["01. Event Loop — Queues & Priority"] --> M2["02. Futures & Async/Await — Frame Budgets"]
    M2 --> M3["03. Completer — Manual Future Control"]
    M3 --> M4["04. Isolates — Parallelism & Ports"]
    M4 --> M5["05. Persistent Worker — Handshake & Shutdown"]
    M5 -. "Future Topics" .-> F1["Request Correlation, Worker Pools & Streams"]
```

See [ROADMAP.md](ROADMAP.md) for current scope and upcoming learning topics.

---

## Chapters Index

| Module | Topic | English Chapter | Egyptian Arabic Chapter | Examples | Exercise & Solution |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **01** | **Event Loop** | [Module 01 (EN)](docs/01-event-loop/README.md) | [الوحدة 01 (مصري)](docs/01-event-loop/README.ar.md) | [`examples/01_event_loop/`](examples/01_event_loop/) | [Exercise](exercises/01_event_loop/predict_order_exercise.dart) · [Solution](solutions/01_event_loop/predict_order_solution.dart) |
| **02** | **Futures & Async/Await** | [Module 02 (EN)](docs/02-async-await/README.md) | [الوحدة 02 (مصري)](docs/02-async-await/README.ar.md) | [`examples/02_async_await/`](examples/02_async_await/) | [Exercise](exercises/02_async_await/concurrent_dashboard_exercise.dart) · [Solution](solutions/02_async_await/concurrent_dashboard_solution.dart) |
| **03** | **Completer** | [Module 03 (EN)](docs/03-completer/README.md) | [الوحدة 03 (مصري)](docs/03-completer/README.ar.md) | [`examples/03_completer/`](examples/03_completer/) | [Exercise](exercises/03_completer/callback_adapter_exercise.dart) · [Solution](solutions/03_completer/callback_adapter_solution.dart) |
| **04** | **Isolates** | [Module 04 (EN)](docs/04-isolates/README.md) | [الوحدة 04 (مصري)](docs/04-isolates/README.ar.md) | [`examples/04_isolates/`](examples/04_isolates/) | [Exercise](exercises/04_isolates/offload_primes_exercise.dart) · [Solution](solutions/04_isolates/offload_primes_solution.dart) |
| **05** | **Persistent Worker Isolate** | [Module 05 (EN)](docs/05-persistent-worker/README.md) | [الوحدة 05 (مصري)](docs/05-persistent-worker/README.ar.md) | [`examples/05_persistent_worker/`](examples/05_persistent_worker/) | [Exercise](exercises/05_persistent_worker/square_worker_exercise.dart) · [Solution](solutions/05_persistent_worker/square_worker_solution.dart) |

---

## Repository Structure

```text
dart-engineering-lab/
├── README.md                    # Root guide (English)
├── README.ar.md                 # Root guide (Egyptian Arabic)
├── ROADMAP.md                   # Current phase & future topics
├── PROGRESS.md                  # Honest study & review tracker
├── CONTRIBUTING.md              # Chapter template & code standards
├── docs/
│   ├── _templates/              # Reusable bilingual chapter templates
│   ├── 01-event-loop/
│   ├── 02-async-await/
│   ├── 03-completer/
│   ├── 04-isolates/
│   └── 05-persistent-worker/
├── examples/                    # Runnable minimal examples per module
├── exercises/                   # Starter practice files with TODOs
├── solutions/                   # Verified solutions for each exercise
├── lib/                         # Shared pure Dart helpers & SquareWorker
├── test/                        # Deterministic unit test suites
├── assets/
├── .github/workflows/dart.yml   # GitHub Actions CI verification
├── analysis_options.yaml
├── pubspec.yaml
└── .gitignore
```

---

## Running Examples & Verification

### Prerequisites
- Dart SDK (`^3.11.5`)

### Install Dependencies & Run Quality Checks

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

### Run Individual Examples

```bash
# Module 01 — Event Loop
dart run examples/01_event_loop/ex01_sync_microtask_event.dart
dart run examples/01_event_loop/ex02_nested_microtasks_and_events.dart

# Module 02 — Futures & Async/Await
dart run examples/02_async_await/ex01_future_lifecycle_and_await.dart
dart run examples/02_async_await/ex02_sequential_vs_concurrent.dart
dart run examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart

# Module 03 — Completer
dart run examples/03_completer/ex01_completer_basics.dart
dart run examples/03_completer/ex02_callback_to_future.dart
dart run examples/03_completer/ex03_timeout_and_retry.dart

# Module 04 — Isolates
dart run examples/04_isolates/ex01_isolate_run_and_memory.dart
dart run examples/04_isolates/ex02_spawn_one_way_and_two_way.dart

# Module 05 — Persistent Worker Isolate
dart run examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart
dart run examples/05_persistent_worker/ex02_square_worker_lifecycle.dart
```

---

## Learning Progress

Progress is tracked transparently in [PROGRESS.md](PROGRESS.md), separating theory study, code/documentation verification, pending hands-on exercises, and personal owner review (a module is never marked mastered simply because documentation exists).

---

## Official References

- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Diagrams (Mermaid)](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)
