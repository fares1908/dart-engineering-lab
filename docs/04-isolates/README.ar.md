**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← اللي قبله: الدرس 03](../03-completer/README.ar.md) | [الرئيسية](../../README.ar.md) | [اللي بعده: الدرس 05 ←](../05-persistent-worker/README.ar.md)

# الدرس 04 — العزلة والتوازي الحقيقي (Isolates)

## 1. هتتعلم إيه هنا؟ (Learning Objectives)
بعد ما تخلص الدرس ده هتفهم:
- يعني إيه **Isolate** وليه كل واحد ليه ذاكرته لوحده (Private Heap) و Event Loop لوحده.
- الفرق بين **Concurrency** (شيف بينظم كذا طلب في مطبخ واحد) و **Parallelism** (مطبخين شغالين في نفس الثانية).
- إزاي تشيل طحن البروسيسور عن الشاشة باستخدام `Isolate.run` و `compute` في Flutter.
- إثبات عملي إن لو عدّلت `List` أو متغير جوه Isolate تاني، الأصل اللي في الـ Main مبيتحركش من مكانه.
- إزاي تبعت وتستقبل رسايل بإيدك عن طريق `Isolate.spawn` و `ReceivePort` و `SendPort`.
- الفرق بين الموبايل/الكمبيوتر (Native) والويب (Web)، وامتى تفتح Isolate وامتى تبقى خسارة وقت.

## 2. محتاج تبقى عارف إيه الأول؟ (Prerequisites)
- [الدرس 01 — الـ Event Loop وإزاي Dart بترتّب الكود](../01-event-loop/README.ar.md)
- [الدرس 02 — الـ Futures و `async` / `await` وليه الشاشة بتقطّع](../02-async-await/README.ar.md)
- [الدرس 03 — الـ `Completer` والتحكم اليدوي في الـ `Future`](../03-completer/README.ar.md)

## 3. المصطلحات المهمة (Technical Terminology)
| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **Isolate** | أوضة مقفولة شغالة لوحدها؛ ليها ذاكرتها و Event Loop خاص بيها، ومحدش يقدر يمد إيده في حاجة التاني. |
| **Main Isolate** | الأوضة الرئيسية اللي بتبدأ فيها `main()` واللي بترسم شاشة Flutter كلها. |
| **Isolated Memory** | كل Isolate شايف ذاكرته بس؛ مفيش متغيرات مشتركة بتتعدل من اتنين في نفس اللحظة. |
| **Concurrency vs. Parallelism** | **Concurrency**: شيف واحد بيبدل بين كذا حاجة (`async`/`await`). **Parallelism**: كذا شيف بيطبخوا في نفس الثانية على كذا Core (Isolates). |
| **`Isolate.run`** | أسهل طريقة تفتح بيها Isolate جديد يعمل مهمة واحدة، يرجّع `Future` بالنتيجة، ويقفل ويمشي لوحده. |
| **`compute` (في Flutter)** | دالة جاهزة في Flutter بتشتغل كـ `Isolate.run` على الموبايل، لكن على الويب بتشغلها على الـ Main وخلاص. |
| **`Isolate.spawn`** | الطريقة اليدوية لما تحب تفتح Isolate وتبعتله رسايل وتتحكم فيه بإيدك. |
| **`ReceivePort` / `SendPort`** | صندوق البريد اللي بتستقبل عليه (`ReceivePort`) والعنوان اللي بتبعت عليه (`SendPort`). |

## 4. تشبيه بسيط يقرب الفكرة (Real-Life Analogy)
تخيل **فرعين لمطعم، واحد في المهندسين وواحد في المعادي**:
- كل فرع (**Isolate**) ليه **ثلاجته وأدواته لوحده (Private Memory)** و**شيف واحد شغال فيه (Event Loop)**.
- مستحيل شيف في المهندسين يمد إيده في ثلاجة المعادي؛ عشان كده عمر ما اتنين شيفات هيتخانقوا على نفس الحلة ويبوظوا الداتا (مفيش Data Races ولا مشاكل Locks زي Threads اللغات التانية).
- طب لو عايزين يتعاملوا مع بعض؟ يبعتوا **صندوق دليفري مقفول (`SendPort` ← `ReceivePort`)**. ولو فرع المهندسين غير حاجة في الساندوتش جوه الصندوق اللي وصله، الساندوتش الأصلي في المعادي لسه زي ما هو.

**توقّع قبل ما تكمّل.** عندك ليستة `[1, 2, 3]` في الـmain isolate. جوّه `Isolate.run` زوّدت عليها `99` ورجّعتها. لو طبعت الليستة الأصلية واللي راجعة، كل واحدة فيها إيه؟

<details>
<summary>شوف الإجابة</summary>

الأصلية فيها `[1, 2, 3]`، والراجعة فيها `[1, 2, 3, 99]`. التعديل حصل على النسخة اللي جوّه العامل.

</details>

## 5. الفكرة من الصفر (Beginner Explanation)
في لغات تانية زي Java و Kotlin، الـ Threads كلها قاعدة في نفس الأوضة وبتمد إيديها في نفس المتغيرات؛ ولو مخدتش بالك بيحصل مشاكل. Dart اختارت حل تاني: **كل عامل في أوضة مقفولة لوحده — Isolate**.

- أي تطبيق بيبدأ في أوضة الـ **Main Isolate**.
- لو حطيت طحن حسابات (زي عدّ أعداد أولية لحد 300,000 أو فك JSON بحجم كبير) في الـ Main Isolate، حتى لو كاتب `async`، الشاشة هتتجمّد وتقطّع عشان كله في أوضة واحدة.
- الحل؟ تنده **`Isolate.run(...)`**. ده بيفتح أوضة تانية (غالباً على Core تاني في البروسيسور)، يحسب الحسابات التقيلة في هدوء، ويسيب الـ Main Isolate فاضي يرسم الأنيميشن والسكرول بـ 60 أو 120 FPS من غير تقطيع.

## 6. الكود شغال إزاي خطوة بخطوة (Step-by-Step Execution)
افتح [`ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) وامشِ معاه:
1. الـ Main عنده ليستة `mainList = [1, 2, 3]`.
2. بينادي `await Isolate.run(() { mainList.add(99); return mainList; });`.
3. Dart بتبعت **نسخة** من `mainList` للأوضة الجديدة.
4. الأوضة الجديدة تزود `99` على نسختها فتبقى `[1, 2, 3, 99]` وترجعها.
5. الـ Main يستلم `[1, 2, 3, 99]`، بس لما يطبع `mainList` الأصلية اللي عنده يلاقيها **لسه `[1, 2, 3]` زي ما هي**.
6. وبعدها تايمر كل 8ms في الـ Main يفضل يضرب عادي جداً من غير ما يقف لحظة أثناء ما `Isolate.run` بتعد الأعداد الأولية لحد 300,000.

## 7. إيه اللي بيحصل جوه Dart؟ (Internal Technical Behavior)
- **المضمون في اللغة قصاد تفاصيل الـ Runtime:**
  - **مضمون في Dart:** مستحيل اتنين Isolates يشاركوا كائنات متغيرة؛ الكلام كله بالرسايل بس، وكل Isolate عنده نسخه الخاصة من الـ `static` والـ globals.
  - **تفاصيل الـ VM:** في الـ Dart VM، الـ Isolates شغالة على Threads بيديرها الـ VM. في العادي الرسايل بتتنسخ، بس الـ VM عنده طرق لتسريع نقل البيانات الثابتة أو عند الخروج (`Isolate.exit()` أو `TransferableTypedData`) عشان ميضيعش وقت في النسخ — وده تحسين جوه الـ VM مش معناه أبداً إن الذاكرة بقت مشتركة.
- **خد بالك من `ReceivePort`:**
  - طول ما في `ReceivePort` مفتوح جوه أي Isolate، الـ Isolate بيفضل صاحي مستني رسايل! لو نسيت `port.close()`، البرنامج أو الـ Test هيفضل متعلق ومش هيقفل.

## 8. تفاصيل أعمق شوية (Intermediate & Advanced)
### تبعت في اتجاه واحد واتجاهين بـ `Isolate.spawn`
`Isolate.run` ممتازة لمهمة واحدة وخلاص، إنما لو عايز تبعت رايح جاي بإيدك بتستخدم `Isolate.spawn`:
- **اتجاه واحد (Worker ← Main):** الـ Main يفتح `ReceivePort()` ويبعت `port.sendPort` جوه `Isolate.spawn(_worker, port.sendPort)`، يستنى `await port.first`، ويقفل بـ `port.close()`.
- **اتجاهين (Main ↔ Worker):** الـ Main يبعت `mainPort.sendPort` وقت الـ `spawn`. العامل جوه يفتح `workerPort = ReceivePort()` بتاعه، ويبعت عنوانه (`workerPort.sendPort`) للـ Main! كده الطرفين معاهم عناوين بعض.
- **شرط مهم:** الدالة اللي هتبدأ بيها `Isolate.spawn` لازم تكون بره الكلاسات (`top-level`) أو `static`، والرسايل تكون حاجات ينفع تتبعت (مينفعش تبعت `ReceivePort` أو `Socket` أو Widget).

### التمن اللي بتدفعه (Overhead)
فتح Isolate جديد بياخد وقت وميموري، ونقل داتا ضخمة بياخد وقت برضه. لو رميت `1 + 1` جوه `Isolate.run` هتكون **أبطأ** من لو عملتها على الـ Main علطول.

## 9. رسومات توضيحية (Mermaid Diagrams & Timelines)

```mermaid
flowchart LR
    subgraph MainIsolate["Main Isolate (ذاكرة لوحده)"]
        MR["mainReceivePort"]
        WSP["workerSendPort (عنوان العامل)"]
    end
    subgraph WorkerIsolate["Worker Isolate (ذاكرة لوحده)"]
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

## 10. أمثلة صغيرة تقدر تشغلها (Small Runnable Examples)
- **المثال 01:** [`examples/04_isolates/ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) — إثبات الذاكرة المعزولة وتشغيل `Isolate.run` بالتوازي.
- **المثال 02:** [`examples/04_isolates/ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart) — `Isolate.spawn` في اتجاه واحد واتجاهين وقفل الـ Ports.

## 11. مثال عملي كامل (Complete Practical Example)
من [`examples/04_isolates/ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart):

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

## 12. المخرجات المتوقعة وسببها (Expected Output)
لما تشغل [`ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart):

```text
Part 1 (one-way): One-way ping from worker!
Part 2 (two-way): worker returned 70
Ports closed cleanly.
```

ولما تشغل [`ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) (الـ ticks بتفرق حاجة بسيطة حسب الجهاز):

```text
Main before Isolate.run: mainList = [1, 2, 3]
Worker returned modified copy: [1, 2, 3, 99]
Main after Isolate.run:  mainList = [1, 2, 3] (unchanged!)
Isolate.run counted 25997 primes while Main delivered 3 ~8ms ticks.
```

## 13. بنشوف ده فين في مشاريع Flutter؟ (Real-World Flutter Use Cases)
- **فك JSON كبير جاي من الـ API:** تنقل `jsonDecode` وتحويل الموديلات لـ `Isolate.run` أو `compute` عشان الشاشة متجمدش.
- **ضغط الصور والملفات:** تصغير صورة أو حساب Hash لملف تقيل قبل ما ترفعه.
- **تشفير داتا ضخمة:** أي حسابات تشفير تقيلة في الخلفية.

## 14. امتى تستخدمه وامتى لأ؟ (When to Use & When Not to Use)
- **استخدم Isolates لما:** يكون عندك طحن CPU هيعدي `16.67 ms` (60 Hz) أو `8.33 ms` (120 Hz) ويقطّع الشاشة.
- **بلاش تستخدمها لما:** يكون الشغل **I/O-bound** (طلبات نت عادية أو قراءة بسيطة — `async`/`await` أحسن بكتير)، أو عملية تافهة بتاخد أقل من 1ms عشان وقت فتح الـ Isolate أكبر منها.

## 15. أشهر الغلطات (Common Mistakes & Misconceptions)
1. **تفتكر لو عدّلت Singleton زي `AuthCache.token` جوه `Isolate.run` هيسمّع في الـ Main:** لأ، كل Isolate ليه نسخة `static` لوحده.
2. **تنسى تنادي `port.close()`:** التطبيق أو الـ Test هيفضل متعلق للأبد.
3. **تنادي `receivePort.first` وبعدها `receivePort.listen(...)` على نفس الـ Port:** `ReceivePort` بيتقرأ مرة واحدة (single-subscription) — للرسايل الكتير استخدم `StreamIterator` أو `.listen(...)`.
4. **تفتكر إن `Isolate.run` شغال على Flutter Web:** لأ، `dart:isolate` مش مدعوم في المتصفح.

## 16. الأداء والسرعة (Performance Considerations)
- `Isolate.run` بتفتح Isolate وتقفله كل مرة — ممتاز لحاجة تقيلة كل فين وفين، بس لو بتبعت مهام كتير ورا بعض هيبقى تقيل (وده اللي هيحلّه الدرس الجاي: الدرس 05 — Persistent Worker Isolate).
- كل ما تبعت رسايل أصغر بين الـ Isolates كل ما يكون أسرع.

## 17. الفرق بين الموبايل والويب (Platform-Specific Limitations)
- **الموبايل والديسكتوب (Native VM):** `dart:isolate` شغالة بالكامل (`Isolate.run` و `Isolate.spawn` و `ReceivePort` و `SendPort`). بس خلي بالك في Flutter إن العامل اللي إنت فاتحه ميقدرش ينادي `dart:ui` مباشرة أو يقرأ `rootBundle` / Plugins من غير ما تبعتله الداتا أو تجهز `BackgroundIsolateBinaryMessenger`.
- **الويب (Flutter Web / JS / Wasm):** مكتبة `dart:isolate` **مش مدعومة أصلاً** على الويب وبترمي `UnsupportedError`. دالة **`compute()`** في Flutter بتتصرّف على قد المنصة: على الموبايل والكمبيوتر بتفتح Isolate فعلي في الخلفية، إنما على الويب بترجع تشغّل الدالة على الـ Main Event Loop عادي (يعني مفيش توازي فعلي على الويب بـ `compute()`, ولو عايز توازي في المتصفح لازم Web Workers).

## 18. نصايح لشغل نضيف (Best Practices)
- للمهام التقيلة الفردية، استخدم `Isolate.run` عشان بتنضّف وراها وتنقل الأخطاء لوحدها.
- دايماً اقفل أي `ReceivePort` تفتحه (أو استخدم `addTearDown(port.close)` في الاختبارات).
- ابعت بس داتا بسيطة وصغيرة بين الـ Isolates (أرقام، نصوص، Lists، Maps، أو `SendPort`).

## 19. أسئلة إنترفيو وإجاباتها (Interview Questions)

### س1: إيه اللي بيحصل لو عدّلت `List` أو متغير `static` جوه `Isolate.run`؟
- **الإجابة الصح:** "التعديل بيحصل في ذاكرة الـ Worker Isolate بس. عشان كل Isolate عنده Heap منفصل ومفيش ذاكرة مشتركة، الليستة الأصلية والـ `static` في الـ Main Isolate بيفضلوا زي ما هما إلا لو الـ Worker رجّع القيمة الجديدة وإحنا حدثناها."
- **غلط مشهور وليه غلط:** *"الـ Singleton والـ static مشتركين في التطبيق كله."* ← غلط، كل Isolate بياخد نسخة `static` منفصلة من الصفر.

### س2: ليه ساعات برنامج بيستخدم `Isolate.spawn` بيفضل واقف ومش بيخرج حتى بعد ما خلص شغله؟
- **الإجابة الصح:** "لأن أي `ReceivePort` مفتوح بيخلي الـ Event Loop بتاع الـ Isolate صاحي مستني رسايل جديدة. لو الـ Main أو العامل نسوا ينادوا `port.close()`، البرنامج أو الـ test هيفضل متعلق ومش هيقفل."
- **غلط مشهور وليه غلط:** *"أول ما العامل يبعت الرد، Dart بتقفل كل الـ Ports وتموت الـ Isolate لوحدها."* ← غلط، لازم إنت تقفل الـ Port أو تقتل الـ Isolate.

### س3: إيه الفرق بين `compute()` في Flutter على الموبايل وعلى الويب؟
- **الإجابة الصح:** "على الموبايل والكمبيوتر (Native)، `compute()` بتشغل الدالة في Isolate تاني في الخلفية زي `Isolate.run`. إنما على الويب لأن `dart:isolate` مش مدعومة، `compute()` بترجع تشغل الدالة على الـ Main Event Loop من غير توازي."
- **غلط مشهور وليه غلط:** *"`compute()` بتشغّل Web Workers لوحدها على الويب عشان تعمل توازي."* ← غلط، على الويب هي بترجع تشغلها على نفس الـ loop الرئيسي.

## 20. تمرين تحله بإيدك (والحل منفصل) (Practical Exercises & Solutions)
- **التمرين:** [`exercises/04_isolates/offload_primes_exercise.dart`](../../exercises/04_isolates/offload_primes_exercise.dart)
- **الحل:** [`solutions/04_isolates/offload_primes_solution.dart`](../../solutions/04_isolates/offload_primes_solution.dart)
- **الاختبارات:** [`test/module_04_isolates_test.dart`](../../test/module_04_isolates_test.dart)

## 21. الخلاصة السريعة (Key Takeaways)
- الـ Concurrency (`async`/`await`) على أوضة واحدة؛ الـ Parallelism (Isolates) في أوض مختلفة بالتوازي.
- الذاكرة معزولة تماماً، والتواصل بالرسايل بس.
- استخدم `Isolate.run` (أو `compute`) للشغل التقيل، وابعد عنها في الـ I/O العادي والمهام الصغيرة.
- دايماً اقفل الـ `ReceivePort` بعد ما تخلص.

## 22. المصادر الرسمية (Official References)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
