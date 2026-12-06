**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)**

# معمل هندسة Dart — Dart Engineering Lab

[![Dart CI](https://github.com/fares1908/dart-engineering-lab/actions/workflows/dart.yml/badge.svg)](https://github.com/fares1908/dart-engineering-lab/actions/workflows/dart.yml)

مستودع تعليمي مفتوح باللغة **الإنجليزية** و**العامية المصرية** مبني على التوثيق العميق أولاً (Documentation-First)، وبيغطي مفاهيم البرمجة غير المتزامنة في Dart من الصفر لحد المستوى المتقدم في الـ Async والـ Concurrency والـ Isolates، باستخدام Pure Dart وبدون أي تعقيدات إضافية.

---

## مقدمة والهدف من المستودع

كتير من المصادر بتعرض أمثلة كود صغيرة من غير ما تشرح **ليه** الكود اتنفذ بالترتيب ده، أو إيه الفرق بين ضمانات اللغة وتفاصيل التنفيذ في وقت التشغيل (Runtime)، أو إزاي الكلام ده بيأثر فعلياً على سلاسة شاشة Flutter.

المشروع ده هدفه يبني فهم هندسي حقيقي عن طريق:

- شروحات تدريجية بنفس العمق التقني باللغتين **الإنجليزية** و**العامية المصرية** (`README.md` و `README.ar.md`).
- أمثلة Pure Dart صغيرة وقابلة للتشغيل الفوري في مجلد `examples/`.
- تمارين عملية في `exercises/` مع حلول منفصلة في `solutions/`.
- اختبارات آلية حتمية (Deterministic Tests) في `test/`.
- رسومات Mermaid توضيحية وأسئلة إنترفيو عملية بإجابات نموذجية.

---

## المستودع ده لمين؟

- **مطورو Flutter و Dart** اللي بيستعدوا لإنترفيوهات Mid-Level Flutter Developer و Mobile Software Engineer.
- **المطورون الناطقون بالعربية والمصريون** اللي عايزين يفهموا المفاهيم الصعبة بالعامية المصرية البسيطة مع الحفاظ على المصطلحات الإنجليزية الصح.
- **مسؤولو التوظيف والـ Technical Interviewers** لتقييم الفهم العملي للأساسيات وجودة الكود والاختبارات.

---

## عن المؤلف

- **الاسم:** فارس سامي محمد (Fares Samy Mohamed)
- **الدور الوظيفي:** Flutter Developer | Mobile Software Engineer
- **حساب GitHub:** [github.com/fares1908](https://github.com/fares1908)
- **حساب LinkedIn:** [linkedin.com/in/fares1907](https://www.linkedin.com/in/fares1907)
- **البورتفوليو:** [fares-portfolio.rootflow.tech](https://fares-portfolio.rootflow.tech/)

---

## خريطة التعلم (Learning Roadmap)

```mermaid
flowchart LR
    M1["01. Event Loop — Queues & Priority"] --> M2["02. Futures & Async/Await — Frame Budgets"]
    M2 --> M3["03. Completer — Manual Future Control"]
    M3 --> M4["04. Isolates — Parallelism & Ports"]
    M4 --> M5["05. Persistent Worker — Handshake & Shutdown"]
    M5 -. "موضوعات قادمة" .-> F1["Request Correlation, Worker Pools & Streams"]
```

راجع ملف [ROADMAP.md](ROADMAP.md) عشان تشوف النطاق الحالي والموضوعات المخطط دراستها في المراحل الجاية.

---

## فهرس الوحدات التعليمية

| الوحدة | الموضوع | الشرح بالإنجليزية | الشرح بالمصري | الأمثلة | التمرين والحل |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **01** | **Event Loop** | [Module 01 (EN)](docs/01-event-loop/README.md) | [الوحدة 01 (مصري)](docs/01-event-loop/README.ar.md) | [`examples/01_event_loop/`](examples/01_event_loop/) | [التمرين](exercises/01_event_loop/predict_order_exercise.dart) · [الحل](solutions/01_event_loop/predict_order_solution.dart) |
| **02** | **Futures & Async/Await** | [Module 02 (EN)](docs/02-async-await/README.md) | [الوحدة 02 (مصري)](docs/02-async-await/README.ar.md) | [`examples/02_async_await/`](examples/02_async_await/) | [التمرين](exercises/02_async_await/concurrent_dashboard_exercise.dart) · [الحل](solutions/02_async_await/concurrent_dashboard_solution.dart) |
| **03** | **Completer** | [Module 03 (EN)](docs/03-completer/README.md) | [الوحدة 03 (مصري)](docs/03-completer/README.ar.md) | [`examples/03_completer/`](examples/03_completer/) | [التمرين](exercises/03_completer/callback_adapter_exercise.dart) · [الحل](solutions/03_completer/callback_adapter_solution.dart) |
| **04** | **Isolates** | [Module 04 (EN)](docs/04-isolates/README.md) | [الوحدة 04 (مصري)](docs/04-isolates/README.ar.md) | [`examples/04_isolates/`](examples/04_isolates/) | [التمرين](exercises/04_isolates/offload_primes_exercise.dart) · [الحل](solutions/04_isolates/offload_primes_solution.dart) |
| **05** | **Persistent Worker Isolate** | [Module 05 (EN)](docs/05-persistent-worker/README.md) | [الوحدة 05 (مصري)](docs/05-persistent-worker/README.ar.md) | [`examples/05_persistent_worker/`](examples/05_persistent_worker/) | [التمرين](exercises/05_persistent_worker/square_worker_exercise.dart) · [الحل](solutions/05_persistent_worker/square_worker_solution.dart) |

---

## هيكل المشروع

```text
dart-engineering-lab/
├── README.md                    # الدليل الرئيسي بالإنجليزية
├── README.ar.md                 # الدليل الرئيسي بالعامية المصرية
├── ROADMAP.md                   # خطة التعلم والموضوعات المستقبلية
├── PROGRESS.md                  # متابعة التقدم والمراجعة الشخصية
├── CONTRIBUTING.md              # قالب الفصول ومعايير الكود
├── docs/
│   ├── _templates/              # قوالب جاهزة لإضافة فصول جديدة
│   ├── 01-event-loop/
│   ├── 02-async-await/
│   ├── 03-completer/
│   ├── 04-isolates/
│   └── 05-persistent-worker/
├── examples/                    # أمثلة عملية صغيرة لكل وحدة
├── exercises/                   # تمارين تطبيقية للمذاكرة
├── solutions/                   # الحلول الكاملة المختبرة لكل تمرين
├── lib/                         # دوال مساعدة مشتركة و SquareWorker
├── test/                        # اختبارات آلية حتمية
├── assets/
├── .github/workflows/dart.yml   # فحص تلقائي عبر GitHub Actions
├── analysis_options.yaml
├── pubspec.yaml
└── .gitignore
```

---

## تشغيل الأمثلة والاختبارات

### المتطلبات
- Dart SDK (`^3.11.5`)

### تثبيت الاعتماديات وفحص الجودة

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

### تشغيل الأمثلة واحد بواحد

```bash
# الوحدة 01 — Event Loop
dart run examples/01_event_loop/ex01_sync_microtask_event.dart
dart run examples/01_event_loop/ex02_nested_microtasks_and_events.dart

# الوحدة 02 — Futures & Async/Await
dart run examples/02_async_await/ex01_future_lifecycle_and_await.dart
dart run examples/02_async_await/ex02_sequential_vs_concurrent.dart
dart run examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart

# الوحدة 03 — Completer
dart run examples/03_completer/ex01_completer_basics.dart
dart run examples/03_completer/ex02_callback_to_future.dart
dart run examples/03_completer/ex03_timeout_and_retry.dart

# الوحدة 04 — Isolates
dart run examples/04_isolates/ex01_isolate_run_and_memory.dart
dart run examples/04_isolates/ex02_spawn_one_way_and_two_way.dart

# الوحدة 05 — Persistent Worker Isolate
dart run examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart
dart run examples/05_persistent_worker/ex02_square_worker_lifecycle.dart
```

---

## متابعة التقدم (Learning Progress)

ملف [PROGRESS.md](PROGRESS.md) بيفصل بوضوح بين حالة دراسة النظري، وتوثيق الفصول، وتشغيل الأمثلة والاختبارات، وحل التمارين، والمراجعة الشخصية من صاحب المستودع.

---

## المراجع الرسمية المعتمدة

- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Diagrams (Mermaid)](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)
