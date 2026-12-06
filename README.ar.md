**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)**

# معمل هندسة Dart — Dart Engineering Lab

[![Dart CI](https://github.com/fares1908/dart-engineering-lab/actions/workflows/dart.yml/badge.svg)](https://github.com/fares1908/dart-engineering-lab/actions/workflows/dart.yml)

أهلاً بيك في **Dart Engineering Lab** — ده مرجع تعليمي مفتوح باللغتين **الإنجليزي** و**المصري البلدي السهل**، معمول عشان تفهم البرمجة غير المتزامنة (Async) والـ Concurrency والـ Isolates في Dart من الصفر لحد ما تدخل بيها أي إنترفيو وإنت واثق في نفسك، باستخدام Pure Dart ومن غير أي حشو أو تعقيد.

---

## ليه عملنا الريبو ده؟

أغلب الشروحات على النت بتديك حتة كود وتقولك "اعمل كوبي بيست وهيشتغل"، بس محدش بيشرحلك **ليه الكود مشي بالترتيب ده**، ولا إيه اللي بيحصل جوه الذاكرة، ولا ليه شاشة Flutter ساعات بتهنج وتقطّع رغم إنك كاتب `async` و `await`!

هنا الموضوع متظبط عشان يوصلك الصورة كاملة:
- **شرح بالمصري البلدي والإنجليزي بنفس القوة:** كل درس ليه ملف إنجليزي (`README.md`) وملف مصري (`README.ar.md`) بنفس العمق والتفاصيل بالظبط، مش ترجمة مختصرة.
- **مثال صغير قبل المثال الكبير:** بنبدأ بأبسط تشبيه من حياتنا اليومية، وبعدها أصغر كود ممكن، لحد ما نوصل للشكل العملي الكامل.
- **أمثلة بتشتغل قدام عينك:** كل الكود في `examples/` بيتنفذ بالـ Terminal وله نتايج متأكدة.
- **تمارين تحلها بإيدك:** في `exercises/`، وليها حلول منفصلة في `solutions/` عشان متغشش نفسك.
- **اختبارات حقيقية:** في `test/` عشان تتأكد إن كل فكرة شغالة صح.

---

## الريبو ده لمين؟

- **مطورين Flutter و Dart** اللي بيجهزوا لإنترفيوهات Mid-Level Flutter Developer أو Mobile Software Engineer.
- **أي مبرمج مصري أو عربي** بيتوه في الكلام الأكاديمي الإنجليزي وعايز حد يفهمه الموضوع بالبلدي من غير ما يضيع المصطلحات الإنجليزية الصح.
- **الـ Recruiters والـ Interviewers** اللي عايزين يشوفوا فهم عملي حقيقي للأساسيات، كود نضيف، واختبارات مظبوطة.

---

## مين اللي عمل المشروع؟

- **الاسم:** فارس سامي محمد (Fares Samy Mohamed)
- **التخصص:** Flutter Developer | Mobile Software Engineer
- **GitHub:** [github.com/fares1908](https://github.com/fares1908)
- **LinkedIn:** [linkedin.com/in/fares1907](https://www.linkedin.com/in/fares1907)
- **Portfolio:** [fares-portfolio.rootflow.tech](https://fares-portfolio.rootflow.tech/)

---

## خريطة المذاكرة (Learning Roadmap)

```mermaid
flowchart LR
    M1["01. Event Loop — Queues & Priority"] --> M2["02. Futures & Async/Await — Frame Budgets"]
    M2 --> M3["03. Completer — Manual Future Control"]
    M3 --> M4["04. Isolates — Parallelism & Ports"]
    M4 --> M5["05. Persistent Worker — Handshake & Shutdown"]
    M5 -. "دروس جاية بعدين" .-> F1["Request Correlation, Worker Pools & Streams"]
```

بص على [ROADMAP.md](ROADMAP.md) عشان تعرف إيه اللي اتشرح دلوقتي وإيه المواضيع اللي لسه هنتعلمها قدام.

---

## فهرس الدروس

| الوحدة | الموضوع | الشرح بالإنجليزي | الشرح بالمصري | الأمثلة | التمرين والحل |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **01** | **Event Loop** | [Module 01 (EN)](docs/01-event-loop/README.md) | [الوحدة 01 (مصري)](docs/01-event-loop/README.ar.md) | [`examples/01_event_loop/`](examples/01_event_loop/) | [التمرين](exercises/01_event_loop/predict_order_exercise.dart) · [الحل](solutions/01_event_loop/predict_order_solution.dart) |
| **02** | **Futures & Async/Await** | [Module 02 (EN)](docs/02-async-await/README.md) | [الوحدة 02 (مصري)](docs/02-async-await/README.ar.md) | [`examples/02_async_await/`](examples/02_async_await/) | [التمرين](exercises/02_async_await/concurrent_dashboard_exercise.dart) · [الحل](solutions/02_async_await/concurrent_dashboard_solution.dart) |
| **03** | **Completer** | [Module 03 (EN)](docs/03-completer/README.md) | [الوحدة 03 (مصري)](docs/03-completer/README.ar.md) | [`examples/03_completer/`](examples/03_completer/) | [التمرين](exercises/03_completer/callback_adapter_exercise.dart) · [الحل](solutions/03_completer/callback_adapter_solution.dart) |
| **04** | **Isolates** | [Module 04 (EN)](docs/04-isolates/README.md) | [الوحدة 04 (مصري)](docs/04-isolates/README.ar.md) | [`examples/04_isolates/`](examples/04_isolates/) | [التمرين](exercises/04_isolates/offload_primes_exercise.dart) · [الحل](solutions/04_isolates/offload_primes_solution.dart) |
| **05** | **Persistent Worker Isolate** | [Module 05 (EN)](docs/05-persistent-worker/README.md) | [الوحدة 05 (مصري)](docs/05-persistent-worker/README.ar.md) | [`examples/05_persistent_worker/`](examples/05_persistent_worker/) | [التمرين](exercises/05_persistent_worker/square_worker_exercise.dart) · [الحل](solutions/05_persistent_worker/square_worker_solution.dart) |

---

## تقسيمة الفولدرات

```text
dart-engineering-lab/
├── README.md                    # الدليل الرئيسي بالإنجليزي
├── README.ar.md                 # الدليل الرئيسي بالمصري
├── ROADMAP.md                   # خطة الدروس والمواضيع الجاية
├── PROGRESS.md                  # متابعة مذاكرتك خطوة بخطوة
├── CONTRIBUTING.md              # إزاي نضيف دروس جديدة بنفس الشكل
├── docs/
│   ├── _templates/              # قوالب جاهزة للدروس الجديدة
│   ├── 01-event-loop/
│   ├── 02-async-await/
│   ├── 03-completer/
│   ├── 04-isolates/
│   └── 05-persistent-worker/
├── examples/                    # أمثلة بتشتغل على طول
├── exercises/                   # تمارين تحلها بإيدك
├── solutions/                   # الحلول الصح لكل تمرين
├── lib/                         # كود مشترك و SquareWorker
├── test/                        # اختبارات أوتوماتيك
├── assets/
├── .github/workflows/dart.yml   # فحص أوتوماتيك على GitHub
├── analysis_options.yaml
├── pubspec.yaml
└── .gitignore
```

---

## إزاي تشغّل الأمثلة والاختبارات عندك؟

### اللي محتاجه على جهازك
- Dart SDK (`^3.11.5`)

### تنزيل المكتبات وفحص الكود

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

### تشغيل كل مثال لوحده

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

## وصلت لفين في المذاكرة؟

بص على [PROGRESS.md](PROGRESS.md) — مقسّمين فيه التقدم بصدق تام: النظري لوحده، والتطبيق العملي لوحده، ومراجعتك الشخصية لوحدها (مفيش حاجة بتاخد علامة "أتقنتها" لمجرد إن الشرح مكتوب!).

---

## المصادر الرسمية

- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Diagrams (Mermaid)](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)
