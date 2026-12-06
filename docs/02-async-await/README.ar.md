**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← السابق: الوحدة 01](../01-event-loop/README.ar.md) | [الصفحة الرئيسية](../../README.ar.md) | [التالي: الوحدة 03 ←](../03-completer/README.ar.md)

# الوحدة 02 — الـ Futures و `async` / `await`

## 1. أهداف التعلم (Learning Objectives)
بعد ما تخلص الوحدة دي هتكون قادر على:
- تشرح حالات الـ `Future<T>` التلاتة (**Pending**، **Completed with value**، **Completed with error**).
- تتتبع بالظبط إيه اللي بيتنفذ **قبل** أول `await` وإيه اللي بيتنفذ **بعده**.
- تفرق بين العمليات اللي معمولها `await` والعمليات الـ `unawaited` المقصودة.
- تختار صح بين الـ `await` المتتالي و `Future.wait` المتزامن.
- تشرح ليه `async`/`await` ممتاز مع الـ **I/O-bound** لكنه **مبيمنعش الـ Jank** لو الشغل **CPU-bound** على الـ Main Isolate.
- تحسب ميزانية الفريم (**Frame Budget**) على شاشات **60 Hz** و **90 Hz** و **120 Hz**.

## 2. المتطلبات السابقة (Prerequisites)
- [الوحدة 01 — حلقة الأحداث (Event Loop)](../01-event-loop/README.ar.md)

## 3. المصطلحات التقنية (Technical Terminology)
| المصطلح | الشرح البسيط |
| :--- | :--- |
| **`Future<T>`** | كائن بيمثل وعد بنتيجة هتوصل بعد شوية من نوع `T` أو Error. |
| **Suspension (`await`)** | توقيف مؤقت للدالة الـ `async` عشان تسيب الـ Event Loop يكمل شغل تاني من غير ما توقف الـ Thread، وترجع تكمل لما الـ `Future` يخلص. |
| **Unawaited Future** | عملية `async` بدأتها من غير ما تكتب قدامها `await` (بنعلّم عليها بـ `unawaited(...)` من `dart:async` لو قاصدين كده). |
| **I/O-Bound Operation** | شغل معظمه انتظار لرد من بره (إنترنت، قاعدة بيانات، ملفات، تايمر) والبروسيسور ساعتها فاضي. |
| **CPU-Bound Operation** | شغل تقيل على البروسيسور نفسه (حسابات، تشفير، فك JSON ضخم، معالجة صور). |
| **Blocking vs. Non-Blocking** | الـ Blocking بيحبس الـ Thread ومبيسيبش غيره يشتغل؛ إنما Non-Blocking بيسيب الدور للـ Event Loop وقت الانتظار. |
| **Frame Budget** | أقصى وقت مسموح لـ Flutter يرسم فيه فريم واحد (`1000 / refreshRateHz` مللي ثانية) قبل ما الشاشة تقطّع. |
| **UI Jank** | التقطيع أو التهنيج اللي اليوزر بيحسه لما فريمات الأنيميشن تقع بسبب تأخير في الـ Main Isolate. |

## 4. تشبيه من الحياة الواقعية (Real-Life Analogy)
تخيل إنك بتطلب أكل في مطعم:
- **Blocking:** تقف متجمد قدام الكاشير ومش بتمشي ولا تسيب غيرك يطلب لحد ما الساندوتش يجهز!
- **Non-Blocking (`Future` + `await`):** الكاشير يديك **جهاز نداء (Buzzer)** — ده الـ **Pending `Future`** — فتروح تقعد وتسيب الطابور يمشي لحد ما الجهاز يرن.
- **Sequential مقابل `Future.wait`:** لو طلبت البرجر واستنيته يخلص، وبعدين رحت تطلب البطاطس، هتاخد مجموع الوقتين. لو طلبت الاتنين مع بعض في نفس الورقة (`Future.wait`)، المطبخ يجهز الاتنين في نفس الوقت!
- **ليه `async` مش Thread جديد:** لو الطلب بتاعك معناه إنك *إنت بنفسك* هتقف تخرّط 500 بصلة (**CPU-bound**)، وجود جهاز نداء مش هيجيبلك طباخ تاني — إيدك لسه مشغولة!

## 5. الشرح للمبتدئين (Beginner Explanation)
أي **`Future<T>`** ليه واحدة من 3 حالات:
1. **Uncompleted (Pending):** لسه شغال والنتيجة موصلتش.
2. **Completed with Value:** خلص بنجاح ومعاه قيمة من نوع `T`.
3. **Completed with Error:** فشل ومعاه Error و StackTrace.

لما تكتب `async` على دالة:
- الدالة دي **دايماً** بترجع `Future`.
- هي **مش** بتروح Thread تاني ولا بتتأجل من أول سطر!
- كل السطور اللي **قبل أول `await`** بتشتغل **فوراً بشكل Synchronous** لحظة ما تنادي الدالة.
- أول ما توصل لـ `await` على `Future` لسه مخلصش، الدالة بتقف مؤقتاً (**suspend**)، وترجع `Future` فاضي للي ناداها عشان الـ Event Loop يكمل شغله عادي.

## 6. تتبع التنفيذ خطوة بخطوة (Step-by-Step Execution)
امشِ مع `fetchProfile()` في `ex01_future_lifecycle_and_await.dart`:
1. `main()` بتطبع `'1. main: calling fetchProfile()'`.
2. `fetchProfile()` بتبدأ **Synchronous** وتطبع فوراً `'2. fetchProfile: started synchronously before first await'`.
3. أول ما توصل لـ `await Future.delayed(...)`، بتقف مؤقتاً وترجع `Future<String>` لسه Pending للـ `main()`.
4. `main()` تستلمه في `pendingFuture` وتطبع `'3. main: received pending Future immediately'`.
5. `main()` توصل لـ `await pendingFuture` فتقف هي كمان مستنية الـ 20ms يخلصوا.
6. التايمر يخلص ← `fetchProfile()` تكمل وتطبع `'4. fetchProfile: resumed after await'` وترجع `'Profile(Fares)'` فتقفل `pendingFuture`.
7. `main()` ترجع تكمل وتطبع `'5. main: awaited result -> Profile(Fares)'`.

## 7. السلوك الداخلي في وقت التشغيل (Internal Technical Behavior)
- **ضمانات اللغة مقابل تفاصيل الـ Runtime:**
  - **ضمان اللغة:** Dart بتضمن إن الدالة الـ `async` بتتنفذ synchronous لحد أول `await`، وإن `await` بتوقف الدالة من غير ما تحبس الـ Isolate.
  - **تفاصيل الـ Runtime:** الكومبايلر بيحوّل الدالة الـ `async` لـ State Machine بتعتمد على listeners جوه `_Future` وجدولة microtasks جوه الـ `Zone`. خلي بالك كمان إن `Future.wait` القيمة الافتراضية فيها لـ **`eagerError` هي `false`** — يعني لو واحدة فشلت، `Future.wait` بتستنى الباقيين يخلصوا قبل ما ترمي أول Error، إلا لو إنت بعتّ `eagerError: true`.
- **العمليات الـ `unawaited`:**
  - لو ناديت دالة `async` من غير `await`، الجزء اللي قبل أول `await` لسه هيشتغل فوراً، والباقي هيكمل بعدين لوحده. ولو رمى Error ومفيش حد ماسكه، هيهرب كـ Uncaught Error للـ `Zone`! استخدم `unawaited(...)` من `dart:async` بس لما تكون قاصد fire-and-forget ومتأكد إن الأخطاء ممسوكة جواها.

## 8. الشرح المتوسط والمتقدم (Intermediate & Advanced Explanations)
### التنفيذ المتتالي مقابل المتزامن (Sequential vs. Concurrent)
- **المتتالي (`await a(); await b();`):** `b()` مش بتبدأ أصلاً غير لما `a()` تخلص. الوقت الكلي ≈ `وقت a + وقت b`. بنعمله بس لو `b()` محتاجة نتيجة `a()`.
- **المتزامن (`Future.wait([a(), b()])`):** الاتنين بيتنادوا قبل الـ `await` فبيبدأوا انتظارهم مع بعض. الوقت الكلي ≈ `أبطأ واحدة فيهم`، والـ `Future.wait` بترجع النتايج بنفس ترتيب الليستة اللي دخلت بيها.

### ليه `async` مبيمنعش الـ Jank في الشغل التقيل على الـ CPU؟
لأن `async`/`await` مجرد تنظيم للشغل على **نفس الـ Main Isolate**. هو ممتاز في **I/O-bound** عشان وقت انتظار السيرفر أو الديسك، الـ Event Loop بيكون فاضي ويرسم الفريمات.

إنما لو حطيت حسابات **CPU-bound** جوه دالة `async`، اللوب هيفضل ماسك الـ Main Isolate ومش هيرجع للـ Event Loop غير لما يخلص! وساعتها هتعدي الـ **Frame Budget**:
- **60 Hz:** `1000 / 60` ≈ **16.67 ms** لكل فريم
- **90 Hz:** `1000 / 90` ≈ **11.11 ms** لكل فريم
- **120 Hz:** `1000 / 120` ≈ **8.33 ms** لكل فريم

أي شغل synchronous ياخد أكتر من `8.33 ms` على موبايل 120 Hz هيوقّع فريمات ويعمل **Jank** واضح!

## 9. الرسوم التوضيحية والخط الزمني (Mermaid Diagrams & Timelines)

```mermaid
stateDiagram-v2
    [*] --> Pending: "تم استدعاء دالة async أو إنشاء Future"
    Pending --> CompletedValue: "ترجع قيمة T"
    Pending --> CompletedError: "ترمي Error"
    CompletedValue --> [*]
    CompletedError --> [*]
```

```mermaid
sequenceDiagram
    participant Main as Main Isolate
    participant A as fetchEndpoint(UserProfile, 40ms)
    participant B as fetchEndpoint(Notifications, 40ms)

    Note over Main,B: متتالي Sequential (~80ms)
    Main->>A: ابدأ
    A-->>Main: UserProfile (40ms)
    Main->>B: ابدأ
    B-->>Main: Notifications (80ms)

    Note over Main,B: متزامن Future.wait (~40ms)
    Main->>A: ابدأ
    Main->>B: ابدأ
    A-->>Main: UserProfile (40ms)
    B-->>Main: Notifications (40ms)
```

## 10. أمثلة صغيرة قابلة للتشغيل (Small Runnable Examples)
- **المثال 01:** [`examples/02_async_await/ex01_future_lifecycle_and_await.dart`](../../examples/02_async_await/ex01_future_lifecycle_and_await.dart) — حالات الـ Future والتنفيذ قبل أول `await` و `unawaited`.
- **المثال 02:** [`examples/02_async_await/ex02_sequential_vs_concurrent.dart`](../../examples/02_async_await/ex02_sequential_vs_concurrent.dart) — مقارنة التوقيت بين Sequential و `Future.wait`.
- **المثال 03:** [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) — انتظار I/O مقابل حبس CPU وحسابات 60/90/120 Hz.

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
  // التايمر يشتغل بسلاسة وقت nonBlockingIoWait()،
  // لكن هيجيب 0 ticks وقت cpuWorkMarkedAsync(300000)!
}
```

## 12. المخرجات المتوقعة (Expected Output)
عند تشغيل [`ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) (الأرقام الزمنية تقريبية حسب سرعة جهازك):

```text
Flutter Frame Budgets:
  60 Hz -> 16.67 ms/frame
  90 Hz -> 11.11 ms/frame
  120 Hz -> 8.33 ms/frame
I/O-bound await allowed 4 frame ticks while waiting.
CPU-bound async blocked Main Isolate for 48 ms (primes: 25997, ticks during loop: 0 -> jank!).
```

## 13. استخدامات حقيقية في Flutter (Real-World Flutter Use Cases)
- **تحميل شاشة الرئيسية (Home Screen):** تحميل بيانات المستخدم والإشعارات والبانرات مع بعض بـ `Future.wait` بدل استدعائهم واحد ورا التاني.
- **تهيئة الـ Loading State:** لما تكتب `emit(LoadingState())` أو `isLoading = true` قبل أول `await` في دالة `async`، بتشتغل فوراً وتظهر اللودينج في ساعتها.
- **تشخيص تقطيع السكرول (Jank):** لو فكيت JSON 10MB أو عملت فلترة تقيلة جوه دالة `async` على الـ Main Isolate، الشاشة هتتعدى ميزانية الـ `8.33 ms` على أجهزة 120 Hz وتقطع — وحلها تنقلها لـ Isolate (الوحدة 04).

## 14. متى تستخدمه ومتى لا تستخدمه (When to Use & When Not to Use)
- **استخدم `async` / `await`:** لطلبات الـ API والملفات وقواعد البيانات والمؤقتات.
- **استخدم `Future.wait`:** لما يكون عندك كذا عملية I/O مستقلة عن بعض.
- **متعتمدش على `async` لوحده:** في الشغل الـ CPU-bound التقيل — استخدم `Isolate` (الوحدة 04).

## 15. أخطاء ومفاهيم شائعة (Common Mistakes & Misconceptions)
1. **"كلمة `async` بتنقل الكود لـ Thread تاني."** ← غلط؛ كل حاجة على نفس الـ Isolate واللي قبل أول `await` بيشتغل فوراً.
2. **نسيان `await` بالغلط:** بيخلي الكود يكمل قبل ما الدالة تخلص أو يضيّع مسك الأخطاء.
3. **تشغيل `Future.wait` على آلاف الطلبات مرة واحدة:** ممكن يخنق الشبكة أو ياخد Rate Limit من السيرفر؛ قسّمهم على دفعات.
4. **افتراض إن `Future.wait` بتفشل فوراً أو بتلغي الباقيين تلقائياً:** `eagerError` افتراضياً `false`، والدوال اللي بدأت مش بتتلغي لوحدها.

## 16. اعتبارات الأداء (Performance Considerations)
- تكلفة إنشاء `Future` تافهة جداً مقارنة بوقت الشبكة، فدايماً اكتب كود نظيف بـ `async`/`await`.
- حافظ دايماً على إن أي كود synchronous في الـ Main Isolate يخلص في أقل من `8.33 ms` عشان شاشات 120 Hz.

## 17. القيود الخاصة بالمنصات (Platform-Specific Limitations)
- على الموبايل والويب الاتنين، `async`/`await` بينظموا الدور على نفس حلقة الأحداث الواحدة من غير ما يعملوا Threads جديدة. وعلى الويب، أي `while` loop تقيلة بتجمد تاب المتصفح بنفس الطريقة.

## 18. أفضل الممارسات (Best Practices)
- امسك الأخطاء حوالين `await` بـ `try` / `on ExceptionType catch`.
- لو قاصد تسيب Future يشتغل من غير انتظار، استخدم `unawaited(...)` وتأكد إن أخطاؤه متعالجة جواه.
- جمّع طلبات الـ I/O المستقلة بـ `Future.wait`.

## 19. أسئلة إنترفيو بالإجابات النموذجية (Interview Questions)

### س1: الدالة الـ `async` بتقف امتى بالظبط، وإيه الجزء اللي بيشتغل بشكل Synchronous؟
- **الإجابة النموذجية:** أول ما تنادي دالة `async`، كل السطور اللي قبل أول `await` بتشتغل **فوراً بشكل synchronous**. أول ما توصل لأول `await` على `Future` لسه مخلصش، الدالة بتقف مؤقتاً (`suspend`) وترجع `Future` لسه Pending للـ caller عشان الـ Event Loop يكمل شغله.
- **إجابة غلط شائعة وليه غلط:** *"إضافة `async` بتأجل الدالة كلها للـ Event Queue أو توديها Thread تاني."* ← غلط؛ اللي قبل أول `await` بيشتغل في نفس اللحظة على نفس الـ Isolate.

### س2: ليه لو حطيت `jsonDecode` لملف ضخم بياخد 50 ms جوه `Future(() => ...)` برضه شاشة Flutter هتقطّع؟
- **الإجابة النموذجية:** لأن `Future(...)` بتجدول الكود على الـ Event Queue بتاع **نفس الـ Main Isolate**. أول ما يبدأ، الـ `jsonDecode` هيمسك الـ CPU 50 ms متواصلين فيعدّي الـ frame budget بتاع 60 Hz (`16.67 ms`) و 120 Hz (`8.33 ms`) ويعمل Jank.
- **إجابة غلط شائعة وليه غلط:** *"`Future(...)` بيشغّل فك الـ JSON في الخلفية والفريمات بتترسم عادي."* ← غلط؛ الـ `Future` مش بيعمل Isolate ولا Thread جديد.

## 20. تمارين عملية وحلول منفصلة (Practical Exercises & Solutions)
- **التمرين:** [`exercises/02_async_await/concurrent_dashboard_exercise.dart`](../../exercises/02_async_await/concurrent_dashboard_exercise.dart)
- **الحل:** [`solutions/02_async_await/concurrent_dashboard_solution.dart`](../../solutions/02_async_await/concurrent_dashboard_solution.dart)
- **الاختبارات الآلية:** [`test/module_02_async_await_test.dart`](../../test/module_02_async_await_test.dart)

## 21. أهم النقاط المستخلصة (Key Takeaways)
- الكود قبل أول `await` بيشتغل synchronous فوراً.
- `await` بتسيب الدور من غير ما تحبس الـ Isolate؛ اللوب الثقيل هو اللي بيحبس الـ Isolate.
- استخدم `Future.wait` للـ I/O المستقل (`eagerError` افتراضياً `false`).
- حافظ على شغل الـ CPU في الـ Main Isolate تحت `16.67 ms` (60 Hz) و `8.33 ms` (120 Hz).

## 22. المراجع الرسمية (Official References)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)

