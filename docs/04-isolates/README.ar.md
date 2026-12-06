**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← السابق: الوحدة 03](../03-completer/README.ar.md) | [الصفحة الرئيسية](../../README.ar.md) | [التالي: الوحدة 05 ←](../05-persistent-worker/README.ar.md)

# الوحدة 04 — العزلة والتوازي الحقيقي (Isolates)

## 1. أهداف التعلم (Learning Objectives)
بعد ما تخلص الوحدة دي هتكون قادر على:
- تشرح يعني إيه **Isolate** وليه كل Isolate ليه ذاكرة منفصلة (Private Heap) و Event Loop خاص بيه.
- تفرّق بوضوح بين الـ **Concurrency** (تنظيم الشغل على Isolate واحد) والـ **Parallelism** (شغل متوازي فعلي على كذا Core).
- تنقل الشغل التقيل على الـ CPU باستخدام `Isolate.run` وتفهم دور `compute` في Flutter.
- تثبت عملياً إن تعديل متغير أو `List` جوه Isolate تاني مش بيغير النسخة الأصلية في الـ Main Isolate.
- تبني تواصل أحادي وثنائي الاتجاه باستخدام `Isolate.spawn` و `ReceivePort` و `SendPort`.
- توضّح الفروق بين تشغيل الـ Isolates على الموبايل/الديسكتوب (Native) مقابل الويب (Web)، وامتى تستخدمهم وامتى لأ.

## 2. المتطلبات السابقة (Prerequisites)
- [الوحدة 01 — حلقة الأحداث (Event Loop)](../01-event-loop/README.ar.md)
- [الوحدة 02 — الـ Futures و `async` / `await`](../02-async-await/README.ar.md)
- [الوحدة 03 — أداة `Completer`](../03-completer/README.ar.md)

## 3. المصطلحات التقنية (Technical Terminology)
| المصطلح | الشرح البسيط |
| :--- | :--- |
| **Isolate** | وحدة تنفيذ مستقلة في Dart ليها الذاكرة الخاصة بيها (Heap) و Event Loop خاص بيها. |
| **Main Isolate** | الـ Isolate الرئيسي اللي بيبدأ منه `main()` وبيرسم واجهة Flutter كلها. |
| **Isolated Memory** | ذاكرة معزولة؛ مفيش Isolate يقدر يقرأ أو يعدل متغيرات Isolate تاني مباشرة. |
| **Concurrency vs. Parallelism** | الـ Concurrency تبديل الأدوار بذكاء على نواة واحدة (`async`/`await`)؛ الـ Parallelism تشغيل مهام مع بعض فعلياً على أنوية متعددة (Isolates). |
| **`Isolate.run`** | دالة عالية المستوى بتفتح Isolate مؤقت، تشغّل فيه دالة واحدة، ترجعلك `Future`، وتقفله لوحدها. |
| **`compute` (في Flutter)** | دالة مساعدة في Flutter بتستخدم Isolate في الخلفية على Native، لكن على الويب بترجع تشتغل على الـ Event Loop الرئيسي. |
| **`Isolate.spawn`** | الطريقة اليدوية لتشغيل Isolate جديد بدالة top-level أو static ومعاها أول رسالة. |
| **`ReceivePort` / `SendPort`** | صندوق البريد (`ReceivePort` وده عبارة عن `Stream`) وعنوان الإرسال (`SendPort`) اللي بنبعت عليهم الرسايل بين الـ Isolates. |

## 4. تشبيه من الحياة الواقعية (Real-Life Analogy)
تخيل **مطبخين منفصلين في شقتين قدام بعض**:
- كل مطبخ (**Isolate**) عنده **ثلاجته وأدواته لوحده (Private Memory Heap)** و**شيف واحد شغال فيه (Event Loop)**.
- مستحيل شيف في المطبخ الأول يمد إيده في حلة المطبخ التاني؛ عشان كده عمر ما اتنين هيتخانقوا على نفس الطبق أو يبوظوا الداتا (مفيش Race Conditions في الذاكرة ولا حاجة للـ Locks).
- طب بيتكلموا إزاي؟ بيبعتوا لبعض **صناديق دليفري مقفولة (`SendPort` ← `ReceivePort`)**. لو المطبخ التاني عدّل الساندوتش اللي وصله في الصندوق، العيش الأصلي اللي في المطبخ الأول بيفضل زي ما هو.

## 5. الشرح للمبتدئين (Beginner Explanation)
في لغات زي Java و Kotlin الـ Threads بتشارك نفس الذاكرة، وده بيسبب كوارث وتعارضات لو مفيش Locks مظبوطة. Dart اختارت حل أأمن بكتير: **Isolates**.

- كل تطبيق بيبدأ جوه الـ **Main Isolate**.
- كل Isolate عنده **ذاكرته الخاصة** و**Event Loop خاص بيه**.
- لو عايز تعد أعداد أولية لحد 300,000 أو تفك ملف JSON ضخم، استخدام `async`/`await` لوحده مش هيعمل Parallelism وهيجمد الشاشة!
- لما تنقل الشغل ده جوه **`Isolate.run(...)`**، بيشتغل على Isolate تاني بالتوازي، ويفضل الـ Main Isolate فاضي يرسم الفريمات بـ 60 أو 120 FPS بسلاسة.

## 6. تتبع التنفيذ خطوة بخطوة (Step-by-Step Execution)
امشِ مع [`ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart):
1. الـ `mainList` بتتعمل في الـ Main Isolate وقيمتها `[1, 2, 3]`.
2. بننادي `await Isolate.run(() { mainList.add(99); return mainList; })`.
3. Dart بتبعت نسخة من `mainList` للـ Isolate الجديد.
4. الـ Isolate الجديد يزود `99` على **نسخته هو** ويرجع `[1, 2, 3, 99]`.
5. الـ Main بيستلم `[1, 2, 3, 99]`، بينما `mainList` الأصلية في الـ Main **لسه `[1, 2, 3]` متغيرتش**!
6. وفي الجزء التاني، تايمر كل 8ms في الـ Main يفضل يضرب عادي جداً وميوقفش أثناء ما `Isolate.run` بيحسب الأعداد الأولية في الخلفية!

## 7. السلوك الداخلي في وقت التشغيل (Internal Technical Behavior)
- **ضمانات اللغة مقابل تفاصيل الـ Runtime:**
  - **ضمان اللغة:** الـ Isolates عمرها ما تشارك كائنات متغيرة (Mutable Objects)؛ التواصل بيتم حصراً بتمرير الرسايل (`SendPort` / `ReceivePort`)، وكل Isolate ليه نسخه المنفصلة من المتغيرات الـ `static` والـ globals.
  - **تفاصيل الـ Runtime:** على Dart VM، الـ VM بيدير Thread Pool تحت الغطاء للـ Isolates. والرسايل في الأصل بتتنسخ (Copied)، لكن الـ VM ممكن يسرّع نقل البيانات الثابتة أو عند الخروج (`Isolate.exit()` / `TransferableTypedData`) من غير نسخ تقيل — ودي تحسينات خاصة بالـ VM مش معناها أبداً إن الذاكرة بقت مشتركة.
- **ليه `ReceivePort` المفتوح بيمنع البرنامج يقفل؟**
  - طول ما فيه `ReceivePort` مفتوح على أي Isolate، Dart بتعتبر إن فيه رسائل ممكن تيجي فبتخلي الـ Isolate صاحي. لازم دايماً تقفل الـ `ReceivePort` بـ `.close()` لما تخلص.

## 8. الشرح المتوسط والمتقدم (Intermediate & Advanced Explanations)
### التواصل أحادي الاتجاه وثنائي الاتجاه بـ `Isolate.spawn`
`Isolate.run` ممتازة لمهمة واحدة وخلاص، إنما `Isolate.spawn` بتوريك الآلية الحقيقية بالـ Ports:
- **أحادي الاتجاه (Worker → Main):** الـ Main يعمل `ReceivePort()`، يبعت `port.sendPort` جوه `Isolate.spawn(_worker, port.sendPort)`، يستنى `await port.first`، ويقفل الـ `port.close()`.
- **ثنائي الاتجاه (Main ↔ Worker):** الـ Main يبعت `mainPort.sendPort` وقت الـ `spawn`. جوه `_worker`، العامل يعمل `workerPort = ReceivePort()` خاص بيه، ويبعت `workerPort.sendPort` للـ Main! كده الطرفين معاهم عناوين بعض ويقدروا يبعتوا رايح جاي.
- **شرط الدالة:** لازم دالة البداية في `Isolate.spawn` تكون top-level أو `static` (والرسايل تكون قابلة للإرسال — مينفعش تبعت UI Widget أو Socket أو `ReceivePort` نفسه!).

### تكلفة الإنشاء والتواصل (Overhead)
فتح Isolate جديد بياخد وقت وميموري، وبعت بيانات ضخمة بين الـ Isolates بياخد وقت نسخ/تجهيز. يعني لو بعتّ عملية جمع بسيطة زي `1 + 1` جوه `Isolate.run` هتكون **أبطأ** من حسابها مباشرة على الـ Main!

## 9. الرسوم التوضيحية والخط الزمني (Mermaid Diagrams & Timelines)

```mermaid
flowchart LR
    subgraph MainIsolate["Main Isolate (ذاكرة مستقلة)"]
        MR["mainReceivePort"]
        WSP["workerSendPort (عنوان العامل)"]
    end
    subgraph WorkerIsolate["Worker Isolate (ذاكرة مستقلة)"]
        WR["workerReceivePort"]
        MSP["mainSendPort (عنوان الرئيسي)"]
    end

    WSP -- "إرسال الطلبات" --> WR
    MSP -- "إرجاع الردود" --> MR
```

```mermaid
sequenceDiagram
    participant Main as Main Isolate
    participant Worker as Worker Isolate

    Main->>Main: فتح mainPort (ReceivePort)
    Main->>Worker: Isolate.spawn(_twoWayWorker, mainPort.sendPort)
    Worker->>Worker: فتح workerPort (ReceivePort)
    Worker-->>Main: mainSendPort.send(workerPort.sendPort)
    Main->>Worker: workerSendPort.send(7)
    Worker-->>Main: mainSendPort.send(70)
    Main->>Worker: workerSendPort.send('stop')
    Worker->>Worker: workerPort.close() وإنهاء العامل
    Main->>Main: mainPort.close()
```

## 10. أمثلة صغيرة قابلة للتشغيل (Small Runnable Examples)
- **المثال 01:** [`examples/04_isolates/ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) — إثبات الذاكرة المعزولة والتوازي الحقيقي بـ `Isolate.run`.
- **المثال 02:** [`examples/04_isolates/ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart) — التواصل أحادي وثنائي الاتجاه بـ `Isolate.spawn` وقفل الـ Ports.

## 11. مثال عملي كامل (Complete Practical Example)
من ملف [`examples/04_isolates/ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart):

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

## 12. المخرجات المتوقعة (Expected Output)
عند تشغيل [`ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart):

```text
Part 1 (one-way): One-way ping from worker!
Part 2 (two-way): worker returned 70
Ports closed cleanly.
```

وعند تشغيل [`ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) (عدد الـ ticks تقريبي حسب الجهاز):

```text
Main before Isolate.run: mainList = [1, 2, 3]
Worker returned modified copy: [1, 2, 3, 99]
Main after Isolate.run:  mainList = [1, 2, 3] (unchanged!)
Isolate.run counted 25997 primes while Main delivered 3 ~8ms ticks.
```

## 13. استخدامات حقيقية في Flutter (Real-World Flutter Use Cases)
- **فك JSON أو CSV ضخم:** نقل `jsonDecode` وتحويل الموديلات لملف عدة ميجابايت عن طريق `Isolate.run` أو `compute`.
- **ضغط الصور وتعديلها:** تصغير صور المستخدم أو حساب Hash لملف كبير قبل الرفع من غير ما السكرول يقطع.
- **التشفير وفك التشفير:** أي حسابات تشفير تقيلة عشان متعديش الـ frame budget.

## 14. متى تستخدمه ومتى لا تستخدمه (When to Use & When Not to Use)
- **استخدم Isolate لما:** يكون عندك شغل **CPU-bound** تقيل ممكن يعدي `16.67 ms` (60 Hz) أو `8.33 ms` (120 Hz).
- **ممنوع تستخدم Isolate لما:** يكون الشغل **I/O-bound** (زي طلب HTTP عادي أو قراءة قيمة بسيطة من SharedPreferences — هنا `async`/`await` أسرع وأنضف)، أو عملية صغيرة جداً بتاخد أقل من 1ms لأن تكلفة فتح Isolate ونقل الداتا هتكون أكبر من الشغل نفسه!

## 15. أخطاء ومفاهيم شائعة (Common Mistakes & Misconceptions)
1. **افتراض إن تعديل Singleton زي `AuthCache.token` جوه `Isolate.run` هيسمّع في الـ Main:** كل Isolate ليه نسخة `static` خاصة بيه.
2. **نسيان `port.close()`:** بيخلي البرنامج والاختبارات يعلقوا وميقفلوش.
3. **استخدام `receivePort.first` وبعدين `.listen(...)` على نفس الـ Port:** `ReceivePort` نوعه single-subscription stream؛ لو عايز تقرأ كذا رسالة استخدم `StreamIterator` أو `.listen(...)`.
4. **افتراض إن `Isolate.run` شغال عادي على Flutter Web:** لأ، `dart:isolate` مش مدعوم على المتصفح!

## 16. اعتبارات الأداء (Performance Considerations)
- **تكلفة الـ Spawn:** `Isolate.run` بيفتح Isolate ويقفله في كل نداء — ممتاز لمهمة تقيلة متفرقة، لكن بطيء لو بتنادي مهام سريعة 50 مرة في الثانية (وده سبب وجود الوحدة 05: Persistent Worker Isolate).
- **تكلفة نقل الداتا:** بعت كائنات ضخمة بين الـ Isolates بياخد وقت نسخ؛ ابعت بس البيانات اللي محتاجها فعلاً.

## 17. القيود الخاصة بالمنصات (Platform-Specific Limitations)
- **منصات Native (Android, iOS, Desktop):** دعم كامل للـ `dart:isolate` (`Isolate.run` و `Isolate.spawn` و `ReceivePort` و `SendPort`). لكن خلي بالك في Flutter إن الـ Worker Isolate مينفعش يكلم `dart:ui` مباشرة أو يقرأ `rootBundle` / Plugins من غير تمرير البيانات أو استخدام `BackgroundIsolateBinaryMessenger`.
- **منصة الويب (Web / JS / Wasm):** مكتبة `dart:isolate` **غير مدعومة** على الويب (بترمي `UnsupportedError`). دالة **`compute()`** في Flutter بتعوض ده بإنها تشغّل الشغل في Isolate على Native، لكن على الويب بترجع تشغله على الـ Event Loop الرئيسي من غير توازي حقيقي (وللتوازي الفعلي على المتصفح بتحتاج Web Workers).

## 18. أفضل الممارسات (Best Practices)
- استخدم `Isolate.run` للمهام الثقيلة الفردية لأنها بتتكفل بالفتح والخطأ والقفل لوحدها.
- دايماً اربط أي `ReceivePort` بـ `port.close()` (أو `addTearDown(port.close)` في الاختبارات).
- خلي الرسائل بين الـ Isolates بسيطة وصغيرة وقابلة للإرسال (Primitives، Lists، Maps، `SendPort`).

## 19. أسئلة إنترفيو بالإجابات النموذجية (Interview Questions)

### س1: إيه اللي بيحصل لو عدلت `List` أو متغير `static` جوه `Isolate.run`؟
- **الإجابة النموذجية:** التعديل بيحصل في ذاكرة الـ Isolate العامل بس. لأن كل Isolate عنده Heap خاص بيه ومفيش ذاكرة مشتركة، النسخة الأصلية والمتغيرات الـ `static` في الـ Main Isolate بتفضل زي ما هي إلا لو الـ Worker رجّع القيمة الجديدة والـ Main استلمها.
- **إجابة غلط شائعة وليه غلط:** *"الـ Singleton والـ static مشتركين في التطبيق كله."* ← غلط؛ كل Isolate بيبدأ بحالة `static` منفصلة تماماً.

### س2: ليه ساعات برنامج فيه `Isolate.spawn` بيفضل شغال ومبيقفلش حتى بعد ما خلص حساباته؟
- **الإجابة النموذجية:** وجود أي `ReceivePort` مفتوح بيخلي الـ Event Loop بتاع الـ Isolate صاحي ومستني رسائل جديدة. لو الـ Main أو العامل نسوا ينادوا `port.close()` (أو يقفلوا الـ subscription)، البرنامج أو الـ test هيفضل معلق للأبد.
- **إجابة غلط شائعة وليه غلط:** *"أول ما العامل يبعت الرد، Dart بتقفل كل الـ Ports وتموته أوتوماتيك."* ← غلط؛ الـ `ReceivePort` بيفضل مفتوح لحد ما يتقفل صراحةً.

### س3: إيه الفرق بين سلوك `compute()` في Flutter على الموبايل مقابل الويب؟
- **الإجابة النموذجية:** على الموبايل والديسكتوب (Native VM)، `compute()` بتفتح Isolate في الخلفية (زي `Isolate.run`). إنما على الويب لأن `dart:isolate` مش مدعوم، `compute()` بتشغّل الدالة على الـ Main Event Loop من غير توازي.
- **إجابة غلط شائعة وليه غلط:** *"`compute()` بتحوّل الكود أوتوماتيك لـ Web Workers على Flutter Web."* ← غلط؛ من غير إعداد خاص أو حزم Web Workers، `compute()` على الويب بترجع تشتغل على الـ Main loop.

## 20. تمارين عملية وحلول منفصلة (Practical Exercises & Solutions)
- **التمرين:** [`exercises/04_isolates/offload_primes_exercise.dart`](../../exercises/04_isolates/offload_primes_exercise.dart)
- **الحل:** [`solutions/04_isolates/offload_primes_solution.dart`](../../solutions/04_isolates/offload_primes_solution.dart)
- **الاختبارات الآلية:** [`test/module_04_isolates_test.dart`](../../test/module_04_isolates_test.dart)

## 21. أهم النقاط المستخلصة (Key Takeaways)
- الـ Concurrency (`async`/`await`) على Isolate واحد؛ الـ Parallelism (Isolates) على أنوية متعددة.
- الذاكرة معزولة تماماً بين الـ Isolates والتواصل بالرسائل فقط.
- استخدم `Isolate.run` (أو `compute`) للـ CPU-bound التقيل، وتجنبه في الـ I/O العادي والمهام الصغيرة جداً.
- دايماً اقفل الـ `ReceivePort` لما تخلص.

## 22. المراجع الرسمية (Official References)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)

