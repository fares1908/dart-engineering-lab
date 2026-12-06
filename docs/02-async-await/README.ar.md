**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← اللي قبله: الدرس 01](../01-event-loop/README.ar.md) | [الرئيسية](../../README.ar.md) | [اللي بعده: الدرس 03 ←](../03-completer/README.ar.md)

# الدرس 02 — الـ Futures و `async` / `await` وليه الشاشة بتقطّع

## 1. هتتعلم إيه هنا؟ (Learning Objectives)
بعد ما تخلص الدرس ده هتفهم:
- الـ 3 حالات بتوع أي `Future<T>` (**لسه مستني Pending**، **خلص ورجّع قيمة**، **فشل ورمى Error**).
- إيه اللي بيتنفذ في الدالة الـ `async` **قبل** أول `await` وإيه اللي بيستنى **بعدها**.
- الفرق بين إنك تستنى دالة بـ `await` وبين إنك تسيبها شغالة من غير ما تقف تستناها (`unawaited`).
- امتى تمشي ورا بعض (`Sequential`) وامتى تشغلهم مع بعض بـ `Future.wait`.
- ليه `async` و `await` ممتازين مع النت والملفات (**I/O-bound**)، بس **مبيمنعوش تقطيع شاشة Flutter (Jank)** لو حطيت حسابات تقيلة (**CPU-bound**).
- إزاي تحسب ميزانية الفريم (**Frame Budget**) على شاشات **60 Hz** و **90 Hz** و **120 Hz**.

## 2. محتاج تبقى عارف إيه الأول؟ (Prerequisites)
- [الدرس 01 — الـ Event Loop وإزاي Dart بترتّب الكود](../01-event-loop/README.ar.md)

## 3. المصطلحات المهمة (Technical Terminology)
| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **`Future<T>`** | وصل استلام بيقولك فيه نتيجة من نوع `T` (أو مشكلة) هتوصل بعد شوية. |
| **Suspension (`await`)** | الدالة تركن شوية على جنب عند `await` وتسيب الشاشة وبقية الكود شغالين، ولما النتيجة توصل ترجع تكمل. |
| **Unawaited Future** | دالة `async` ناديتها ومستنيتهاش بـ `await` (بنلفها بـ `unawaited(...)` من `dart:async` عشان نوضح إننا قاصدين). |
| **I/O-Bound Operation** | شغل معظمه انتظار لرد من بره (نت، سيرفر، داتا بيز، ملفات، تايمر) والبروسيسور ساعتها مريح. |
| **CPU-Bound Operation** | شغل حسابات تقيل على البروسيسور نفسه (تشفير، فك JSON ضخم، ضغط صور، لوبات طويلة). |
| **Blocking vs. Non-Blocking** | **Blocking**: ماسك العامل وموقف الدنيا كلها؛ **Non-Blocking**: مريح ومش مأخر حد. |
| **Frame Budget** | الوقت المتاح لـ Flutter عشان يرسم صورة واحدة على الشاشة (`1000 / refreshRateHz` مللي ثانية) من غير ما العين تحس بتقطيع. |
| **UI Jank** | التقطيع والتهنيج اللي بتشوفه في السكرول والأنيميشن لما الفريم يتأخر عن ميعاده. |

## 4. تشبيه بسيط يقرب الفكرة (Real-Life Analogy)
تخيل نفسك في **مطعم برجر زحمة**:
- **الـ Blocking:** تقف مسمّر قدام الكاشير ومتتحركش ولا تسيب اللي وراك يطلب لحد ما الساندوتش يتشوي ويطلعلك.
- **الـ Non-Blocking (`Future` + `await`):** الكاشير يديك **جهاز النداء الصغير (Buzzer)** — ده الـ **Pending `Future`** — فتقعد على الترابيزة وتسيب الطابور يمشي لحد ما الجهاز يرن.
- لو طلبت البرجر واستنيته يجهز قبل ما تطلب البطاطس، هتستنى مرتين. لو طلبت البطاطس بعد البرجر على طول، وقت التحضير ممكن يتداخل. `Future.wait` زي إنك تستنى لحد ما الطلبين يجهزوا.
- **ليه `async` مش بتعيّن طباخ تاني؟** لو الأكلة محتاجة إنك **إنت بنفسك** تقف تخرّط 500 بصلة (**CPU-bound**)، حتى لو معاك 100 جهاز نداء برضه إيدك محبوسة وبتخرّط.

**توقّع قبل ما تكمّل.** ناديت `load()` وبعدها على طول طبعت `caller`. جوّه `load()` بتطبع `start`، وتعمل `await Future<void>.value()`، وبعدها تطبع `end`. أنهي كلمة هتظهر آخر واحدة؟

<details>
<summary>شوف الإجابة</summary>

هتشوف `start`، بعدها `caller`، وفي الآخر `end`. حتى مع الـFuture الجاهز ده، الدالة بترجع تكمّل بعد `await` في وقت لاحق.

</details>

## 5. الفكرة من الصفر (Beginner Explanation)
أي **`Future<T>`** ليه حالة من 3:
1. **Pending (لسه مستني):** النتيجة لسه موصلتش.
2. **Completed with Value (نجح):** رجّع القيمة من نوع `T`.
3. **Completed with Error (فشل):** وقع وجاب معاه Error.

**أشهر غلطة عن `async`:**
لما تكتب `async` جنب دالة:
- هي **مش** بتروح تشتغل على Thread تاني في الخلفية.
- هي **مش** بتتأجل من أول سطر.
- الحقيقة إن **كل السطور اللي قبل أول `await` بتشتغل فوراً في نفس اللحظة بشكل Synchronous**!
- عند `await` الدالة بتقف مؤقتًا، واللي ناداها يقدر يكمّل شغله. حتى مع `await Future.value(42)`، الكود اللي بعد `await` بيكمّل بعدين.

## 6. الكود شغال إزاي خطوة بخطوة (Step-by-Step Execution)
افتح مثال [`ex01_future_lifecycle_and_await.dart`](../../examples/02_async_await/ex01_future_lifecycle_and_await.dart) وامشِ وراه:
1. `main()` تطبع: `'1. main: calling fetchProfile()'`.
2. تنادي `fetchProfile()` — الجزء اللي قبل `await` يشتغل **فوراً** ويطبع: `'2. fetchProfile: started synchronously before first await'`.
3. `fetchProfile()` تخبط في `await Future.delayed(20ms)`، فتقف هنا وترجع فوراً `pendingFuture` للـ `main()`.
4. `main()` تستلمه وتطبع: `'3. main: received pending Future immediately'`.
5. `main()` تخبط في `await pendingFuture` وتستنى الـ 20ms.
6. أول ما الـ 20ms يخلصوا: `fetchProfile()` تكمل وتطبع `'4. fetchProfile: resumed after await'` وترجع `'Profile(Fares)'` فتقفل البون بالنجاح.
7. `main()` تكمل وتطبع: `'5. main: awaited result -> Profile(Fares)'`.

ولو `fetchProfile(shouldFail: true)` رمت `FormatException`، البون بيتقفل كـ Error والـ `try / catch` بيمسكه عادي.

## 7. إيه اللي بيحصل جوه Dart؟ (Internal Technical Behavior)
- **توقيت التنفيذ وتجميع النتايج**
  - **مضمون في Dart:** الكود اللي قبل أول `await` هيشتغل فوراً على نفس الـ Isolate، و`await` بتوقف الدالة من غير ما تقفّل الـ Isolate.
  - افتراضيًا، لو طلب فشل، `Future.wait` بتستنى باقي الطلبات تخلص وبعدين ترجع أول خطأ. مع `eagerError: true` الخطأ بيوصل بدري، وباقي الطلبات بتكمّل.
- **الحاجات اللي بنشغلها ومش بنستناها (`unawaited`):**
  - لو ناديت دالة `async` من غير `await` (زي إنك تبعت Log للسيرفر ومش فارق معاك الرد)، اللي قبل أول `await` هيشتغل فوراً، والباقي يخلص بعدين. بس لازم تمسك أي Error جواها بـ `try/catch` عشان ميهربش ويبقى Uncaught Error. ولو قاصد متستناش، لفها بـ `unawaited(...)` من `dart:async`.

## 8. تفاصيل أعمق شوية (Intermediate & Advanced)
### ورا بعض (`Sequential`) ولا سوا (`Future.wait`)؟
- **ورا بعض (`await a(); await b();`):** `b()` مش بتبدأ أصلاً غير لما `a()` تخلص. الوقت = مجموع الاتنين. استخدمها بس لو `b()` محتاجة نتيجة `a()`.
- في `Future.wait([a(), b()])` بننادي `a()` الأول، وبمجرد ما ترجع الـFuture بتاعها بننادي `b()`. وقت انتظار الـI/O ممكن يتداخل، و`Future.wait` بتجمع النتايج بنفس ترتيب الليستة. لو `a()` فيها حسابات تقيلة قبل أول `await`، استدعاء `b()` هيتأخر.

### ليه `async` مبتمنعش التقطيع في الشغل التقيل؟
لأن `async`/`await` كلهم شغالين في **نفس الـ Main Isolate** اللي بيرسم الشاشة:
- في شغل النت (**I/O-bound**): الـ Main Isolate فاضي وقت الانتظار فبيرسم الفريمات عادي.
- في شغل الحسابات (**CPU-bound**): اللوب بيمسك الـ Main Isolate ومبيسيبهوش غير لما يخلص.
ساعتها الشاشة تفوّت الـ **Frame Budget**:
- شاشة **60 Hz** ← قدامك `1000 / 60` ≈ **16.67 ms** للفريم.
- شاشة **90 Hz** ← قدامك `1000 / 90` ≈ **11.11 ms** للفريم.
- شاشة **120 Hz** ← قدامك `1000 / 120` ≈ **8.33 ms** للفريم.

يعني لو دالة `async` فيها حسابات خدت 40 ms، هتوقع حوالي 5 فريمات ورا بعض على موبايل 120 Hz ويحصل **Jank** واضح.

## 9. رسومات توضيحية (Mermaid Diagrams & Timelines)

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

## 10. أمثلة صغيرة تقدر تشغلها (Small Runnable Examples)
- **المثال 01:** [`examples/02_async_await/ex01_future_lifecycle_and_await.dart`](../../examples/02_async_await/ex01_future_lifecycle_and_await.dart) — حالات الـ Future واللي بيشتغل قبل `await` و `unawaited`.
- **المثال 02:** [`examples/02_async_await/ex02_sequential_vs_concurrent.dart`](../../examples/02_async_await/ex02_sequential_vs_concurrent.dart) — فرق الوقت بين Sequential و `Future.wait`.
- **المثال 03:** [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) — انتظار I/O قصاد حبس CPU وحسابات 60/90/120 Hz.

## 11. مثال عملي كامل (Complete Practical Example)
مقتطف من [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart):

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
  // وقت cpuWorkMarkedAsync(300000) التايمر بيجيب 0 ticks عشان الـ Main محبوس.
}
```

## 12. المخرجات المتوقعة وسببها (Expected Output)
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
- في الأولى (`await Future.delayed`) الدالة سايبة الـ Event Loop فاضي، فالتايمر لحق يعد 4 مرات.
- في التانية (`cpuWorkMarkedAsync`) حتى مع كلمة `async`، اللوب حبس الـ Main Isolate 48 ms ومسمحش ولا لـ tick واحدة تشتغل في النص.

## 13. بنشوف ده فين في مشاريع Flutter؟ (Real-World Flutter Use Cases)
- **شاشة الهوم.** ابدأ طلبات البروفايل والإشعارات والعروض من غير ما تستنى نتيجة كل طلب قبل اللي بعده. استخدم `Future.wait` عشان تعرض الشاشة لما كل البيانات توصل.
- **إظهار اللودينج فوراً:** لما تكتب `isLoading = true` أو `emit(LoadingState())` قبل أول `await` في دالة `async`، بتحصل فوراً عشان اللي قبل أول `await` ده Sync.
- **تشخيص تقطيع السكرول:** لو بتفك JSON كبير جوه دالة `async` عادية، ده بياكل الـ `8.33 ms` على موبايلات 120 Hz فلازم تنقله لـ Isolate (الدرس 04).

## 14. امتى تستخدمه وامتى لأ؟ (When to Use & When Not to Use)
- **استخدم `async` / `await`:** في كل طلبات الشبكة، الداتا بيز، الملفات، والتايمرز.
- **استخدم `Future.wait`:** لما كذا عملية I/O مستقلة عن بعض.
- **متعتمدش على `async` لوحدها:** لما يكون الشغل طحن CPU — ده مكانه `Isolate` (الدرس 04).

## 15. أشهر الغلطات (Common Mistakes & Misconceptions)
1. **تفتكر إن `async` بتفتح Thread جديد:** غلط، كله في نفس الـ Main Isolate واللي قبل أول `await` بيشتغل فوراً.
2. **تنسى `await`:** الدالة اللي بتنادي هتكمل قبل ما النتيجة تيجي وممكن الـ Error يضيع.
3. **تبعت 1000 ريكويست مع بعض في `Future.wait`:** هتعمل ضغط وتاخد بلوك من السيرفر؛ قسّمهم مجموعات صغيرة.
4. **تفتكر إن `Future.wait` بيضرب في نفس الثانية لو واحدة فشلت أو بيلغي الباقي:** لأ، `eagerError` افتراضياً `false`، واللي بدأ بيكمل عادي.

## 16. الأداء والسرعة (Performance Considerations)
- `async`/`await` خفيفة جداً وممتازة في الـ I/O.
- خليك دايماً تحت `8.33 ms` على الـ Main Isolate عشان موبايلات 120 Hz متقطّعش.

## 17. الفرق بين الموبايل والويب (Platform-Specific Limitations)
- سواء على الموبايل أو الكمبيوتر أو الويب، `async`/`await` شغالة على Event Loop واحد من غير Threads جديدة. على الويب أي لوب تقيل جوه `async` بيجمد التاب بنفس الطريقة.

## 18. نصايح لشغل نضيف (Best Practices)
- امسك أخطاءك دايماً بـ `try / on ExceptionType catch` حوالين الـ `await`.
- لو قاصد متستناش Future، اكتب `unawaited(...)` وعالج أخطاءه جواه.
- جمّع طلبات الـ I/O المستقلة بـ `Future.wait`.

## 19. أسئلة إنترفيو وإجاباتها (Interview Questions)

### س1: الدالة الـ `async` بتقف امتى بالظبط، وإيه الجزء اللي بيشتغل Sync؟
- **الإجابة الصح:** "أول ما تنادي دالة `async`، كل السطور اللي قبل أول `await` بتشتغل **فوراً بشكل synchronous** على نفس الـ Isolate. أول ما تخبط في `await` على `Future` لسه مخلصش، بتقف مؤقتاً وترجع `Future` لسه Pending عشان الـ Event Loop يكمل شغله لحد ما النتيجة ترجع."
- **غلط مشهور وليه غلط:** *"كلمة `async` بتأجل الدالة كلها للـ Event Queue أو توديها Thread تاني."* ← غلط، أول حتة قبل `await` بتشتغل لحظياً في نفس الثانية.

### س2: ليه لو حطيت `jsonDecode` لملف تقيل بياخد 50 ms جوه `Future(() => ...)` برضه شاشة Flutter هتقطّع؟
- **الإجابة الصح:** "لأن `Future(...)` بتحطه في طابور الـ Event Queue بتاع **نفس الـ Main Isolate**. أول ما يشتغل هيمسك البروسيسور 50 ms متواصلين فيعدّي ميزانية الفريم بتاعة 60 Hz (`16.67 ms`) و 120 Hz (`8.33 ms`) ويعمل Jank."
- **غلط مشهور وليه غلط:** *"`Future(...)` بيشغله في الخلفية والفريمات بتترسم عادي."* ← غلط، الـ `Future` مش بيعمل Isolate جديد.

## 20. تمرين تحله بإيدك (والحل منفصل) (Practical Exercises & Solutions)
- **التمرين:** [`exercises/02_async_await/concurrent_dashboard_exercise.dart`](../../exercises/02_async_await/concurrent_dashboard_exercise.dart)
- **الحل:** [`solutions/02_async_await/concurrent_dashboard_solution.dart`](../../solutions/02_async_await/concurrent_dashboard_solution.dart)
- **الاختبارات:** [`test/module_02_async_await_test.dart`](../../test/module_02_async_await_test.dart)

## 21. الخلاصة السريعة (Key Takeaways)
- اللي قبل أول `await` بيشتغل Sync فوراً.
- `await` بتسيب الدور لغيرها؛ اللوب الثقيل بيحبس الدور.
- `Future.wait` للحاجات المستقلة (`eagerError` افتراضياً `false`).
- شغل الـ Main Isolate لازم يفضل تحت `16.67 ms` (60 Hz) و `8.33 ms` (120 Hz).

## 22. المصادر الرسمية (Official References)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
