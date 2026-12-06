**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [الصفحة الرئيسية](../../README.ar.md) | [خريطة التعلم](../../ROADMAP.md) | [التالي: الوحدة 02 ←](../02-async-await/README.ar.md)

# الوحدة 01 — حلقة الأحداث في Dart (The Event Loop)

## 1. أهداف التعلم (Learning Objectives)
بعد ما تخلص الوحدة دي هتكون قادر على:
- تفهم إزاي الـ `Call Stack` والـ `Microtask Queue` والـ `Event Queue` بيشتغلوا مع بعض جوه Isolate واحد.
- تتوقّع ترتيب الطباعة بدقة لما يتجمع كود `Synchronous` مع `scheduleMicrotask` و `Future.microtask` و `Future(...)`.
- تفهم ليه الـ Microtask اللي بيتضاف جوه Event بيسبق الـ Events اللي مستنية دورها.
- تكتشف مشكلة الـ Microtask Starvation اللي ممكن تجمّد رسم شاشة Flutter.

## 2. المتطلبات السابقة (Prerequisites)
- أساسيات لغة Dart (الدوال، الـ Closures، `main()`، `print()`).
- مش محتاج أي خبرة سابقة في الـ Async، دي أول خطوة من الصفر.

## 3. المصطلحات التقنية (Technical Terminology)
| المصطلح | الشرح البسيط |
| :--- | :--- |
| **Call Stack** | مكدس التنفيذ الفوري (آخر حاجة بتدخل هي أول حاجة بتخرج LIFO) اللي بيتنفذ فيه الكود الـ synchronous. |
| **Synchronous Execution** | كود بيشتغل فوراً وبشكل متتالي من غير ما يستنى حاجة أو يسيب الدور لغيره لحد ما يخلص. |
| **Event Loop** | المايسترو اللي جوه كل Dart Isolate؛ بيلف يفضّي الـ Microtasks وبعدين ينفذ Event واحد بواحد. |
| **Microtask Queue** | طابور أولوية عالية لمهام صغيرة سريعة (`scheduleMicrotask` و `Future.microtask` وتكملة الـ `Future`). |
| **Event Queue** | الطابور العادي للأحداث والـ I/O والمؤقتات وضغطات الشاشة (`Future(...)` و `Timer` والـ UI events). |
| **FIFO (First-In, First-Out)** | نظام الطابور العادي: اللي يدخل الطابور الأول يتنفذ الأول. |
| **Starvation** | مجاعة أو تعطيل؛ لما طابور الأولوية العالية يفضل يتملي علطول وميسيبش فرصة لطابور الـ Events (زي رسم الشاشة) يشتغل. |

## 4. تشبيه من الحياة الواقعية (Real-Life Analogy)
تخيل **كاشير في كافيه زحمة**:
1. وهو بيحاسب الزبون اللي قدامه دلوقتي (ده الـ **Call Stack / Synchronous Code**)، لازم يخلص الفاتورة كلها الأول قبل ما يبص على أي ورق تاني.
2. جنبه درج مكتوب عليه **"إيصالات سريعة عاجلة"** (ده الـ **Microtask Queue**)، وقدامه **طابور الزبائن العادي** (ده الـ **Event Queue**).
3. قبل ما الكاشير ينادي أي زبون من الطابور العادي، **لازم يخلص كل الورق اللي في درج الإيصالات العاجلة لحد ما يفضى تماماً**.
4. بعدها ينادي **زبون واحد بس** من الطابور العادي. ولو الزبون ده وهو بيتحاسب حط ورقتين في الدرج العاجل، الكاشير لازم يخلصهم الأول *تاني* قبل ما ينادي الزبون اللي بعده!

## 5. الشرح للمبتدئين (Beginner Explanation)
برنامج Dart في العادي بيبدأ على Isolate واحد بس، وجوه الـ Isolate ده **سطر واحد فقط من كود Dart اللي يقدر يشتغل في اللحظة الواحدة**.

طب إزاي Dart بتنظم المؤقتات والنت وضغطات الزراير من غير ما يدخلوا في بعض؟ بتمشي دايماً على **3 خطوات ثابتة**:
1. **الـ Call Stack (الكود الـ Synchronous):** بيشتغل فوراً من أول سطر لآخر سطر في الدالة. مفيش أي طابور يقدر يقطع دالة شغالة في نصها.
2. **الـ Microtask Queue:** أول ما الـ Call Stack يفضى، الـ Event Loop يروح يفضّي **كل** اللي في الـ Microtask Queue لحد آخر عنصر.
3. **الـ Event Queue:** أول ما الـ Microtask Queue يفضى خالص، الـ Event Loop يسحب **عنصر واحد بس** من الـ Event Queue وينفذه، وبعد ما يخلص يرجع يبص على الـ Microtask Queue تاني!

## 6. تتبع التنفيذ خطوة بخطوة (Step-by-Step Execution)
امشِ مع الكود ده خطوة بخطوة لما تستخدم `scheduleMicrotask` و `Future(...)`:
1. `print('1. sync: start')` بتتطبع فوراً على الـ Call Stack.
2. `Future(() => ...)` **مش بتتنفذ دلوقتي**؛ هي بس بتحجز مكان في آخر الـ **Event Queue**.
3. `scheduleMicrotask(() => ...)` بتحجز مكان في آخر الـ **Microtask Queue**.
4. `print('2. sync: end')` بتتطبع فوراً، وكده دالة `main()` خلصت والـ Call Stack فضي.
5. الـ Event Loop يصحى، يلاقي عنصر في الـ Microtask Queue فينفذه (`3. microtask`).
6. دلوقتي الـ Microtask Queue بقى فاضي، فياخد أول عنصر من الـ Event Queue (`4. event: Future A`) وبعدين التاني (`5. event: Future B`).

## 7. السلوك الداخلي في وقت التشغيل (Internal Technical Behavior)
- **ضمانات اللغة مقابل تفاصيل الـ Runtime:**
  - **ضمان اللغة والمكتبة القياسية (`dart:async`):** Dart بتضمن إن الـ Isolate بيشغّل مهمة واحدة في المرة من غير ما اتنين Threads يدخلوا على نفس المتغيرات في نفس اللحظة، وبتضمن إن طابور الـ Microtask بيتصفّى بالكامل قبل أي عنصر من الـ Event Queue.
  - **تفاصيل الـ Runtime / VM:** إزاي نظام التشغيل بيصحّي الـ Isolate لما ييجي حدث شبكة أو ضغطة شاشة (`epoll` على Linux أو `kqueue` على macOS أو IOCP على Windows أو حلقة المتصفح على Web) دي تفاصيل خاصة بالـ Runtime، فما تبنيش منطق الكود على افتراضات توقيت غير مضمونة.
- **الفرق بين `scheduleMicrotask(fn)` و `Future.microtask(fn)`:**
  - `scheduleMicrotask(fn)` بتحط دالة `void Function()` مباشرة في الـ Microtask Queue من غير ما تعمل كائن `Future`.
  - `Future.microtask(fn)` بتعمل وترجع `Future<T>`، وبتشغّل `fn` في الـ Microtask Queue وتنقل النتيجة أو الـ Exception أوتوماتيك جوه الـ `Future` ده.

## 8. الشرح المتوسط والمتقدم (Intermediate & Advanced Explanations)
### الجدولة المتداخلة (Nested Asynchronous Scheduling)
أكتر فخ بيوقع الناس في الإنترفيو بيحصل لما Event يحجز جواه **Microtask جديد** و**Event جديد**.

افترض إن **Event A** و **Event B** مستنيين في الـ Event Queue. لما Event A يبدأ يشتغل:
1. ينفذ السطور الـ synchronous اللي جواه لحد ما يخلص.
2. وهو شغال، حجز `Future.microtask(...)` في طابور الـ Microtask، وحجز **Event C** في آخر الـ Event Queue (يعني ورا Event B).
3. أول ما Event A يخلص، الـ Event Loop مش بيروح على Event B علطول — لأ، **بيرجع يفضي الـ Microtask Queue تاني**!
4. عشان كده الـ Microtask اللي جوه Event A بيشتغل **قبل** Event B، رغم إن Event B كان محجوز من بدري!

## 9. الرسوم التوضيحية والخط الزمني (Mermaid Diagrams & Timelines)

```mermaid
flowchart TD
    Sync["تنفيذ الكود الـ Synchronous على Call Stack"] --> EmptyStack{"هل Call Stack فاضي؟"}
    EmptyStack -- نعم --> CheckMicro{"هل Microtask Queue فاضي؟"}
    CheckMicro -- لا --> RunMicro["اسحب ونفّذ 1 Microtask"]
    RunMicro --> CheckMicro
    CheckMicro -- نعم --> CheckEvent{"هل Event Queue فاضي؟"}
    CheckEvent -- لا --> RunEvent["اسحب ونفّذ 1 Event callback"]
    RunEvent --> CheckMicro
    CheckEvent -- نعم --> Idle["انتظار أحداث النظام أو إنهاء البرنامج"]
```

```mermaid
sequenceDiagram
    participant Stack as Call Stack
    participant Micro as Microtask Queue
    participant Event as Event Queue

    Note over Stack: main() بتشغّل السطور الـ sync (1, 2)
    Stack->>Event: حجز Event A
    Stack->>Micro: حجز Microtask 1
    Stack->>Event: حجز Event B
    Note over Stack: Call Stack فضي
    Micro->>Stack: تنفيذ Microtask 1 (3)
    Event->>Stack: تنفيذ Event A (4, 5)
    Stack->>Micro: حجز Microtask جوه A
    Stack->>Event: حجز Event C
    Note over Micro: بيتصفّى قبل Event B!
    Micro->>Stack: تنفيذ Microtask جوه A (6)
    Event->>Stack: تنفيذ Event B (7)
    Event->>Stack: تنفيذ Event C (8)
```

## 10. أمثلة صغيرة قابلة للتشغيل (Small Runnable Examples)
- **المثال 01:** [`examples/01_event_loop/ex01_sync_microtask_event.dart`](../../examples/01_event_loop/ex01_sync_microtask_event.dart) — أصغر إثبات لترتيب Sync ثم `scheduleMicrotask` ثم `Future(...)`.
- **المثال 02:** [`examples/01_event_loop/ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) — إثبات إن `Future.microtask` جوه Event A بيسبق Event B.

## 11. مثال عملي كامل (Complete Practical Example)
ده كود التتبع الموجود في [`lib/event_loop_tracer.dart`](../../lib/event_loop_tracer.dart):

```dart
import 'dart:async';

Future<List<String>> traceNestedEventLoopOrder() async {
  final log = <String>[];

  log.add('1. sync: start');

  Future<void>(() {
    log.add('3. event A: start');
    Future<void>.microtask(() => log.add('4. microtask inside event A'));
    Future<void>(() => log.add('6. event C: scheduled inside event A'));
    log.add('3b. event A: end');
  });

  Future<void>(() {
    log.add('5. event B: queued at top-level');
  });

  scheduleMicrotask(() => log.add('2. top-level microtask'));

  log.add('1b. sync: end');

  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  return log;
}
```

## 12. المخرجات المتوقعة (Expected Output)
لما تشغل [`ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) هيطبع بالظبط:

```text
1. sync: start
2. sync: end
3. microtask: top-level
4. event A: start
5. event A: end
6. microtask: scheduled inside event A
7. event B: queued at top level
8. event C: scheduled inside event A
```

**ليه الترتيب طلع كده؟**
- السطور `1` و `2` اتطبعوا فوراً لأنهم synchronous.
- السطر `3` فضّى الـ Microtask Queue قبل ما أي Event يبدأ.
- Event A طبع `4` و `5` وحجز Microtask جديد و Event C.
- أول ما Event A خلص، الـ Microtask Queue اتفضّى (`6`) **قبل** ما Event B (`7`) ياخد دوره، وفي الآخر جه Event C (`8`).

## 13. استخدامات حقيقية في Flutter (Real-World Flutter Use Cases)
- **تأجيل تعديل حالة بسيطة بعد الانتهاء الفوري للسطر الحالي:** أحياناً بتستخدم `Future.microtask` جوه `initState` لو عايز دالة تشتغل بمجرد ما البناء المتزامن الحالي يخلص (أما لو عايز تقيس مقاسات Widget بعد رسم الفريم فبنستخدم `WidgetsBinding.instance.addPostFrameCallback`).
- **فهم توقيت `.then()`:** أي callback بيتنفذ بعد ما `Future` يخلص بيتجدول كـ microtask؛ يعني سلسلة `.then()` بتخلص بعد الـ event الحالي مباشرة قبل ما يبدأ الفريم الجاي أو الضغطة الجاية.

## 14. متى تستخدمه ومتى لا تستخدمه (When to Use & When Not to Use)
- **استخدم `scheduleMicrotask` أو `Future.microtask`:** بس في الحاجات الصغيرة السريعة جداً اللي لازم تحصل قبل أي Event جديد.
- **ممنوع تستخدم Microtask:** في شغل حسابات تقيل أو في loop بتعيد جدولة نفسها (`void loop() => scheduleMicrotask(loop);`) لأن ده هيخنق الـ Event Queue ويجمّد الشاشة.

## 15. أخطاء ومفاهيم شائعة (Common Mistakes & Misconceptions)
1. **"لما أنادي `Future(() => ...)` بيتنفذ فوراً."** ← غلط؛ ده بيحجزه في آخر الـ Event Queue.
2. **"Event B هيشتغل بعد Event A علطول."** ← غلط لو Event A حجز microtask؛ لأن الـ Microtask Queue بيتفضّى بين كل Event والتاني.
3. **"الـ Microtask شغال على Thread تاني."** ← غلط؛ كله شغال على نفس الـ Isolate الواحد بالتبادل.

## 16. اعتبارات الأداء (Performance Considerations)
- لأن الـ Microtask Queue ليه أولوية أعلى من ضغطات الشاشة ورسم الفريمات في الـ Event Queue، تكديس microtasks كتير بيأخر رسم الفريمات ويعمل بطء.
- خلي الـ microtasks خفيفة جداً وسريعة.

## 17. القيود الخاصة بالمنصات (Platform-Specific Limitations)
- سواء على الموبايل/الديسكتوب (Native VM) أو الويب (Web)، Dart بتحافظ على قاعدة إن الـ microtasks تخلص قبل الـ event الجاي. على الويب الطابور ده بيتنفذ فوق آلية الـ microtasks في المتصفح بينما المؤقتات وأحداث الواجهة بتستنى في طابور المتصفح.

## 18. أفضل الممارسات (Best Practices)
- استخدم `async` / `await` في الكود اليومي بدل كتابة `scheduleMicrotask` يدوي إلا لو عندك سبب واضح.
- لو هتستخدم microtask، فضّل `Future.microtask` عن `scheduleMicrotask` لأنها بترجع `Future` تعرف تستناه أو تمسك الـ Error بتاعه.

## 19. أسئلة إنترفيو بالإجابات النموذجية (Interview Questions)

### س1: إيه الفرق بين الـ Microtask Queue والـ Event Queue في Dart؟
- **الإجابة النموذجية:** الـ Event Loop بيشغّل الكود الـ synchronous لحد ما يخلص الأول، وبعدين يفضّي الـ **Microtask Queue** بالكامل (زي `scheduleMicrotask` و `Future.microtask` وتكملة الـ `Future`) قبل ما يسحب **عنصر واحد بس** من الـ **Event Queue** (زي `Future(...)` و `Timer` ورسائل الـ I/O والـ UI). وبعد كل Event بيخلص، بيرجع يفضي الـ Microtask Queue تاني قبل ما ياخد Event جديد.
- **إجابة غلط شائعة وليه غلط:** *"الـ Microtasks بتشتغل على Background Thread قبل الـ Events."* ← غلط؛ الطابورين شغالين بالترتيب على **نفس** الـ Isolate Thread، والفرق كله في أولوية الجدولة بس.

### س2: لو Event A حجز جواه `Future.microtask` وكان فيه Event B مستني قبله، مين يشتغل الأول بعد Event A؟
- **الإجابة النموذجية:** الـ `Future.microtask` اللي جوه Event A هيشتغل قبل Event B، لأن الـ Event Loop لازم يفضّي الـ Microtask Queue تاني بعد نهاية كل Event قبل ما يسحب Event جديد.
- **إجابة غلط شائعة وليه غلط:** *"Event B هيشتغل الأول لأنه اتحجز بدري."* ← غلط؛ الـ FIFO جوه كل طابور لوحده، مش بين الطابورين.

## 20. تمارين عملية وحلول منفصلة (Practical Exercises & Solutions)
- **التمرين:** [`exercises/01_event_loop/predict_order_exercise.dart`](../../exercises/01_event_loop/predict_order_exercise.dart) — توقّع النتيجة قبل ما تشغل الكود.
- **الحل:** [`solutions/01_event_loop/predict_order_solution.dart`](../../solutions/01_event_loop/predict_order_solution.dart) — بص عليه بعد ما تحاول بنفسك.
- **الاختبارات الآلية:** [`test/module_01_event_loop_test.dart`](../../test/module_01_event_loop_test.dart)

## 21. أهم النقاط المستخلصة (Key Takeaways)
- الكود الـ synchronous بيخلص بالكامل الأول.
- الـ Microtask Queue بيتفضى بالكامل قبل أول Event وبين كل Event والتاني.
- كتر الـ microtasks ممكن يعمل starvation ويأخر فريمات Flutter.

## 22. المراجع الرسمية (Official References)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Mermaid Diagrams](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)

