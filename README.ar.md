**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)**

# معمل هندسة Dart — Dart Engineering Lab

[![Dart CI](https://github.com/fares1908/dart-engineering-lab/actions/workflows/dart.yml/badge.svg)](https://github.com/fares1908/dart-engineering-lab/actions/workflows/dart.yml)

أهلاً بيك يا بطل في **Dart Engineering Lab**!
تخيل إننا قاعدين مع بعض على القهوة وبنفتح اللاب توب عشان نفهم Dart بجد — من الصفر لحد ما تدخل أي إنترفيو Mid-Level Flutter وأنت حاطط رجل على رجل.

الريبو ده مش مجرد كود مرمي وخلاص؛ ده شرح بالبلدي والمصري العامي السهل (ومعاه نسخة إنجليزي بنفس القوة)، مبني على **Pure Dart** عشان نفهم الأساس صح من غير زحمة Flutter ولا تعقيد.

---

## ليه عملنا الريبو ده؟

أغلب الكورسات بتقولك: *"اكتب `async` و `await` هنا وخلاص"*، بس محدش بيشرحلك **ليه** السطر ده اشتغل قبل السطر التاني، ولا ليه الموبايل بيقطّع (Jank) رغم إنك حاطط `async`، ولا إيه اللي بيحصل جوه الذاكرة لما تفتح Isolate!

عشان كده عملنا المعمل ده على الهادي كده:
- **شرح بالمصري البلدي والإنجليزي بنفس العمق:** كل درس ليه ملف إنجليزي (`README.md`) وملف بالمصري العامي (`README.ar.md`)، الاتنين فيهم نفس التفاصيل بالظبط ومفيش واحد مختصر عن التاني.
- **مثال صغنن قبل المثال الكبير:** بنبدأ دايماً بتشبيه من حياتنا، وبعدها حتة كود قد كده، لحد ما نوصل للشكل الكامل.
- **كل مثال بيشتغل بإيدك:** شغّل أي ملف في `examples/` وشوف النتيجة بعينك.
- **تمارين تختبر بيها نفسك:** ادخل على `exercises/` وحل بإيدك، والحل الصح مستنيك لوحده في `solutions/`.
- **اختبارات أوتوماتيك:** في `test/` عشان نضمن إن الكلام النظري شغال عملي 100%.

---

## الريبو ده معمول لمين؟

- **لكل Flutter / Dart Developer** بيجهز لإنترفيوهات Mid-Level وعايز يفهم اللي ورا الكواليس.
- **لأي حد في مصر والوطن العربي** بيزهق من الكلام الإنجليزي الناشف وعايز حد يفهمه الموضوع كأنه قاعد مع صاحبه على القهوة — بس بالمصطلحات الإنجليزي الصح بتاعة الشغل.
- **للـ Recruiters والـ Interviewers** اللي عايزين يشوفوا فهم عملي حقيقي، كود نضيف، وتفكير هندسي مظبوط.

---

## مين صاحب الريبو؟

- **الاسم:** فارس سامي محمد (Fares Samy Mohamed)
- **الشغل:** Flutter Developer | Mobile Software Engineer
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

بص على [ROADMAP.md](ROADMAP.md) عشان تعرف إيه اللي خلصناه دلوقتي وإيه المواضيع اللي لسه جاية في السكة.

---

## جدول الدروس (ادخل بالترتيب)

| الوحدة | الدرس | الشرح بالإنجليزي | الشرح بالمصري (على القهوة) | الأمثلة | التمرين والحل |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **01** | **Event Loop** | [Module 01 (EN)](docs/01-event-loop/README.md) | [الوحدة 01 (مصري)](docs/01-event-loop/README.ar.md) | [`examples/01_event_loop/`](examples/01_event_loop/) | [التمرين](exercises/01_event_loop/predict_order_exercise.dart) · [الحل](solutions/01_event_loop/predict_order_solution.dart) |
| **02** | **Futures & Async/Await** | [Module 02 (EN)](docs/02-async-await/README.md) | [الوحدة 02 (مصري)](docs/02-async-await/README.ar.md) | [`examples/02_async_await/`](examples/02_async_await/) | [التمرين](exercises/02_async_await/concurrent_dashboard_exercise.dart) · [الحل](solutions/02_async_await/concurrent_dashboard_solution.dart) |
| **03** | **Completer** | [Module 03 (EN)](docs/03-completer/README.md) | [الوحدة 03 (مصري)](docs/03-completer/README.ar.md) | [`examples/03_completer/`](examples/03_completer/) | [التمرين](exercises/03_completer/callback_adapter_exercise.dart) · [الحل](solutions/03_completer/callback_adapter_solution.dart) |
| **04** | **Isolates** | [Module 04 (EN)](docs/04-isolates/README.md) | [الوحدة 04 (مصري)](docs/04-isolates/README.ar.md) | [`examples/04_isolates/`](examples/04_isolates/) | [التمرين](exercises/04_isolates/offload_primes_exercise.dart) · [الحل](solutions/04_isolates/offload_primes_solution.dart) |
| **05** | **Persistent Worker Isolate** | [Module 05 (EN)](docs/05-persistent-worker/README.md) | [الوحدة 05 (مصري)](docs/05-persistent-worker/README.ar.md) | [`examples/05_persistent_worker/`](examples/05_persistent_worker/) | [التمرين](exercises/05_persistent_worker/square_worker_exercise.dart) · [الحل](solutions/05_persistent_worker/square_worker_solution.dart) |

---

## الفولدرات جوه الريبو متقسمة إزاي؟

```text
dart-engineering-lab/
├── README.md                    # الصفحة الرئيسية بالإنجليزي
├── README.ar.md                 # الصفحة الرئيسية بالمصري
├── ROADMAP.md                   # خطة الدروس والمواضيع اللي جاية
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

### كل اللي محتاجه
- Dart SDK (`^3.11.5`)

### تنزل المكتبات وتطمن إن كله سليم

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

### تشغّل كل مثال بإيدك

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

افتح [PROGRESS.md](PROGRESS.md) — كل حاجة هناك بصراحة تامة: اللي اتذاكر نظري لوحده، اللي اتجرب عملي لوحده، ومراجعتك الشخصية لوحدها.

---

## المصادر الرسمية

- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Diagrams (Mermaid)](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)
