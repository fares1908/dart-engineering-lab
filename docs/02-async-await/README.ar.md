**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← اللي قبله: الوحدة 01](../01-event-loop/README.ar.md) | [الصفحة الرئيسية](../../README.ar.md) | [اللي بعده: الوحدة 03 ←](../03-completer/README.ar.md)

# الوحدة 02 — الـ Futures و `async` / `await` وليه الشاشة بتقطّع!

## 1. هتطلع بإيه من القعدة دي؟ (Learning Objectives)
بعد القعدة دي، هتطلع فاهم من قلب الموضوع:
- إيه هما الـ 3 حالات بتوع أي `Future<T>` (**لسه مستني Pending**، **خلص ورجّع قيمة**، **باظ ورمى Error**).
- إيه اللي بيشتغل في الدالة الـ `async` **قبل** أول `await` وإيه اللي بيستنى **بعدها**.
- الفرق بين إنك تستنى حاجة بـ `await` وبين إنك تسيبها شغالة من غير ما تقف تستناها (`unawaited`).
- امتى تمشي ورا بعض (`Sequential`) وامتى تطلب كله مع بعض بـ `Future.wait`.
- ليه `async` و `await` زي الفل مع النت والملفات (**I/O-bound**)، بس **مبيمنعوش تقطيع شاشة Flutter (Jank)** لو حطيت حسابات تقيلة (**CPU-bound**).
- إزاي تحسب ميزانية الفريم (**Frame Budget**) على شاشات **60 Hz** و **90 Hz** و **120 Hz**.

## 2. محتاج تبقى عارف إيه قبل ما تقعد معانا؟ (Prerequisites)
- [الوحدة 01 — المايسترو اللي مشغّل الكود: الـ Event Loop](../01-event-loop/README.ar.md)

## 3. شوية كلمات إنجليزي هتعدي علينا (Technical Terminology)
| الكلمة | يعني إيه بالبلدي؟ |
| :--- | :--- |
| **`Future<T>`** | بون أو وصل استلام بيقولك فيه نتيجة من نوع `T` (أو مشكلة) هتوصل بعدين. |
| **Suspension (`await`)** | الدالة تركن شوية على جنب عند `await` وتسيب الشاشة وبقية الكود شغالين، ولما النتيجة توصل ترجع تكمل. |
| **Unawaited Future** | دالة `async` ناديتها ومستنيتهاش بـ `await` (بنحطها جوه `unawaited(...)` من `dart:async` عشان اللي يقرأ الكود يعرف إننا قاصدين). |
| **I/O-Bound Operation** | شغل كله انتظار لحد بره (نت، سيرفر، داتا بيز، ملفات، تايمر) — البروسيسور ساعتها قاعد حاطط إيده على خده! |
| **CPU-Bound Operation** | شغل طحن حسابات تقيل على البروسيسور نفسه (تشفير، فك JSON عملاق، ضغط صور، لوبات طويلة). |
| **Blocking vs. Non-Blocking** | **Blocking**: مكلبش في العامل وموقّف الدنيا كلها؛ **Non-Blocking**: مريح ومش مأخر حد. |
| **Frame Budget** | المهلة الضيقة اللي قدام Flutter عشان يرسم صورة واحدة على الشاشة (`1000 / refreshRateHz` مللي ثانية) من غير ما العين تحس بتقطيع. |
| **UI Jank** | التقطيع والتهنيج اللي بتشوفه في السكرول والأنيميشن لما الفريم يتأخر عن ميعاده. |

## 4. تشبيه من الشارع وحياتنا (Real-Life Analogy)
تخيل نفسك رايح **مطعم برجر عليه زحمة موت**:
- **الـ Blocking:** تقف مسمّر قدام الكاشير ومتتحركش ولا تسيب اللي وراك يطلب لحد ما الساندوتش يتشوي ويطلعلك! المحل كله هيقف ويتخانق معاك.
- **الـ Non-Blocking (`Future` + `await`):** الكاشير يديك **جهاز النداء الصغير (Buzzer)** — ده الـ **Pending `Future`** — فتقعد على الترابيزة وتسيب الطابور يمشي لحد ما الجهاز يرنّ.
- **ورا بعض (`Sequential`) ولا سوا (`Future.wait`)؟** لو طلبت البرجر واستنيت ساعة لما يطلع، وبعدها قمت تطلب البطاطس من أول وجديد، هتاخد ضعف الوقت! إنما لو طلبتهم سوا على نفس التذكرة (**`Future.wait`**)، المطبخ هيسوّي الاتنين مع بعض!
- **ليه `async` مش بتعيّن طباخ تاني؟** لو الأكلة دي محتاجة إنك **إنت بنفسك** تقف تخرّط 500 بصلة (**CPU-bound**)، لو حطوا في جيبك 100 جهاز نداء برضه إيدك محبوسة وبتخرّط!

## 5. شرح من الصفر خالص على الهادي (Beginner Explanation)
أي **`Future<T>`** في الدنيا ليه حالة من 3 مفيش غيرهم:
1. **Pending (لسه مستني):** النتيجة لسه في السكة.
2. **Completed with Value (نجح):** جاب النتيجة من نوع `T`.
3. **Completed with Error (فشل):** وقع وجاب معاه Error.

**أكبر إشاعة غلط عند المبتدئين عن `async`:**
لما تكتب `async` جنب اسم دالة:
- هي **مش** بتروح تشتغل على Thread تاني في الخلفية!
- هي **مش** بتستنى وتأجل نفسها من أول سطر!
- الحقيقة إن **كل السطور اللي قبل أول `await` بتشتغل فوراً في نفس الثانية بشكل Synchronous**!
- أول ما تخبط في `await` على `Future` لسه مخلصش، ساعتها بس الدالة **بتقف شوية (`suspend`)** وتدي للي ناداها بون فاضي (`Future`) وتقوله *"كمل شغلك وإرسم الشاشة لحد ما أخلص"*.

## 6. تعالى نمشي ورا الكود سطر بسطر (Step-by-Step Execution)
افتح مثال [`ex01_future_lifecycle_and_await.dart`](../../examples/02_async_await/ex01_future_lifecycle_and_await.dart) وتعال نمشي وراه:
1. `main()` تطبع: `'1. main: calling fetchProfile()'`.
2. تنادي `fetchProfile()` — الجزء اللي قبل `await` يشتغل **في ساعتها** ويطبع: `'2. fetchProfile: started synchronously before first await'`.
3. `fetchProfile()` تخبط في `await Future.delayed(20ms)`، فتقف هنا وترجع فوراً بون فاضي (`pendingFuture`) للـ `main()`.
4. `main()` تستلمه وتطبع: `'3. main: received pending Future immediately'`.
5. `main()` تخبط في `await pendingFuture` وتقعد تستنى الـ 20ms.
6. أول ما الـ 20ms يخلصوا: `fetchProfile()` تكمل وتطبع `'4. fetchProfile: resumed after await'` وترجع `'Profile(Fares)'` فتقفل البون بالنجاح.
7. `main()` تكمل وتطبع: `'5. main: awaited result -> Profile(Fares)'`.

ولو `fetchProfile(shouldFail: true)` رمت `FormatException`، البون بيتقفل كـ Error والـ `try / catch` بيمسكه بكل شياكة!

## 7. إيه اللي بيحصل تحت الكبوت؟ (Internal Technical Behavior)
- **إيه اللي مضمون في اللغة وإيه تفاصيل الـ Runtime؟**
  - **مضمون في Dart:** الكود اللي قبل أول `await` هيشتغل فوراً على نفس الـ Isolate، و`await` بتوقف الدالة من غير ما تقفّل الـ Isolate.
  - **تفاصيل مهمة في `Future.wait`:** الكومبايلر بيحول الدالة الـ `async` لآلة حالات (State Machine) شغالة على الـ Microtask Queue. وخد بالك من حتة بتوقع ناس كتير: جوه كود Dart الرسمي، **`Future.wait` عندها `eagerError = false` افتراضياً!** يعني لو واحدة من 3 طلبات باظت بعد 10ms والتانية بتاخد ثانية، `Future.wait` هتستنى الثانية تخلص قبل ما ترميلك الـ Error، إلا لو إنت كتبت `eagerError: true`.
- **الحاجات اللي بنشغلها ومش بنستناها (`unawaited`):**
  - لو ناديت دالة `async` من غير `await` (زي إنك تبعت Log للسيرفر ومش فارق معاك الرد)، اللي قبل أول `await` هيشتغل فوراً، والباقي يخلص بعدين. بس اوعى تضرب Error جواها من غير `try/catch` عشان هيهرب ويبقى Uncaught Error! ولو قاصد متستناش، لفها بـ `unawaited(...)` من `dart:async`.

## 8. نزوّد العيار حبة (Intermediate & Advanced)
### ورا بعض (`Sequential`) ولا سوا (`Future.wait`)؟
- **ورا بعض (`await a(); await b();`):** `b()` مش بتتحرك أصلاً غير لما `a()` تخلص. الوقت = وقت الاتنين على بعض. اعملها بس لو `b()` محتاجة النتيجة اللي جاية من `a()`.
- **سوا (`Future.wait([a(), b()])`):** الاتنين بيطلعوا من البوابة في نفس اللحظة. الوقت = وقت أبطأ واحدة فيهم بس، والنتايج بترجع بنفس ترتيب الليستة.

### ليه `async` مبتنقذش الشاشة من التقطيع لو الشغل تقيل؟
لأن `async`/`await` كلهم قاعدين في **نفس أوضة الـ Main Isolate** اللي بترسم الشاشة!
- في شغل النت (**I/O-bound**): الـ Main Isolate بيبقى فاضي وقت ما السيرفر بيرد، فبيرسم الفريمات عادي.
- في شغل الحسابات (**CPU-bound**): اللوب بيمسك الـ Main Isolate ومبيسيبهوش لحظة!
ساعتها الشاشة تفوّت ميعاد الفريم (**Frame Budget**):
- شاشة **60 Hz** ← قدامك `1000 / 60` ≈ **16.67 ms** للفريم.
- شاشة **90 Hz** ← قدامك `1000 / 90` ≈ **11.11 ms** للفريم.
- شاشة **120 Hz** ← قدامك `1000 / 120` ≈ **8.33 ms** للفريم.

يعني لو دالة `async` فيها حسابات خدت 40 ms، ده يوقّع حوالي 5 فريمات ورا بعض على موبايل 120 Hz وعين اليوزر تشوف **Jank** واضح زي الشمس!

## 9. رسمة تلم الدنيا في ثانيتين (Mermaid Diagrams & Timelines)

```mermaid
stateDiagram-v2
    [*] --> Pending: "نداء دالة async أو إنشاء Future"
    Pending --> CompletedValue: "رجّعت قيمة T"
    Pending --> CompletedError: "رمت Error"
    CompletedValue --> [*]
    CompletedError --> [*]
```

```mermaid
sequenceDiagram
    participant Main as Main Isolate
    participant A as fetchEndpoint(UserProfile, 40ms)
    participant B as fetchEndpoint(Notifications, 40ms)

    Note over Main,B: ورا بعض Sequential (~80ms)
    Main->>A: ابدأ
    A-->>Main: UserProfile (40ms)
    Main->>B: ابدأ
    B-->>Main: Notifications (80ms)

    Note over Main,B: سوا مع بعض Future.wait (~40ms)
    Main->>A: ابدأ
    Main->>B: ابدأ
    A-->>Main: UserProfile (40ms)
    B-->>Main: Notifications (40ms)
```

## 10. أمثلة صغننة تجربها بإيدك (Small Runnable Examples)
- **المثال 01:** [`examples/02_async_await/ex01_future_lifecycle_and_await.dart`](../../examples/02_async_await/ex01_future_lifecycle_and_await.dart) — حالات الـ Future واللي بيشتغل قبل `await` و `unawaited`.
- **المثال 02:** [`examples/02_async_await/ex02_sequential_vs_concurrent.dart`](../../examples/02_async_await/ex02_sequential_vs_concurrent.dart) — فرق الوقت بين Sequential و `Future.wait`.
- **المثال 03:** [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) — انتظار I/O قصاد حبس CPU وحسابات 60/90/120 Hz.

## 11. المثال الكبير على بعضه (Complete Practical Example)
شوف الكود ده من [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart):

```dart
import 'dart:async';
import 'package:dart_engineering_lab/frame_budget.dart';

Future<void> nonBlockingIoWait() async {
  await Future<void>.delayed(const Duration(milliseconds: 45));
}

Future<int> cpuWorkMarkedAsync(int limit) async {
  return countPrimesUpTo(limit);
}

Future<void> main() async {
  for (final hz in [60, 90, 120]) {
    print('  $hz Hz -> ${frameBudgetMs(hz).toStringAsFixed(2)} ms/frame');
  }
  // وقت nonBlockingIoWait تايمر الفريمات بيعد ticks عادي.
  // وقت cpuWorkMarkedAsync(300000) التايمر بيجيب 0 ticks عشان الـ Main محبوس!
}
```

## 12. لما تشغّله هيطبع إيه وليه؟ (Expected Output)
لما تشغل [`ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) (الوقت بالمللي بيفرق حاجة بسيطة حسب جهازك):

```text
Flutter Frame Budgets:
  60 Hz -> 16.67 ms/frame
  90 Hz -> 11.11 ms/frame
  120 Hz -> 8.33 ms/frame
I/O-bound await allowed 4 frame ticks while waiting.
CPU-bound async blocked Main Isolate for 48 ms (primes: 25997, ticks during loop: 0 -> jank!).
```

**ليه؟**
- في الأولى (`await Future.delayed`) الدالة مريحة وسايبة الـ Event Loop فاضي، فالتايمر لحق يعد 4 مرات.
- في التانية (`cpuWorkMarkedAsync`) حتى مع كلمة `async`، اللوب حبس الأوضة 48 ms ومسمحش ولا لـ tick واحدة تشتغل في النص!

## 13. بنشوف الكلام ده فين في شغل Flutter بجد؟ (Real-World Flutter Use Cases)
- **شاشة الهوم (Home Screen):** عندك 3 طلبات API ملهمش دعوة ببعض (بروفايل، إشعارات، عروض) — تشغلهم بـ `Future.wait` عشان اليوزر ميستناش مجموع التلاتة.
- **إظهار اللودينج في ساعتها:** لما تكتب `isLoading = true` أو `emit(LoadingState())` قبل أول `await` في دالة `async`، بتحصل فوراً عشان اللي قبل أول `await` ده Sync!
- **تشخيص تقطيع السكرول:** لو بتفك JSON كبير جوه دالة `async` عادية، ده بياكل الـ `8.33 ms` على موبايلات 120 Hz فلازم تنقله لـ Isolate (الوحدة 04).

## 14. امتى تشتغل بيه وامتى تهرب منه؟ (When to Use & When Not to Use)
- **اشتغل بـ `async` / `await`:** في كل طلبات الشبكة، الداتا بيز، الملفات، والتايمرز.
- **اشتغل بـ `Future.wait`:** لما كذا عملية I/O مستقلة عن بعض.
- **اهرب من `async` لوحدها:** لما يكون الشغل طحن CPU — ده مكانه `Isolate` (الوحدة 04).

## 15. كماين وغلطات مشهورة الناس بتقع فيها (Common Mistakes & Misconceptions)
1. **تفتكر إن `async` بتفتح Thread جديد:** غلط! كله في نفس الـ Main Isolate واللي قبل أول `await` بيشتغل فوراً.
2. **تنسى `await`:** الدالة اللي بتنادي هتكمل قبل ما النتيجة تيجي وممكن الـ Error يضيع.
3. **تبعت 1000 ريكويست مع بعض في `Future.wait`:** هتعمل ضغط وتاخد بلوك من السيرفر؛ قسّمهم مجموعات صغيرة.
4. **تفتكر إن `Future.wait` بيضرب في نفس الثانية لو واحدة فشلت أو بيلغي الباقي:** لأ، `eagerError` افتراضياً `false`، واللي بدأ بيكمل عادي.

## 16. طب والأداء والسرعة؟ (Performance Considerations)
- `async`/`await` خفيفة جداً وممتازة في الـ I/O.
- خليك دايماً تحت `8.33 ms` على الـ Main Isolate عشان موبايلات 120 Hz متشتكيش.

## 17. بيفرق من الموبايل للويب؟ (Platform-Specific Limitations)
- سواء على الموبايل أو الكمبيوتر أو الويب، `async`/`await` شغالة على Event Loop واحد من غير Threads جديدة. على الويب أي لوب تقيل جوه `async` بيجمد التاب بنفس الطريقة.

## 18. نصايح ع السريع عشان كودك يطلع نضيف (Best Practices)
- امسك أخطاءك دايماً بـ `try / on ExceptionType catch` حوالين الـ `await`.
- لو قاصد متستناش Future، اكتب `unawaited(...)` وعالج أخطاءه جواه.
- جمّع طلبات الـ I/O المستقلة بـ `Future.wait`.

## 19. أسئلة إنترفيو وإزاي ترد زي البرنس (Interview Questions)

### س1: الدالة الـ `async` بتقف امتى بالظبط، وإيه الجزء اللي بيشتغل Sync؟
- **الرد اللي يكسبك:** "أول ما تنادي دالة `async`، كل السطور اللي قبل أول `await` بتشتغل **فوراً بشكل synchronous** على نفس الـ Isolate. أول ما تخبط في `await` على `Future` لسه مخلصش، بتقف مؤقتاً وترجع `Future` لسه Pending عشان الـ Event Loop يكمل شغله لحد ما النتيجة ترجع."
- **رد غلط ناس كتير بتقوله:** *"كلمة `async` بتأجل الدالة كلها للـ Event Queue أو توديها Thread تاني."* ← غلط، أول حتة قبل `await` بتشتغل لحظياً في نفس الثانية.

### س2: ليه لو حطيت `jsonDecode` لملف تقيل بياخد 50 ms جوه `Future(() => ...)` برضه شاشة Flutter هتقطّع؟
- **الرد اللي يكسبك:** "لأن `Future(...)` بتحطه في طابور الـ Event Queue بتاع **نفس الـ Main Isolate**. أول ما يشتغل هيمسك البروسيسور 50 ms متواصلين فيعدّي ميزانية الفريم بتاعة 60 Hz (`16.67 ms`) و 120 Hz (`8.33 ms`) ويعمل Jank."
- **رد غلط ناس كتير بتقوله:** *"`Future(...)` بيشغله في الخلفية والفريمات بتترسم عادي."* ← غلط، الـ `Future` مش بيعمل Isolate جديد.

## 20. تمرين تحله بإيدك + الحل في حتة تانية (Practical Exercises & Solutions)
- **التمرين:** [`exercises/02_async_await/concurrent_dashboard_exercise.dart`](../../exercises/02_async_await/concurrent_dashboard_exercise.dart)
- **الحل:** [`solutions/02_async_await/concurrent_dashboard_solution.dart`](../../solutions/02_async_await/concurrent_dashboard_solution.dart)
- **الاختبارات:** [`test/module_02_async_await_test.dart`](../../test/module_02_async_await_test.dart)

## 21. الزتونة في كلمتين (Key Takeaways)
- اللي قبل أول `await` بيشتغل Sync فوراً.
- `await` بتسيب الدور لغيرها؛ اللوب الثقيل بيكلبش في الدور.
- `Future.wait` للحاجات المستقلة (`eagerError` افتراضياً `false`).
- شغل الـ Main Isolate لازم يفضل تحت `16.67 ms` (60 Hz) و `8.33 ms` (120 Hz).

## 22. المصادر الرسمية (Official References)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
