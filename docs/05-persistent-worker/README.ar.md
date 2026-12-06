**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← اللي قبله: الدرس 04](../04-isolates/README.ar.md) | [الرئيسية](../../README.ar.md) | [خريطة المذاكرة](../../ROADMAP.md)

# الدرس 05 — الموظف المقيم في الخلفية (Persistent Worker Isolate)

## 1. هتتعلم إيه هنا؟ (Learning Objectives)
بعد ما تخلص الدرس ده هتفهم:
- الفرق بين الـ Isolate اللي ييجي يعمل حاجة ويمشي (`Short-Lived` زي `Isolate.run`) والـ Isolate المقيم (`Long-Lived / Persistent`).
- الفرق المهم جداً بين لحظة **إنشاء الـ Isolate** (`Isolate.spawn`) ولحظة **إن العامل يبقى جاهز يشتغل فعلاً** (`Application-Level Readiness`).
- إزاي تعمل Handshake وتتبادل عناوين الـ `SendPort`s وتستنى الجاهزية بـ `Completer<SendPort>`.
- إزاي تفتح عامل مقيم مرة واحدة، وتبعتله كذا رقم يحسبلك مربعهم (`square`) ورا بعض ويرد عليك.
- إزاي تقفل العامل باحترام ونضافة (**Graceful Shutdown**) وتقفل كل الـ `ReceivePort`s.
- حدود النسخة البسيطة دي، وليه **Request Correlation** و **Worker Pools** مواضيع لسه جاية في الدروس اللي بعد كده.

## 2. محتاج تبقى عارف إيه الأول؟ (Prerequisites)
- [الدرس 03 — الـ `Completer` والتحكم اليدوي في الـ `Future`](../03-completer/README.ar.md)
- [الدرس 04 — العزلة والتوازي الحقيقي (Isolates)](../04-isolates/README.ar.md)

## 3. المصطلحات المهمة (Technical Terminology)
| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **Short-Lived Isolate** | صنايعي باليومية؛ بيتفتح لمهمة واحدة ويقفل ويمشي أول ما يخلصها (زي `Isolate.run`). |
| **Long-Lived / Persistent Isolate** | موظف ثابت؛ بيتفتح مرة واحدة ويفضل قاعد مستني شغل على الـ `ReceivePort` لحد ما إنت تقفله. |
| **Worker Initialization** | خطوات التجهيز جوه العامل (يفتح `workerPort` بتاعه ويجهز حاجته) قبل ما يستقبل مهام. |
| **Handshake** | سلام البداية وتبادل الأرقام بين الـ Main والعامل عشان كل واحد يعرف يبعت للتاني. |
| **Application-Level Readiness** | اللحظة اللي الـ Main يستلم فيها `workerSendPort` فيتأكد إن العامل جهز فعلاً وجاهز يستقبل شغل. |
| **Graceful Shutdown** | تسريح العامل باحترام: تبعتله إشارة يقفل الـ `ReceivePort` بتاعه، وإنت تقفل الـ `ReceivePort` بتاعك. |
| **Request Correlation (موضوع جاي بعدين)** | ترقيم الطلبات المتداخلة بـ IDs عشان متتلخبطش — ده لسه هندرسه قدام ومش معمول في المثال الأساسي ده. |

## 4. تشبيه بسيط يقرب الفكرة (Real-Life Analogy)
تخيل الفرق بين **صنايعي باليومية** و**موظف ثابت قاعد على مكتبه**:
- **المؤقت (`Isolate.run`):** كل ما تحتاج مسألة حسابية واحدة، تنزل تعمل إعلان وتجيب صنايعي وتدربه وتديله مسألة واحدة وتمشّيه؛ حلو لو مرة كل شهر، لكن لو عندك 200 مسألة ورا بعض هتضيع يومك في التعيين والمشيان.
- **العامل المقيم (`SquareWorker`):** بتعين موظف واحد **مرة واحدة بس (`Isolate.spawn`)**، وتستناه يقعد على مكتبه ويرنلك يديك تحويلة تليفونه (**`Completer<SendPort>` handshake**). بعدها تبعتله مسألة ورا التانية (`4`، `9`، `15`) على نفس التحويلة، ولما تخلص شغل تقول له "اتفضل روح، اقفل مكتبك" (**`shutdown()`**).

**توقّع قبل ما تكمّل.** `await Isolate.spawn(...)` خلصت وعايز تبعت أول رقم. إيه الرسالة اللي تعرف منها إن العامل جاهز يستقبله؟

<details>
<summary>شوف الإجابة</summary>

العامل بيبعت الـ`SendPort` بتاعه للـmain. أول ما الـmain يستلمه، يبقى معاه العنوان اللي هيبعت عليه أول رقم.

</details>

## 5. الفكرة من الصفر (Beginner Explanation)
في الدرس 04 شوفنا إن `Isolate.run` بتفتح Isolate جديد كل مرة تناديها. لو عندك حاجة بتتكرر كتير (زي حسابات متتالية، تشفير، أو فلترة مع الكتابة)، فتح وقفل Isolate كل مرة بيضيع وقت.

فبنعمل **Persistent Worker Isolate**:
1. نفتح Isolate **مرة واحدة**.
2. نخلي `workerPort` مفتوح جوه `.listen(...)` عشان الـ Isolate ميموتش ويفضل مستني.
3. نعمل `Completer<SendPort>` عشان نستنى لحد ما العامل يجهز ويبعت عنوانه.
4. نبعتله الشغل واحد ورا التاني، ولما نخلص نقول له `shutdown()` ونقفل كل الـ Ports.

وعشان الموضوع يفضل بسيط ومفهوم من الصفر، العامل اللي بنيناه هنا بياخد **أرقام صحيحة (`int`)**، يحسب **مربعها (`n * n`)**، ويرجعلك النتيجة واحدة بواحدة.

## 6. الكود شغال إزاي خطوة بخطوة (Step-by-Step Execution)
شوف [`ex01_raw_handshake_and_squares.dart`](../../examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart) حتة حتة:
1. الـ Main بيفتح `mainPort = ReceivePort()` ويعمل `readyCompleter = Completer<SendPort>()` ويشغّل `mainPort.listen(...)`.
2. الـ Main بينادي `await Isolate.spawn(_squareWorkerEntry, mainPort.sendPort)`.
   - **ركز في التفرقة دي:** لما `await Isolate.spawn(...)` تخلص، ده معناه بس إن الأوضة اتبنت والـ Isolate بدأ يشتغل، **لكن إنت لسه ممعكش عنوانه (`workerSendPort`) ولا تعرف جهز ولا لأ.**
3. جوه `_squareWorkerEntry`، العامل يفتح `workerPort = ReceivePort()` ويبعت `workerPort.sendPort` للـ Main.
4. المستمع اللي في الـ Main يستلم الـ `SendPort` ده ويقفل `readyCompleter.complete(message)`.
5. ساعتها `await readyCompleter.future` تفك — **كده بس بقى العامل جاهز على مستوى التطبيق.**
6. الـ Main يبعت `2` و `5` و `9` على `workerSendPort`.
7. نفس العامل يحسب `4` و `25` و `81` ويرد بيهم للـ Main.
8. في الآخر الـ Main يبعت `'shutdown'`، يلغي الـ subscription، ويقفل `mainPort`؛ والعامل يقفل `workerPort` ويخرج بهدوء.

## 7. إيه اللي بيحصل جوه Dart؟ (Internal Technical Behavior)
- **لحظة إنشاء الـ Isolate قصاد لحظة الجاهزية:**
  - `Isolate.spawn` بتخلص بمجرد ما الـ VM يبدأ الـ Isolate؛ لكن الكود اللي جوه العامل لسه هيشتغل بعد كده. عشان كده لازم Handshake بالـ `Completer<SendPort>` عشان نستنى لحد ما العامل بنفسه يقول "أنا فتحت الـ Port بتاعي وجاهز".
- **ملاحظة مهمة في `ReceivePort`:**
  - لاحظ إن [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart) فاتح `.listen(...)` واحدة بس مستمرة على `_mainPort` ومش بينادي `.first` الأول! ليه؟ لأن `ReceivePort` نوعه single-subscription stream؛ لو ناديت `.first`، هيقفل الاشتراك والـ `ReceivePort` هيتقفل في وشك.
- **تسلسل الإغلاق النظيف:**
  - لما تبعت `'__shutdown__'`، العامل بينادي `workerPort.close()` فالـ Isolate بتاعه يخرج لوحده بأمان. وكمان رابطين `Isolate.addOnExitListener` عشان نستنى لحظة الخروج الحقيقية (ولو علق نقتله بـ `kill` كحل احتياطي)، وبعدين نقفل `_mainPort`.

## 8. تفاصيل أعمق شوية (Intermediate & Advanced)
### حدود النسخة البسيطة دي + إيه اللي لسه هندرسه قدام؟
لو بصيت في [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart)، هتلاقي `SquareWorker` بيمنع إنك تبعت مهمتين في نفس اللحظة (`if (_activeTask != null) throw StateError(...)`):
- **ليه عملنا كده؟** لأننا لسه مدخلناش في ترقيم الطلبات؛ لو بعتّ مهمتين مع بعض على نفس الخط من غير ID، مش هتعرف أي رد راجع لأي `Completer`.
- **مواضيع جاية في المراحل الجاية (مش متنفذة هنا):**
  1. **Request Correlation:** نحط `taskId` لكل رسالة و `Map<int, Completer>` عشان نبعت مهام متداخلة مع بعض.
  2. **Advanced Worker Pools:** نفتح كذا Worker Isolate ونوزع الشغل عليهم.
  3. **Backpressure & Crash Recovery:** طوابير بحد أقصى، وإلغاء المهام، وإعادة تشغيل العامل تلقائياً لو حصل Crash.

## 9. رسومات توضيحية (Mermaid Diagrams & Timelines)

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
    Main-->>Caller: Worker جاهز!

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
    More -- أه --> Task
    More -- لأ --> Shutdown["إرسال إشارة Shutdown"]
    Shutdown --> Close["قفل workerPort و mainPort"]
```

## 10. أمثلة صغيرة تقدر تشغلها (Small Runnable Examples)
- **المثال 01:** [`examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart`](../../examples/05_persistent_worker/ex01_raw_handshake_and_squares.dart) — الـ Handshake من الصفر بـ `Completer<SendPort>` وحساب مربعات `[2, 5, 9]`.
- **المثال 02:** [`examples/05_persistent_worker/ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart) — استخدام كلاس `SquareWorker` (`spawn` ← `square(4)`, `square(9)`, `square(15)` ← `shutdown`).

## 11. مثال عملي كامل (Complete Practical Example)
من [`examples/05_persistent_worker/ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart) اللي بيستخدم [`lib/persistent_worker.dart`](../../lib/persistent_worker.dart):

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

## 12. المخرجات المتوقعة وسببها (Expected Output)
لما تشغل [`ex02_square_worker_lifecycle.dart`](../../examples/05_persistent_worker/ex02_square_worker_lifecycle.dart):

```text
Spawning SquareWorker once...
square(4) = 16
square(9) = 81
square(15) = 225
Worker closed cleanly: true
Post-shutdown guard triggered: Bad state: Cannot submit task: SquareWorker is already shut down.
```

**ليه ده حصل بالترتيب ده؟**
- `SquareWorker.spawn()` فتحت العامل مرة واحدة واستنت الـ `Completer<SendPort>`.
- المهام التلاتة اتعملوا على **نفس** الـ Isolate من غير ما نفتح Isolate جديد في كل مرة.
- `worker.shutdown()` قفلت كل الـ Ports، وأي محاولة نداء بعدها ضربت `StateError` فوراً عشان متعلّقش.

## 13. بنشوف ده فين في مشاريع Flutter؟ (Real-World Flutter Use Cases)
- **البحث السريع في بيانات ضخمة (Search Index):** تحط البيانات جوه عامل مقيم مرة واحدة، وكل ما اليوزر يكتب حرف تبعتله يفلترلك ويرد عليك بسرعة.
- **تشفير رسايل الشات طول الجلسة:** بدل ما تفتح Isolate لكل رسالة، نفس العامل بيشفر ويفك تشفير كل رسايلك طول ما التطبيق مفتوح.
- **مزامنة قاعدة بيانات محلية:** تخلي اتصال الداتا بيز جوه عامل مقيم لحد ما اليوزر يعمل Log out وتنادي `shutdown()`.

## 14. امتى تستخدمه وامتى لأ؟ (When to Use & When Not to Use)
- **استخدم Persistent Worker:** لما يكون عندك مهام متكررة كتير أو محتاج تحتفظ بحالة/داتا جاهزة جوه الـ Isolate بين المهام.
- **بلاش تستخدمه (واستخدم `Isolate.run`):** لو عندك مهمة تقيلة واحدة كل فين وفين — متسيبش Isolate عايش في الميموري على الفاضي.

## 15. أشهر الغلطات (Common Mistakes & Misconceptions)
1. **تفتكر إن بعد `await Isolate.spawn(...)` العامل بقى جاهز للشغل:** لأ، لازم تستنى الـ `SendPort` handshake الأول.
2. **تنسى تنادي `shutdown()` جوه `try / finally`:** لو حصل Error في النص، العامل والـ Ports هيفضلوا مفتوحين ويعملوا Leak.
3. **تبعت مهام متداخلة مع بعض من غير Request Correlation:** الردود ممكن تتلخبط، ومينفعش نفس الـ `Completer` يتقفل كذا مرة.
4. **تنسى تقفل `workerPort` جوه العامل وقت الـ Shutdown:** العامل هيفضل صاحي في الخلفية.

## 16. الأداء والسرعة (Performance Considerations)
- بيوفرلك وقت إنشاء Isolate جديد كل مرة، وبيخليك تحفظ داتا جاهزة في ذاكرة العامل.
- برضه حاول متبعتش آلاف الرسايل الصغيرة في الثانية لو ينفع تجمعهم في دفعات.

## 17. الفرق بين الموبايل والويب (Platform-Specific Limitations)
- زي الدرس 04، العامل المقيم هنا مبني على `Isolate.spawn` (`dart:isolate`)، فبيشتغل على **الموبايل والكمبيوتر (Native VM)** بس. على **الويب (Web)**، `dart:isolate` مش مدعومة، ولو عايز عامل مقيم في المتصفح هتستخدم **Web Workers**.

## 18. نصايح لشغل نضيف (Best Practices)
- استنى `Completer<SendPort>` قبل ما ترجّع العامل للي هيستخدمه.
- لو حصل Error وقت `spawn()`، اقفل الـ Port واقتل الـ Isolate جوه `catch`.
- دايماً اقفل العامل بـ `shutdown()` جوه `try / finally` أو `dispose()`.
- حط شروط حماية واضحة (`StateError`) لأي حاجة لسه بره النطاق زي تداخل المهام.

## 19. أسئلة إنترفيو وإجاباتها (Interview Questions)

### س1: ليه وصول الكود لبعد `await Isolate.spawn(...)` مش معناه إن العامل جاهز يستقبل شغل؟
- **الإجابة الصح:** "لأن `Isolate.spawn` بتخلص بمجرد ما الـ VM ينشئ الـ Isolate ويبدأ دالة البداية بتاعته، لكن التهيئة وإنشاء `workerPort` بيحصلوا بعد كده جوه العامل. فلازم نعمل Handshake ونستنى بـ `Completer<SendPort>` لحد ما العامل بنفسه يبعتلنا الـ `SendPort` بتاعه."
- **غلط مشهور وليه غلط:** *"أول ما `await Isolate.spawn(...)` تخلص، الـ Port بتاع العامل جاهز."* ← غلط، إنت لسه أصلاً مأخدتش الـ `SendPort` بتاعه ولا اتأكدت إن تهيئته خلصت.

### س2: إزاي تضمن إن العامل المقيم يقفل صح من غير ما الاختبارات تعلق؟
- **الإجابة الصح:** "تبعتله إشارة إغلاق صريحة عشان ينادي `workerPort.close()` جوه العامل، وبعدين تلغي الـ subscription في الـ Main وتقفل `mainPort.close()` (جوه `try / finally` أو `addTearDown`)."
- **غلط مشهور وليه غلط:** *"تخلي المتغير `null` والـ Garbage Collector هينضفه لوحده."* ← غلط، وجود `ReceivePort` مفتوح بيجبر الـ Isolate يفضل عايش.

### س3: إيه حدود العامل البسيط من غير Request Correlation؟
- **الإجابة الصح:** "من غير ما ندي كل رسالة رقم ID ونربطه بـ `Map<int, Completer>`، العامل يقدر يعالج مهمة واحدة بس في المرة؛ لو بعتنا كذا مهمة متداخلة مع بعض مش هنعرف نطابق الردود بالترتيب. (والـ Request Correlation والـ Worker Pools مواضيع متقدمة للمراحل الجاية)."
- **غلط مشهور وليه غلط:** *"نفس الـ `Completer` الواحد يقدر يستقبل 10 مهام متزامنة على نفس الـ Port."* ← غلط، الـ `Completer` بيتقفل مرة واحدة بس.

## 20. تمرين تحله بإيدك (والحل منفصل) (Practical Exercises & Solutions)
- **التمرين:** [`exercises/05_persistent_worker/square_worker_exercise.dart`](../../exercises/05_persistent_worker/square_worker_exercise.dart)
- **الحل:** [`solutions/05_persistent_worker/square_worker_solution.dart`](../../solutions/05_persistent_worker/square_worker_solution.dart)
- **الاختبارات:** [`test/module_05_persistent_worker_test.dart`](../../test/module_05_persistent_worker_test.dart)

## 21. الخلاصة السريعة (Key Takeaways)
- العامل المقيم بيتفتح مرة واحدة ويعمل مهام كتير على نفس الـ Isolate.
- `Isolate.spawn` = الأوضة اتبنت؛ `Completer<SendPort>` = العامل جاهز يستقبل شغل.
- اتبادلوا الـ `SendPort`s واقفلوا كل الـ `ReceivePort`s في `shutdown()`.
- Request Correlation و Worker Pools دروس جاية بعدين — خلي النسخة دي بسيطة وواضحة.

## 22. المصادر الرسمية (Official References)
- [Dart Isolates](https://dart.dev/language/isolates)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [`dart:isolate` API Reference](https://api.dart.dev/dart-isolate/)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
