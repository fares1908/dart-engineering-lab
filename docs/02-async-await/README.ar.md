**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← اللي قبله: الوحدة 01](../01-event-loop/README.ar.md) | [الصفحة الرئيسية](../../README.ar.md) | [اللي بعده: الوحدة 03 ←](../03-completer/README.ar.md)

# الوحدة 02 — الـ Futures و `async` / `await` وميزانية الفريم

## 1. هتطلع بإيه من الدرس ده؟ (Learning Objectives)
بعد ما تخلص الدرس ده، هتفهم بإيدك وبوضوح:
- إيه هما الـ 3 حالات بتوع أي `Future<T>` (**لسه مستني Pending**، **نجح ورجّع قيمة**، **فشل ورمى Error**).
- إيه اللي بيشتغل في الدالة الـ `async` **قبل** أول `await` وإيه اللي بيشتغل **بعدها**.
- الفرق بين عملية تستناها بـ `await` وعملية تسيبها شغالة من غير انتظار (`unawaited`).
- امتى تشغّل الحاجات ورا بعض (`Sequential`) وامتى تشغّلهم سوا بـ `Future.wait`.
- ليه `async` و `await` ممتازين مع الشبكة والملفات (**I/O-bound**)، بس **مبيمنعوش تقطيع شاشة Flutter (Jank)** لو حطيت شغل حسابات تقيل (**CPU-bound**).
- إزاي تحسب وقت الفريم المسموح (**Frame Budget**) على شاشات **60 Hz** و **90 Hz** و **120 Hz**.

## 2. محتاج تكون عارف إيه قبل ما تبدأ؟ (Prerequisites)
- [الوحدة 01 — المايسترو اللي بينظم الكود: الـ Event Loop](../01-event-loop/README.ar.md)

## 3. المصطلحات اللي هتقابلك في الطريق (Technical Terminology)
| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **`Future<T>`** | وصل استلام بيقولك فيه نتيجة من نوع `T` (أو مشكلة) هتوصل بعد شوية. |
| **Suspension (`await`)** | الدالة تقف شوية على جنب وتسيب باقي البرنامج وشاشة Flutter شغالين لحد ما النتيجة توصل. |
| **Unawaited Future** | دالة `async` ناديتها ومستنيتش نتيجتها بـ `await` (وبنلفّها بـ `unawaited(...)` من `dart:async` عشان نوضح إننا قاصدين). |
| **I/O-Bound Operation** | شغل معظمه انتظار لرد من بره (إنترنت، سيرفر، داتا بيز، ملفات، تايمر) — البروسيسور ساعتها مريح وفاضي. |
| **CPU-Bound Operation** | شغل تقيل على البروسيسور نفسه (حسابات، تشفير، فك JSON ضخم، معالجة صور) — البروسيسور ساعتها شغال بأقصى طاقته. |
| **Blocking vs. Non-Blocking** | **Blocking** يعني حاجز العامل ومنعه يخدم غيره؛ **Non-Blocking** يعني مريح ومش حابس الدور. |
| **Frame Budget** | المهلة القصيرة اللي قدام Flutter عشان يرسم صورة واحدة على الشاشة (`1000 / refreshRateHz` مللي ثانية) من غير ما تلاحظ تقطيع. |
| **UI Jank** | التقطيع أو التهنيج اللي عينك بتشوفه في الأنيميشن والسكرول لما ترسم الفريم يتأخر عن ميعاده. |

## 4. تشبيه من حياتنا اليومية (Real-Life Analogy)
تخيل نفسك في **مطعم برجر زحمة**:
- **الـ Blocking:** تقف مسمّر قدام الكاشير ومش بتتحرك ولا تسيب اللي وراك يطلب لحد ما البرجر يتشوي ويطلعلك! المحل كله هيقف.
- **الـ Non-Blocking (`Future` + `await`):** الكاشير يديك **جهاز النداء الصغير (Buzzer)** — ده بالظبط الـ **Pending `Future`** — فتقعد على الترابيزة وتسيب الطابور يمشي لحد ما الجهاز يرنّ ويقولك طلبك جهز.
- **ورا بعض (Sequential) ولا مع بعض (`Future.wait`)؟** لو طلبت البرجر واستنيت لما يخلص، وبعدين قمت طلبت البطاطس واستنيتها، هتضيع وقت الاتنين. إنما لو طلبتهم سوا على نفس التذكرة (**`Future.wait`**)، المطبخ هيعمل الاتنين في نفس الوقت!
- **ليه `async` مش بتفتح فرع جديد؟** لو الطلب بتاعك محتاج إنك **إنت بنفسك** تقف تقشّر 500 بطاطساية (**CPU-bound**)، حتى لو معاك 100 جهاز نداء، إيدك لسه محبوسة ومش فاضية!

## 5. شرح من الصفر للمبتدئين (Beginner Explanation)
أي **`Future<T>`** في الدنيا بيكون في حالة من 3 حالات:
1. **Pending (لسه مستني):** النتيجة موصلتش لسه.
2. **Completed with Value (خلص بنجاح):** النتيجة وصلت ومعاها القيمة من نوع `T`.
3. **Completed with Error (خلص بمشكلة):** حصل Error ومعاه تفاصيل الغلطة.

**أكبر غلطة ناس كتير فاهماها غلط عن `async`:**
لما تكتب `async` على دالة:
- هي **مش** بتروح تشتغل في الخلفية على Thread تاني!
- هي **مش** بتستنى وتأجل نفسها من أول سطر!
- اللي بيحصل فعلاً إن **كل السطور اللي قبل أول `await` بتشتغل فوراً في نفس اللحظة بشكل Synchronous**!
- أول ما الدالة تخبط في `await` على `Future` لسه مخلصش، ساعتها بس الدالة **بتقف شوية (`suspend`)** وتقول للـ caller: *"خُد البون الفاضي (`Future`) ده استناني بيه"*، وتسيب الـ Event Loop فاضي يرسم الشاشة ويشغل باقي الكود.

## 6. الكود بيمشي إزاي سطر بسطر؟ (Step-by-Step Execution)
شوف مثال [`ex01_future_lifecycle_and_await.dart`](../../examples/02_async_await/ex01_future_lifecycle_and_await.dart) وامشِ معاه بالترتيب:
1. `main()` تطبع: `'1. main: calling fetchProfile()'`.
2. تنادي `fetchProfile()` — الجزء اللي قبل `await` يشتغل **فوراً** فيطبع: `'2. fetchProfile: started synchronously before first await'`.
3. `fetchProfile()` تخبط في `await Future.delayed(20ms)`، فتقف هنا وترجع فوراً بون فاضي (`pendingFuture`) للـ `main()`.
4. `main()` تستلمه وتطبع: `'3. main: received pending Future immediately'`.
5. `main()` تخبط في `await pendingFuture` وتستنى الـ 20ms يخلصوا.
6. لما الـ 20ms يخلصوا: `fetchProfile()` تكمل وتطبع `'4. fetchProfile: resumed after await'` وترجع `'Profile(Fares)'` فتقفل البون بالنجاح.
7. `main()` تكمل وتطبع: `'5. main: awaited result -> Profile(Fares)'`.

وكمان في نفس المثال: لو `fetchProfile(shouldFail: true)` رمت `FormatException`، البون بيتقفل كـ Error والـ `try / catch` بيمسكه عادي جداً زي الكود العادي!

## 7. إيه اللي بيحصل جوه Dart تحت الكبوت؟ (Internal Technical Behavior)
- **ضمان اللغة قصاد تفاصيل الـ Runtime:**
  - **ضمان اللغة:** لغة Dart بتضمنلك إن الكود اللي قبل أول `await` يشتغل فوراً على نفس الـ Isolate، وإن `await` توقف الدالة من غير ما تحبس الـ Isolate.
  - **تفاصيل التشغيل + حتة مهمة في `Future.wait`:** الكومبايلر بيحوّل الدالة الـ `async` لـ State Machine بتشتغل مع الـ Microtask Queue. وخد بالك من معلومة مهمة من الكود الرسمي بتاع `Future.wait`: الخاصية **`eagerError` قيمتها الافتراضية `false`** — يعني لو واحدة من الـ Futures اللي جوه `Future.wait` ضربت Error بدري، `Future.wait` بتستنى باقي الـ Futures يخلصوا الأول قبل ما ترميلك أول Error، إلا لو إنت بنفسك بعتّلها `eagerError: true`.
- **الحاجات اللي بنشغلها من غير `await` (`unawaited`):**
  - لو ناديت دالة `async` من غير `await` (مثلاً بتبعت إحصائية analytics على السيرفر ومش فارق معاك الرد)، اللي قبل أول `await` هيشتغل فوراً، والباقي هيخلص بعدين لوحده. بس خلي بالك: لو ضرب Error جواها ومفيش `try/catch` جواها، هيفلت كـ Uncaught Error! عشان كده لو قاصد تسيبها من غير انتظار، لفها بـ `unawaited(...)` من `dart:async` وامسك أخطاءها جواها.

## 8. كلام أعمق شوية للمستوى المتوسط والمتقدم (Intermediate & Advanced)
### ورا بعض (Sequential) ولا مع بعض (`Future.wait`)؟
- **ورا بعض (`await a(); await b();`):** `b()` مبتبدأش أصلاً غير لما `a()` تخلص خالص. الوقت الكلي = وقت الاتنين مع بعض. استخدمها بس لو `b()` محتاجة النتيجة اللي راجعة من `a()`.
- **مع بعض (`Future.wait([a(), b()])`):** الاتنين بيبدأوا في نفس الوقت قبل ما تستناهم. الوقت الكلي = وقت أبطأ واحدة بس، والنتايج بترجع في `List` بنفس الترتيب اللي دخلت بيه.

### ليه `async` مبيمنعش تقطيع Flutter في الشغل التقيل؟
لأن `async`/`await` بينظموا الدور على **نفس الـ Main Isolate** اللي بيرسم الشاشة!
- لو بتستنى نت (**I/O-bound**): الـ Main Isolate بيبقى فاضي وقت الانتظار فبيرسم الشاشة عادي.
- لو حطيت حسابات تقيلة (**CPU-bound**) جوه دالة `async` من غير ما تنقلها لـ Isolate تاني، اللوب بيمسك الـ Main Isolate ومش بيسيبه غير لما يخلص!
ساعتها الشاشة تفوت الـ **Frame Budget**:
- شاشة **60 Hz** ← قدامك `1000 / 60` ≈ **16.67 ms** للفريم الواحد.
- شاشة **90 Hz** ← قدامك `1000 / 90` ≈ **11.11 ms** للفريم الواحد.
- شاشة **120 Hz** ← قدامك `1000 / 120` ≈ **8.33 ms** للفريم الواحد.

يعني لو دالة `async` فيها حسابات خدت 40 ms على الـ Main Isolate، ده كفيل يضيع حوالي 5 فريمات ورا بعض على موبايل 120 Hz ويعمل **Jank** واضح جداً!

## 9. رسومات بتوضح الصورة (Mermaid Diagrams & Timelines)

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

    Note over Main,B: مع بعض Future.wait (~40ms)
    Main->>A: ابدأ
    Main->>B: ابدأ
    A-->>Main: UserProfile (40ms)
    B-->>Main: Notifications (40ms)
```

## 10. أمثلة صغيرة تجربها بإيدك (Small Runnable Examples)
- **المثال 01:** [`examples/02_async_await/ex01_future_lifecycle_and_await.dart`](../../examples/02_async_await/ex01_future_lifecycle_and_await.dart) — حالات الـ Future واللي بيحصل قبل `await` و `unawaited`.
- **المثال 02:** [`examples/02_async_await/ex02_sequential_vs_concurrent.dart`](../../examples/02_async_await/ex02_sequential_vs_concurrent.dart) — مقارنة التوقيت بين Sequential و `Future.wait`.
- **المثال 03:** [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) — مقارنة انتظار I/O مع حبس CPU وحسابات 60/90/120 Hz.

## 11. مثال عملي كامل على بعضه (Complete Practical Example)
تعال شوف حتة من [`examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) بتوريك الفرق عملياً بالتايمر:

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
  // وقت nonBlockingIoWait، تايمر الفريمات بيشتغل عادي وبيعد ticks.
  // إنما وقت cpuWorkMarkedAsync(300000)، التايمر بيجيب 0 ticks لإن الـ Main Isolate محبوس!
}
```

## 12. الكود هيطبع إيه وليه؟ (Expected Output)
لما تشغل [`ex03_blocking_vs_non_blocking_jank.dart`](../../examples/02_async_await/ex03_blocking_vs_non_blocking_jank.dart) (الأرقام الزمنية بتتغير حاجة بسيطة حسب سرعة جهازك):

```text
Flutter Frame Budgets:
  60 Hz -> 16.67 ms/frame
  90 Hz -> 11.11 ms/frame
  120 Hz -> 8.33 ms/frame
I/O-bound await allowed 4 frame ticks while waiting.
CPU-bound async blocked Main Isolate for 48 ms (primes: 25997, ticks during loop: 0 -> jank!).
```

**ليه ده حصل؟**
- في الحالة الأولى (`await Future.delayed`)، الدالة سابت الـ Event Loop فاضي، فالتايمر اشتغل 4 مرات وقت الانتظار.
- في الحالة التانية (`cpuWorkMarkedAsync`)، رغم إن الدالة مكتوب عليها `async`، اللوب اشتغل كله على نفس الـ Main Isolate وخد ~48 ms ومسمحش ولا لـ tick واحدة تشتغل أثناءه!

## 13. بنشوف الكلام ده فين في شغل Flutter؟ (Real-World Flutter Use Cases)
- **فتح شاشة الرئيسية:** عندك 3 APIs (بروفايل + إشعارات + عروض) — تشغلهم بـ `Future.wait` عشان الشاشة تفتح في نص الوقت.
- **إظهار اللودينج فوراً:** لما تكتب `isLoading = true` أو `emit(LoadingState())` في أول سطر جوه دالة `async` قبل الـ `await`، بتنفذ فوراً في ساعتها.
- **سبب تقطيع السكرول:** لما تفك JSON بحجم كبير جوه دالة `async` عادية؛ ده بيضرب الـ 8.33 ms بتاعة شاشات 120 Hz ولازم يتنقل لـ Isolate (الوحدة 04).

## 14. امتى تستخدمه وامتى تبعد عنه؟ (When to Use & When Not to Use)
- **استخدم `async` / `await`:** في كل طلبات الشبكة، قراءة الملفات، الداتا بيز، والمؤقتات.
- **استخدم `Future.wait`:** لما كذا عملية I/O تكون مش معتمدة على بعض.
- **اوعى تعتمد على `async` لوحده:** في الشغل التقيل على البروسيسور — ده مكانه `Isolate` (الوحدة 04).

## 15. غلطات مشهورة الناس بتقع فيها (Common Mistakes & Misconceptions)
1. **تفتكر إن `async` بتفتح Thread جديد:** لأ، كله على نفس الـ Isolate، واللي قبل أول `await` بيشتغل فوراً.
2. **تنسى تكتب `await`:** الكود هيكمل قبل ما الداتا تيجي، ولو حصل Error ممكن متمسكوش.
3. **تبعت 1000 ريكويست مع بعض في `Future.wait`:** ده ممكن يوقع السيرفر عليك أو يعمل Rate Limit — قسّمهم مجموعات صغيرة.
4. **تفتكر إن `Future.wait` بيفشل في نفس اللحظة أول ما واحدة تقع أو بيلغي الباقي:** لأ، `eagerError` افتراضياً `false`، واللي بدأ مش بيتلغي لوحده.

## 16. حكاية السرعة والأداء (Performance Considerations)
- `async`/`await` خفيفة جداً وممتازة في الـ I/O.
- عينك دايماً على رقم `8.33 ms` على موبايلات 120 Hz — أي شغل synchronous أطول من كده على الـ Main Isolate هيحسس اليوزر إن التطبيق تقيل.

## 17. بيفرق إزاي بين الموبايل والويب؟ (Platform-Specific Limitations)
- سواء على Android/iOS/Desktop أو على الويب، `async`/`await` بتشتغل بنفس المنطق على Event Loop واحد من غير ما تفتح Threads جديدة. وعلى الويب، أي لوب تقيل جوه `async` بيجمد تاب المتصفح بنفس الطريقة.

## 18. نصايح من الآخر عشان كودك يطلع نضيف (Best Practices)
- امسك الأخطاء دايماً بـ `try / on SpecificException catch` حوالين الـ `await`.
- لو قاصد متستناش دالة `async`، اكتب `unawaited(...)` بوضوح وعالج أخطاءها جواها.
- استخدم `Future.wait` لما يكون عندك طلبات I/O مستقلة.

## 19. أسئلة إنترفيو وإزاي ترد عليها (Interview Questions)

### س1: الدالة الـ `async` بتقف امتى بالظبط، وإيه الجزء اللي بيشتغل بشكل Synchronous؟
- **الرد الصح اللي تقوله:** "أول ما تنادي دالة `async`، كل السطور اللي قبل أول `await` بتشتغل **فوراً بشكل synchronous** على نفس الـ Isolate. أول ما توصل لـ `await` على `Future` لسه مخلصش، الدالة بتقف مؤقتاً وترجع `Future` لسه Pending للي ناداها عشان الـ Event Loop يكمل شغله."
- **غلط مشهور وليه غلط:** *"كلمة `async` بتأجل الدالة كلها للـ Event Queue أو توديها Thread تاني."* ← غلط، أول جزء قبل الـ `await` بيشتغل فوراً لحظة النداء.

### س2: ليه لو حطيت `jsonDecode` لملف تقيل بياخد 50 ms جوه `Future(() => ...)` برضه شاشة Flutter هتقطّع؟
- **الرد الصح اللي تقوله:** "لأن `Future(...)` بتحطه في طابور الـ Event Queue بتاع **نفس الـ Main Isolate**. أول ما يبدأ، هيشغل البروسيسور 50 ms متواصلين، فهيفوّت ميزانية الفريم سواء على 60 Hz (`16.67 ms`) أو 120 Hz (`8.33 ms`) ويعمل Jank."
- **غلط مشهور وليه غلط:** *"`Future(...)` بيشغل الحاجة في الخلفية من غير ما يلمس الشاشة."* ← غلط، الـ `Future` مش بيعمل Isolate جديد.

## 20. تمرين تحله بإيدك + الحل لوحده (Practical Exercises & Solutions)
- **التمرين:** [`exercises/02_async_await/concurrent_dashboard_exercise.dart`](../../exercises/02_async_await/concurrent_dashboard_exercise.dart)
- **الحل:** [`solutions/02_async_await/concurrent_dashboard_solution.dart`](../../solutions/02_async_await/concurrent_dashboard_solution.dart)
- **الاختبارات:** [`test/module_02_async_await_test.dart`](../../test/module_02_async_await_test.dart)

## 21. الزتونة — الخلاصة في كلمتين (Key Takeaways)
- اللي قبل أول `await` بيشتغل synchronous فوراً.
- `await` بتسيب الدور؛ اللوب الثقيل بيحبس الدور.
- `Future.wait` للعمليات المستقلة (`eagerError` افتراضياً `false`).
- شغل الـ Main Isolate لازم يفضل تحت `16.67 ms` (60 Hz) و `8.33 ms` (120 Hz).

## 22. المصادر الرسمية (Official References)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Flutter Performance: Concurrency and Isolates](https://docs.flutter.dev/perf/isolates)
- [Testing Dart Code](https://dart.dev/tools/testing)
