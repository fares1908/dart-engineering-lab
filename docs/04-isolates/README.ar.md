**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← اللي قبله: الوحدة 03](../03-completer/README.ar.md) | [الصفحة الرئيسية](../../README.ar.md) | [اللي بعده: الوحدة 05 ←](../05-persistent-worker/README.ar.md)

# الوحدة 04 — العزلة والتوازي الحقيقي (Isolates)

## 1. هتطلع بإيه من الدرس ده؟ (Learning Objectives)
بعد ما تخلص الدرس ده، هتفهم بإيدك وبوضوح:
- يعني إيه **Isolate** وليه كل واحد ليه ذاكرة لوحده (Private Heap) و Event Loop لوحده.
- الفرق الحقيقي بين الـ **Concurrency** (تبديل الأدوار على نفس المطبخ) والـ **Parallelism** (شغل فعلي في مطبخين في نفس اللحظة).
- إزاي تنقل الحسابات التقيلة بره الشاشة باستخدام `Isolate.run` و `compute` في Flutter.
- إثبات عملي إن لو عدّلت `List` أو متغير جوه `Isolate` تاني، النسخة الأصلية اللي في الـ Main مبتتلمسش.
- إزاي تبني تواصل يدوي بين الـ Isolates بـ `Isolate.spawn` و `ReceivePort` و `SendPort` في اتجاه واحد وفي اتجاهين.
- الفرق بين تشغيل الـ Isolates على الموبايل والكمبيوتر (Native) مقابل المتصفح (Web)، وامتى تستخدمها وامتى تبقى خسارة في الأداء.

## 2. محتاج تكون عارف إيه قبل ما تبدأ؟ (Prerequisites)
- [الوحدة 01 — المايسترو اللي بينظم الكود: الـ Event Loop](../01-event-loop/README.ar.md)
- [الوحدة 02 — الـ Futures و `async` / `await` وميزانية الفريم](../02-async-await/README.ar.md)
- [الوحدة 03 — الـ `Completer`](../03-completer/README.ar.md)

## 3. المصطلحات اللي هتقابلك في الطريق (Technical Terminology)
| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **Isolate** | أوضة مقفولة شغالة لوحدها تماماً؛ ليها ذاكرتها الخاصة و Event Loop خاص بيها ومبتشاركش متغيرات مع غيرها. |
| **Main Isolate** | الأوضة الأساسية اللي بتبدأ فيها `main()` واللي بترسم شاشة Flutter كلها. |
| **Isolated Memory** | كل Isolate شايف ذاكرته بس؛ لو عدّلت متغير أو Singleton هنا مبيسمّعش في التاني. |
| **Concurrency vs. Parallelism** | **Concurrency**: شيف واحد بينظم كذا طلب بذكاء (`async`/`await`). **Parallelism**: كذا شيف بيطبخوا في نفس الثانية على أنوية مختلفة (Isolates). |
| **`Isolate.run`** | أسهل طريقة تفتح بيها Isolate يعمل مهمة واحدة تقيلة، يرجعلك `Future` بالنتيجة، ويقفل نفسه أوتوماتيك. |
| **`compute` (في Flutter)** | دالة جاهزة في Flutter بتعمل شغل `Isolate.run` على الموبايل والكمبيوتر، لكن على الويب بتشغلها على الـ Main loop وخلاص. |
| **`Isolate.spawn`** | الطريقة اليدوية لو عايز تفتح Isolate وتتحكم فيه بنفسك وتبعتله رسايل. |
| **`ReceivePort` / `SendPort`** | صندوق البريد اللي بتستلم عليه الرسايل (`ReceivePort`) وعنوان الإرسال اللي بتبعت عليه (`SendPort`). |

## 4. تشبيه من حياتنا اليومية (Real-Life Analogy)
تخيل **فرعين لمطعم، كل فرع في عمارة لوحده**:
- كل فرع (**Isolate**) عنده **ثلاجته وأطباقه لوحده (Private Memory)** و**شيف واحد شغال فيه (Event Loop)**.
- مستحيل شيف في فرع المهندسين يمد إيده في ثلاجة فرع المعادي! عشان كده عمر ما اتنين شيفات هيمسكوا نفس الحلة ويبوظوا الأكل في نفس الثانية (مفيش Data Races ولا وجع دماغ بتاع Locks في Threads اللغات التانية).
- طب لو فرع المعادي عايز يساعد فرع المهندسين؟ يبعتله **صندوق دليفري مقفول (`SendPort` ← `ReceivePort`)**! ولو فرع المهندسين غيّر حاجة في الأكل جوه الصندوق اللي وصله، الصندوق الأصلي في المعادي لسه زي ما هو!

## 5. شرح من الصفر للمبتدئين (Beginner Explanation)
في لغات زي Java و Kotlin الـ Threads بتشارك نفس الذاكرة؛ وده ساعات بيعمل مشاكل كوارث لما اتنين Threads يعدلوا نفس المتغير مع بعض. Dart قالتلك: **"لأ، كل عامل في أوضته لوحده — Isolate"**.

- تطبيقك دايماً بيبدأ جوه **Main Isolate**.
- لو حطيت حسابات تقيلة (زي تعد الأعداد الأولية لحد 300,000 أو تفك JSON عملاق) على الـ Main Isolate، حتى لو كتبت `async`، الشاشة هتقف وتقطّع لأنهم على نفس الـ Isolate!
- الحل؟ تنده **`Isolate.run(...)`**! ده بيفتح أوضة تانية (على Core تاني من البروسيسور غالباً)، يعمل الحسابات التقيلة في هدوء، ويسيب الـ Main Isolate فاضي يرسم الأنيميشن والسكرول بـ 60 أو 120 FPS زي الفل.

## 6. الكود بيمشي إزاي سطر بسطر؟ (Step-by-Step Execution)
شوف [`ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) وامشِ معاه:
1. الـ Main عنده ليستة `mainList = [1, 2, 3]`.
2. بينادي `await Isolate.run(() { mainList.add(99); return mainList; });`.
3. Dart بتاخد **نسخة** من `mainList` وتبعتها للـ Isolate الجديد.
4. الـ Isolate الجديد يضيف `99` على نسخته هو فتبقى `[1, 2, 3, 99]` ويرجعها.
5. الـ Main يستلم `[1, 2, 3, 99]`، لكن لما يطبع `mainList` الأصلية اللي عنده يلاقيها **لسه `[1, 2, 3]` متغيرتش**!
6. وبعدها تايمر كل 8ms في الـ Main يفضل يشتغل بسلاسة وميوقفش ثانية واحدة أثناء ما `Isolate.run` شغال في حساب الأعداد الأولية لحد 300,000!

## 7. إيه اللي بيحصل جوه Dart تحت الكبوت؟ (Internal Technical Behavior)
- **ضمان اللغة قصاد تفاصيل الـ Runtime:**
  - **ضمان اللغة:** الـ Isolates عمرها ما تشارك كائنات متغيرة بينها وبين بعض؛ كل التواصل بيكون بتمرير الرسايل بس، وكل Isolate عنده نسخه الخاصة من المتغيرات الـ `static` والـ globals.
  - **تفاصيل الـ Runtime:** على الـ Dart VM، الـ Isolates بتشتغل على Threads بيديرها الـ VM. في الأساس الرسايل بتتنسخ بين الـ Isolates، بس الـ VM عنده تحسينات ذكية لبعض الحاجات الثابتة أو عند الخروج (`Isolate.exit()` أو `TransferableTypedData`) عشان متنسخش ميجابايتس كتير على الفاضي — لكن ده تحسين سرعة في الـ VM ومش معناه إن الذاكرة بقت مشتركة.
- **حاجة مهمة عن `ReceivePort`:**
  - أي Isolate عنده `ReceivePort` مفتوح بيفضل صاحي ومستني رسايل! لو نسيت تنادي `port.close()`، البرنامج أو الـ test بتاعك هيفضل متعلق ومش هيقفل.

## 8. كلام أعمق شوية للمستوى المتوسط والمتقدم (Intermediate & Advanced)
### التواصل في اتجاه واحد واتجاهين بـ `Isolate.spawn`
`Isolate.run` مريحة لمهمة واحدة وخلاص، بس لو عايز تفهم الـ Ports أو تفتح تواصل رايح جاي، بنستخدم `Isolate.spawn`:
- **اتجاه واحد (Worker ← Main):** الـ Main يفتح `ReceivePort()` ويبعت `port.sendPort` جوه `Isolate.spawn(_worker, port.sendPort)`، يستنى `await port.first`، ويقفله بـ `port.close()`.
- **اتجاهين (Main ↔ Worker):** الـ Main يبعت `mainPort.sendPort` وقت الـ `spawn`. الـ Worker جوه يفتح `workerPort = ReceivePort()` بتاعه، ويبعت عنوانه (`workerPort.sendPort`) للـ Main! كده كل واحد معاه عنوان التاني يبعتله عليه.
- **شرط مهم:** الدالة اللي بتبعتها لـ `Isolate.spawn` لازم تكون top-level (بره الكلاسات) أو `static`، والرسايل تكون حاجات ينفع تتبعت (مينفعش تبعت `ReceivePort` أو `Socket` أو Widget!).

### تمن الـ Spawn وتمرير الرسايل (Overhead)
فتح Isolate جديد بياخد شوية وقت وميموري، ونقل داتا ضخمة بالرسايل بياخد وقت برضه. يعني لو رميت عملية صغيرة زي `1 + 1` جوه `Isolate.run`، هتبقى **أبطأ** من لو عملتها على الـ Main علطول!

## 9. رسومات بتوضح الصورة (Mermaid Diagrams & Timelines)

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

## 10. أمثلة صغيرة تجربها بإيدك (Small Runnable Examples)
- **المثال 01:** [`examples/04_isolates/ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) — إثبات الذاكرة المعزولة وتشغيل `Isolate.run` بالتوازي.
- **المثال 02:** [`examples/04_isolates/ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart) — `Isolate.spawn` في اتجاه واحد واتجاهين وقفل الـ Ports.

## 11. مثال عملي كامل على بعضه (Complete Practical Example)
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

## 12. الكود هيطبع إيه وليه؟ (Expected Output)
لما تشغل [`ex02_spawn_one_way_and_two_way.dart`](../../examples/04_isolates/ex02_spawn_one_way_and_two_way.dart):

```text
Part 1 (one-way): One-way ping from worker!
Part 2 (two-way): worker returned 70
Ports closed cleanly.
```

ولما تشغل [`ex01_isolate_run_and_memory.dart`](../../examples/04_isolates/ex01_isolate_run_and_memory.dart) (عدد الـ ticks تقريبي حسب سرعة جهازك):

```text
Main before Isolate.run: mainList = [1, 2, 3]
Worker returned modified copy: [1, 2, 3, 99]
Main after Isolate.run:  mainList = [1, 2, 3] (unchanged!)
Isolate.run counted 25997 primes while Main delivered 3 ~8ms ticks.
```

## 13. بنشوف الكلام ده فين في شغل Flutter؟ (Real-World Flutter Use Cases)
- **فك JSON ضخم جاي من الـ API:** تنقل `jsonDecode` وتحويل الموديلات لـ `Isolate.run` أو `compute` عشان الشاشة متقفش.
- **تجهيز الصور والملفات:** ضغط صورة أو تصغيرها أو حساب Hash لملف كبير قبل ما ترفعه للسيرفر.
- **تشفير داتا تقيلة:** تشفير وفك تشفير بيانات كبيرة في الخلفية.

## 14. امتى تستخدمه وامتى تبعد عنه؟ (When to Use & When Not to Use)
- **استخدم Isolates لما:** يكون عندك شغل CPU تقيل هيعدي الـ `16.67 ms` (60 Hz) أو `8.33 ms` (120 Hz) ويقطّع الشاشة.
- **ابعد عن Isolates لما:** يكون الشغل **I/O-bound** (طلبات HTTP عادية أو قراءة بسيطة — `async`/`await` أحسن بمراحل)، أو عملية صغيرة جداً بتاخد أقل من 1ms عشان تكلفة فتح الـ Isolate أكبر منها.

## 15. غلطات مشهورة الناس بتقع فيها (Common Mistakes & Misconceptions)
1. **تفتكر لو عدّلت Singleton زي `AuthCache.token` جوه `Isolate.run` هيسمّع في الـ Main:** لأ! كل Isolate ليه نسخة `static` لوحده.
2. **تنسى تنادي `port.close()`:** التطبيق أو الـ Test هيفضل متعلق للأبد.
3. **تنادي `receivePort.first` وبعدها `receivePort.listen(...)` على نفس الـ Port:** `ReceivePort` بيتقرأ مرة واحدة (single-subscription) — للرسايل الكتير استخدم `StreamIterator` أو `.listen(...)`.
4. **تفتكر إن `Isolate.run` شغال على Flutter Web:** لأ، `dart:isolate` مش مدعوم في المتصفح!

## 16. حكاية السرعة والأداء (Performance Considerations)
- `Isolate.run` بيفتح Isolate ويقفله كل مرة — ممتاز لحاجة تقيلة كل فين وفين، إنما لو بتبعت مهام متكررة كتير ورا بعض هيبقى بطيء (وده اللي هيحلّه الدرس الجاي: الوحدة 05 — Persistent Worker Isolate).
- كل ما تبعت رسايل أصغر بين الـ Isolates كل ما يكون أسرع.

## 17. بيفرق إزاي بين الموبايل والويب؟ (Platform-Specific Limitations)
- **الموبايل والديسكتوب (Native VM):** `dart:isolate` شغالة بالكامل (`Isolate.run` و `Isolate.spawn` و `ReceivePort` و `SendPort`). بس خد بالك في Flutter إن الـ Isolate اللي إنت فاتحه مينفعش ينادي `dart:ui` مباشرة أو يقرأ `rootBundle` / Plugins من غير ما تبعتله الداتا أو تجهز `BackgroundIsolateBinaryMessenger`.
- **الويب (Flutter Web / JS / Wasm):** مكتبة `dart:isolate` **مش مدعومة أصلاً** على الويب وبترمي `UnsupportedError`! دالة **`compute()`** في Flutter بتتصرّف بذكاء: على الموبايل والكمبيوتر بتفتح Isolate فعلي في الخلفية، إنما على الويب بترجع تشغّل الدالة على الـ Main Event Loop عادي (يعني مفيش توازي فعلي على الويب بـ `compute()`, ولو عايز توازي في المتصفح لازم Web Workers).

## 18. نصايح من الآخر عشان كودك يطلع نضيف (Best Practices)
- للمهام التقيلة الفردية، استخدم `Isolate.run` عشان بتنضّف وراها وتنقل الأخطاء لوحدها.
- دايماً اقفل أي `ReceivePort` تفتحه (أو استخدم `addTearDown(port.close)` في الاختبارات).
- ابعت بس داتا بسيطة وصغيرة بين الـ Isolates (أرقام، نصوص، Lists، Maps، أو `SendPort`).

## 19. أسئلة إنترفيو وإزاي ترد عليها (Interview Questions)

### س1: إيه اللي بيحصل لو عدّلت `List` أو متغير `static` جوه `Isolate.run`؟
- **الرد الصح اللي تقوله:** "التعديل بيحصل في ذاكرة الـ Worker Isolate بس. عشان كل Isolate عنده Heap منفصل ومفيش ذاكرة مشتركة، الليستة الأصلية والـ `static` في الـ Main Isolate بيفضلوا زي ما هما إلا لو الـ Worker رجّع القيمة الجديدة وإحنا حدثناها."
- **غلط مشهور وليه غلط:** *"الـ Singleton والـ static مشتركين في التطبيق كله."* ← غلط، كل Isolate بياخد نسخة `static` منفصلة من الصفر.

### س2: ليه ساعات برنامج بيستخدم `Isolate.spawn` بيفضل واقف ومش بيخرج حتى بعد ما خلص شغله؟
- **الرد الصح اللي تقوله:** "لأن أي `ReceivePort` مفتوح بيخلي الـ Event Loop بتاع الـ Isolate صاحي مستني رسايل جديدة. لو الـ Main أو العامل نسوا ينادوا `port.close()`، البرنامج أو الـ test هيفضل متعلق ومش هيقفل."
- **غلط مشهور وليه غلط:** *"أول ما العامل يبعت الرد، Dart بتقفل كل الـ Ports وتموت الـ Isolate لوحدها."* ← غلط، لازم إنت تقفل الـ Port أو تقتل الـ Isolate.

### س3: إيه الفرق بين `compute()` في Flutter على الموبايل وعلى الويب؟
- **الرد الصح اللي تقوله:** "على الموبايل والكمبيوتر (Native)، `compute()` بتشغل الدالة في Isolate تاني في الخلفية زي `Isolate.run`. إنما على الويب لأن `dart:isolate` مش مدعومة، `compute()` بترجع تشغل الدالة على الـ Main Event Loop من غير توازي."
- **غلط مشهور وليه غلط:** *"`compute()` بتشغّل Web Workers لوحدها على الويب عشان تعمل توازي."* ← غلط، على الويب هي بترجع تشغلها على نفس الـ loop الرئيسي.

## 20. تمرين تحله بإيدك + الحل لوحده (Practical Exercises & Solutions)
- **التمرين:** [`exercises/04_isolates/offload_primes_exercise.dart`](../../exercises/04_isolates/offload_primes_exercise.dart)
- **الحل:** [`solutions/04_isolates/offload_primes_solution.dart`](../../solutions/04_isolates/offload_primes_solution.dart)
- **الاختبارات:** [`test/module_04_isolates_test.dart`](../../test/module_04_isolates_test.dart)

## 21. الزتونة — الخلاصة في كلمتين (Key Takeaways)
- الـ Concurrency (`async`/`await`) على أوضة واحدة؛ الـ Parallelism (Isolates) في أوض مختلفة بالتوازي.
- الذاكرة معزولة تماماً، والتواصل بالرسايل بس.
- استخدم `Isolate.run` (أو `compute`) للشغل التقيل، وابعد عنها في الـ I/O العادي والمهام الصغيرة.
- دايماً اقفل الـ `ReceivePort` بعد ما تخلص.

## 22. المصادر الرسمية (Official References)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
