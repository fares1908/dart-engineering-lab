**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← السابق: الوحدة 04](../04-isolates/README.ar.md) | [الصفحة الرئيسية](../../README.ar.md) | [خريطة التعلم](../../ROADMAP.md)

# الوحدة 05 — العامل المقيم في الخلفية (Persistent Worker Isolate)

## 1. أهداف التعلم (Learning Objectives)
بعد ما تخلص الوحدة دي هتكون قادر على:
- تفرّق بين الـ Isolate المؤقت (`Short-Lived` زي `Isolate.run`) والـ Isolate المقيم (`Long-Lived / Persistent`).
- تفرّق بين لحظة **إنشاء الـ Isolate** (`Isolate.spawn`) ولحظة **جاهزية العامل للتشغيل (Application-Level Readiness)**.
- تبني Handshake لتبادل الـ `SendPort`s وتنسّق الجاهزية باستخدام `Completer<SendPort>`.
- تعيد استخدام نفس الـ Isolate في حساب مربعات عدة أعداد صحيحة (`square`) ورا بعض.
- تنفذ إغلاق آمن (**Graceful Shutdown**) وتقفل كل الـ `ReceivePort`s من غير تسريب.
- تحدد حدود التنفيذ التعليمي البسيط وتميّز إن **ربط الطلبات المتزامنة (Request Correlation)** و**تجمعات العمال (Worker Pools)** موضوعات مستقبلية.

## 2. المتطلبات السابقة (Prerequisites)
- [الوحدة 03 — أداة `Completer`](../03-completer/README.ar.md)
- [الوحدة 04 — العزلة والتوازي الحقيقي (Isolates)](../04-isolates/README.ar.md)

## 3. المصطلحات التقنية (Technical Terminology)
| المصطلح | الشرح البسيط |
| :--- | :--- |
| **Short-Lived Isolate** | Isolate بيتفتح لمهمة واحدة بس ويقفل نفسه أول ما يخلص (زي `Isolate.run`). |
| **Long-Lived / Persistent Isolate** | Isolate بيتفتح مرة واحدة ويفضل صاحي مستني مهام على `ReceivePort` لحد ما تقفله بإيدك. |
| **Worker Initialization** | خطوات التجهيز جوه العامل (تجهيز البيانات وفتح `workerPort`) قبل استقبال المهام. |
| **Handshake** | اتفاقية البداية بين الـ Main والعامل لتبادل عناوين الـ `SendPort` قبل إرسال أي شغل. |
| **Application-Level Readiness** | اللحظة اللي الـ Main يستلم فيها `workerSendPort` ويتأكد إن العامل جاهز يشتغل فعلاً. |
| **Graceful Shutdown** | إغلاق منظم: تبعت إشارة للعامل يقفل الـ `ReceivePort` بتاعه، وتلغي الـ subscription وتقفل `mainPort`. |
| **Request Correlation (موضوع مستقبلي)** | ربط الردود المتداخلة بالـ `taskId` (`Map<int, Completer>`) — مش متطبق هنا ومصنف كموضوع دراسة قادم. |

## 4. تشبيه من الحياة الواقعية (Real-Life Analogy)
تخيل الفرق بين **صنايعي باليومية** و**موظف ثابت في الشركة**:
- **المؤقت (`Isolate.run`):** كل ما تحتاج مسألة حسابية واحدة، بتعمل مقابلة وتوظف شخص، يعمل المسألة، وتنهي عقده! كويس لو مرة كل فين وفين، بس متعب جداً لو عندك 200 مهمة.
- **العامل المقيم (`SquareWorker`):** بتوظف شخص واحد مرة واحدة (**`Isolate.spawn`**)، تستناه يقعد على مكتبه ويديك تحويلة التليفون الداخلي (**`Completer<SendPort>` handshake**)، تبعتله مهام ورا بعض (`4`, `9`, `15`) على نفس الخط، وفي الآخر تقول له "اليوم خلص، اقفل مكتبك" (**`shutdown()`**).

## 5. الشرح للمبتدئين (Beginner Explanation)
في الوحدة 04 شوفنا إن `Isolate.run` بيفتح Isolate جديد في كل نداء. لو تطبيقك بيعمل مهام متكررة كتير (زي تشفير رسائل شات أو معالجة متتابعة)، فتح وقفل Isolate كل شوية بيضيع وقت ومبيسمحش للعامل يحتفظ بحالة جاهزة في الذاكرة.

الحل هو **Persistent Worker Isolate**:
1. نفتح Isolate **مرة واحدة**.
2. نخلي `workerPort` مفتوح جوه `.listen(...)` عشان العامل يفضل صاحي.
3. ننسّق لحظة الجاهزية بـ `Completer<SendPort>`.
4. نستخدم نفس العامل في كذا مهمة، وفي الآخر نعمل `shutdown()` نقفل كل الـ `ReceivePort`s.

وعشان الشرح يفضل بسيط ومركز، العامل بتاعنا هنا بياخد **أعداد صحيحة (`int`)**، يحسب **مربعها (`n * n`)**، ويرجع النتيجة واحدة بواحدة بالترتيب.

## 6. تتبع التنفيذ خطوة بخطوة (Step-by-Step Execution)
امشِ مع [`ex01_raw_handshake_and_squares.dart`](../../examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart):
1. الـ Main يعمل `mainPort = ReceivePort()` و `readyCompleter = Completer<SendPort>()` ويشغّل `mainPort.listen(...)`.
2. الـ Main ينادي `await Isolate.spawn(_squareWorkerEntry, mainPort.sendPort)`.
   - **تفرقة مهمة جداً:** لما `Isolate.spawn` تخلص، ده معناه إن الـ Isolate اتخلق في الـ VM بس، **لكن الـ Main لسه مستلمش `workerSendPort`!**
3. جوه `_squareWorkerEntry`، العامل يفتح `workerPort = ReceivePort()` ويبعت `workerPort.sendPort` للـ Main.
4. المستمع في الـ Main يستلم الـ `SendPort` ده ويقفل `readyCompleter.complete(message)`.
5. ساعتها `await readyCompleter.future` تفك — **وكده العامل بقى جاهز على مستوى التطبيق!**
6. الـ Main يبعت `2` و `5` و `9` على `workerSendPort`.
7. نفس العامل يحسب `4` و `25` و `81` ويرجعهم للـ Main.
8. في الآخر الـ Main يبعت `'shutdown'`، يلغي الـ subscription، ويقفل `mainPort`؛ والعامل يقفل `workerPort` ويخرج بهدوء.

## 7. السلوك الداخلي في وقت التشغيل (Internal Technical Behavior)
- **إنشاء الـ Isolate مقابل جاهزية التطبيق:**
  - `Isolate.spawn` بتخلص أول ما الـ VM ينشئ الـ Isolate ويجهزه لتشغيل دالة البداية، يعني التهيئة اللي جوه العامل بتحصل *بعد* ما الـ `spawn` يبدأ.
  - لأن `ReceivePort` بيوصل الرسايل على الـ Event Loop بتاع الـ Main بشكل غير متزامن، الـ `Completer<SendPort>` بيحول وصول أول `SendPort` إلى بوابة جاهزية نقدر نستناها بـ `await`.
- **قاعدة الـ Single-Subscription Stream في `ReceivePort`:**
  - لاحظ في [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart) إن `SquareWorker` بيفتح `.listen(...)` واحدة مستمرة على `_mainPort` بدل ما ينادي `.first` وبعدين `.listen()` — لأن `.first` بتلغي الاشتراك وتقفل الـ `ReceivePort`!
- **تسلسل الـ Graceful Shutdown:**
  - إرسال `'__shutdown__'` بيخلي العامل يقفل `workerPort.close()` فيخرج الـ Isolate بتاعه لوحده.
  - بنربط `Isolate.addOnExitListener` عشان `shutdown()` يستنى خروج العامل بأمان (ولو اتأخر يقتله بـ `kill` كحل أخير) وبعدين يقفل `_mainPort`.

## 8. الشرح المتوسط والمتقدم (Intermediate & Advanced Explanations)
### حدود المثال التعليمي مقابل الموضوعات المستقبلية
كلاس `SquareWorker` في [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart) مصمم عن قصد إنه يستقبل **مهمة واحدة في المرة** (`if (_activeTask != null) throw StateError(...)`):
- ليه؟ لأنك لو بعتّ كذا مهمة متداخلة في نفس اللحظة على قناة واحدة من غير ما تعلّم كل رسالة برقم ID، مش هتقدر تضمن أي رد راجع لأي `Completer` لو المهام خدت أوقات مختلفة.
- **موضوعات مستقبلية لسه مدروسناهاش (مش متنفذة هنا):**
  1. **Request Correlation:** ربط كل طلب برقم ID داخل `Map<int, Completer>` عشان ندعم مهام متزامنة متداخلة.
  2. **Advanced Worker Pools:** تشغيل عدة Workers وتوزيع الحمل بينهم.
  3. **Backpressure, Timeouts & Crash Recovery:** طوابير محدودة السعة، إلغاء المهام، وإعادة تشغيل العامل تلقائياً لو حصل Crash.

## 9. الرسوم التوضيحية والخط الزمني (Mermaid Diagrams & Timelines)

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant Main as Main Isolate (SquareWorker)
    participant Worker as Persistent Worker Isolate

    Caller->>Main: SquareWorker.spawn()
    Main->>Main: فتح _mainPort + Completer
    Main->>Worker: Isolate.spawn(_workerEntryPoint, _mainPort.sendPort)
    Note over Main,Worker: الـ Isolate اتخلق بس لسه مش جاهز للشغل!
    Worker->>Worker: فتح workerPort
    Worker-->>Main: _mainPort.sendPort.send(workerPort.sendPort)
    Main->>Main: readyCompleter.complete(workerSendPort)
    Main-->>Caller: Worker ready!

    Caller->>Main: square(4)
    Main->>Worker: send 4
    Worker-->>Main: send 16
    Main-->>Caller: 16

    Caller->>Main: square(9)
    Main->>Worker: send 9
    Worker-->>Main: send 81
    Main-->>Caller: 81

    Caller->>Main: shutdown()
    Main->>Worker: send __shutdown__
    Worker->>Worker: workerPort.close() وإنهاء العامل
    Main->>Main: cancel subscription + _mainPort.close()
```

```mermaid
flowchart TD
    Spawn["Isolate.spawn خلصت - الـ VM أنشأ الـ Isolate"] --> Wait["انتظار Completer لـ SendPort"]
    Wait --> Ready["العامل جاهز - تم تبادل SendPorts"]
    Ready --> Task["إرسال عدد صحيح"]
    Task --> Result["استلام المربع"]
    Result --> More{"فيه مهام تانية؟"}
    More -- نعم --> Task
    More -- لا --> Shutdown["إرسال إشارة Shutdown"]
    Shutdown --> Close["إغلاق workerPort و mainPort"]
```

## 10. أمثلة صغيرة قابلة للتشغيل (Small Runnable Examples)
- **المثال 01:** [`examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart`](../../examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart) — Handshake خام بـ `Completer<SendPort>` وحساب مربعات `[2, 5, 9]`.
- **المثال 02:** [`examples/05_persistent_worker/ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart) — استخدام `SquareWorker` (`spawn` ← `square(4)`, `square(9)`, `square(15)` ← `shutdown`).

## 11. مثال عملي كامل (Complete Practical Example)
من [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart) وطريقة استخدامه في [`ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart):

```dart
import 'package:dart_engineering_lab/persistent_worker.dart';

Future<void> main() async {
  print('Spawning SquareWorker once...');
  final worker = await SquareWorker.spawn();

  try {
    for (final input in [4, 9, 15]) {
      final squared = await worker.square(input);
      print('square($input) = $squared');
    }
  } finally {
    await worker.shutdown();
  }

  print('Worker closed cleanly: ${worker.isClosed}');
}
```

## 12. المخرجات المتوقعة (Expected Output)
عند تشغيل [`ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart):

```text
Spawning SquareWorker once...
square(4) = 16
square(9) = 81
square(15) = 225
Worker closed cleanly: true
Post-shutdown guard triggered: Bad state: Cannot submit task: SquareWorker is already shut down.
```

**تتبع التنفيذ:**
- `SquareWorker.spawn()` فتحت العامل مرة واحدة واستنت `Completer<SendPort>`.
- التلات مهام اشتغلوا على **نفس** الـ Isolate من غير ما نعمل spawn تاني.
- `worker.shutdown()` قفلت الـ Ports بأمان، وأي محاولة نداء بعدها بتضرب `StateError` فوراً.

## 13. استخدامات حقيقية في Flutter (Real-World Flutter Use Cases)
- **فلترة وبحث فوري (Search Index):** الاحتفاظ بفهرس بحث متخزن جوه عامل مقيم طول فترة الشاشة والبحث فيه مع كل حرف يكتبه اليوزر.
- **تشفير رسائل الشات:** تشفير وفك تشفير الرسائل المتكرر طول الجلسة من غير تكلفة فتح Isolate لكل رسالة.
- **مزامنة قاعدة بيانات محلية:** إدارة عمليات قاعدة بيانات تقيلة جوه Worker ثابت لحد ما اليوزر يعمل تسجيل خروج (`dispose()`).

## 14. متى تستخدمه ومتى لا تستخدمه (When to Use & When Not to Use)
- **استخدم Persistent Worker لما:** يكون عندك مهام CPU متكررة كتير أو محتاج العامل يحتفظ ببيانات مهيأة في ذاكرته بين المهام.
- **ممنوع تستخدم Persistent Worker لما:** يكون عندك مهمة واحدة تقيلة كل فترة (هنا `Isolate.run` أبسط ومش بيسيب أي موارد شغالة في الخلفية).

## 15. أخطاء ومفاهيم شائعة (Common Mistakes & Misconceptions)
1. **الاعتقاد إن انتهاء `await Isolate.spawn(...)` معناه إن العامل جاهز يستقبل:** `spawn()` مجرد إنشاء للـ Isolate، ولازم نستنى الـ `SendPort` handshake الأول!
2. **نسيان استدعاء `shutdown()` جوه `try / finally`:** أي Exception في النص هيسيب العامل عايش والـ `ReceivePort` مفتوح.
3. **إرسال مهام متداخلة على نفس القناة من غير Request Correlation:** الردود ممكن تتلخبط ومينفعش نستخدم نفس الـ `Completer` لأكتر من طلب.
4. **نسيان قفل `workerPort` جوه العامل عند الإغلاق:** الـ `workerPort` المفتوح هيفضل مخلي العامل صاحي.

## 16. اعتبارات الأداء (Performance Considerations)
- بيوفر تكلفة الـ `spawn` المتكررة وتكلفة تهيئة البيانات من جديد كل مرة.
- برضه خد بالك من تكلفة نسخ الرسايل؛ متبعتش آلاف الرسايل الدقيقة في الثانية لو تقدر تجمعهم في دفعات مناسبة.

## 17. القيود الخاصة بالمنصات (Platform-Specific Limitations)
- زي الوحدة 04، العامل المقيم المعتمد على `Isolate.spawn` شغال على **منصات Native (Android, iOS, Desktop)** بس. على **الويب (Web)**، `dart:isolate` غير مدعومة، والمكافئ ليها في المتصفح هو الـ **Web Workers**.

## 18. أفضل الممارسات (Best Practices)
- دايماً استنى `Completer<SendPort>` قبل ما ترجع كائن العامل للي هيستخدمه.
- اقفل الـ Port واقتل الـ Isolate جوه `catch` لو فشل الـ `spawn()` أو الـ Handshake.
- دايماً اقفل العامل بـ `shutdown()` جوه `try / finally` أو `dispose()`.
- حط حواجز واضحة (`StateError`) للميزات اللي بره النطاق زي تداخل المهام قبل تطبيق Request Correlation.

## 19. أسئلة إنترفيو بالإجابات النموذجية (Interview Questions)

### س1: ليه وصول الكود لسطر ما بعد `await Isolate.spawn(...)` مش معناه إن العامل جاهز للشغل؟
- **الإجابة النموذجية:** `Isolate.spawn` بتخلص بمجرد ما الـ VM يبدأ الـ Isolate ويجدول دالة البداية بتاعته، لكن التهيئة وإنشاء `workerPort` بيحصلوا بعد كده بشكل غير متزامن جوه العامل. عشان كده لازم Handshake على مستوى التطبيق (نستنى بـ `Completer<SendPort>` لحد ما العامل يبعت الـ `SendPort` بتاعه).
- **إجابة غلط شائعة وليه غلط:** *"أول ما `await Isolate.spawn(...)` تخلص، الـ Port بتاع العامل بيبقى جاهز."* ← غلط؛ إنت أصلاً لسه مأخدتش عنوان الـ `SendPort` بتاع العامل ولا تعرف تهيئته خلصت ولا لأ.

### س2: إزاي تضمن إن العامل المقيم يقفل صح من غير ما الاختبارات تعلق أو يحصل Memory Leak؟
- **الإجابة النموذجية:** تبعت رسالة إغلاق صريحة عشان العامل ينادي `workerPort.close()` ويقفل الـ Event Loop بتاعه، وتلغي الـ subscription في الـ Main وتنادي `mainPort.close()` (ودايماً جوه `try / finally` أو `addTearDown`).
- **إجابة غلط شائعة وليه غلط:** *"نخلي متغير العامل بـ `null` والـ Garbage Collector هيقفله لوحده."* ← غلط؛ وجود `ReceivePort` مفتوح بيجبر الـ Isolate يفضل عايش.

### س3: إيه حدود العامل البسيط اللي من غير Request Correlation؟
- **الإجابة النموذجية:** من غير ترقيم الطلبات بـ ID (`Map<int, Completer>`)، العامل يقدر يخدم مهمة واحدة بس في المرة؛ لو بعتنا مهام متداخلة مع بعض مش هنعرف نطابق كل رد مع الـ `Completer` بتاعه. (والـ Request Correlation والـ Worker Pools موضوعات متقدمة للمرحلة الجاية).
- **إجابة غلط شائعة وليه غلط:** *"نفس الـ `Completer` ينفع يستقبل نتايج 10 مهام متزامنة على نفس الـ Port."* ← غلط؛ الـ `Completer` بيتقفل مرة واحدة بس.

## 20. تمارين عملية وحلول منفصلة (Practical Exercises & Solutions)
- **التمرين:** [`exercises/05_persistent_worker/square_worker_exercise.dart`](../../exercises/05_persistent_worker/square_worker_exercise.dart)
- **الحل:** [`solutions/05_persistent_worker/square_worker_solution.dart`](../../solutions/05_persistent_worker/square_worker_solution.dart)
- **الاختبارات الآلية:** [`test/module_05_persistent_worker_test.dart`](../../test/module_05_persistent_worker_test.dart)

## 21. أهم النقاط المستخلصة (Key Takeaways)
- العامل المقيم بيتفتح مرة واحدة ويتكرر استخدامه عبر عدة مهام.
- `Isolate.spawn` = الـ Isolate اتخلق؛ `Completer<SendPort>` = العامل جاهز للشغل.
- دايماً اتبادل الـ `SendPort`s صح واقفل كل الـ `ReceivePort`s في `shutdown()`.
- الـ Request Correlation والـ Worker Pools موضوعات للمرحلة الجاية — خلي الكود الحالي بسيط وصريح في حدوده.

## 22. المراجع الرسمية (Official References)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)

