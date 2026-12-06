**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [الصفحة الرئيسية](../../README.ar.md) | [خريطة التعلم](../../ROADMAP.md) | [الدرس اللي بعده: الوحدة 02 ←](../02-async-await/README.ar.md)

# الوحدة 01 — المايسترو اللي مشغّل الكود: الـ Event Loop

## 1. هتطلع بإيه من القعدة دي؟ (Learning Objectives)
بعد ما نخلص كوباية الشاي دي، هتفهم تماماً:
- إزاي الـ `Call Stack` والـ `Microtask Queue` والـ `Event Queue` متفقين مع بعض جوه Dart ومين بيسبق مين.
- إزاي تمسك أي سؤال فيه `Sync` و `scheduleMicrotask` و `Future.microtask` و `Future(...)` وتقول ترتيب الطباعة بالنص من غير ما تتلخبط.
- إيه اللي بيحصل لو حطيت Microtask جوه Event، وليه بينط قدّام الـ Events اللي واقفة في الطابور قبله!
- ليه لو كترت من الـ Microtasks ممكن تخلي شاشة Flutter تقف ومترسمش ولا فريم.

## 2. محتاج تبقى عارف إيه قبل ما تقعد معانا؟ (Prerequisites)
- أساسيات Dart العادية بس (تعرف تكتب `main()` وتعمل دالة وتطبع بـ `print()`).
- غير كده ولا أي حاجة، إحنا بنبدأ معاك من على البلاطة!

## 3. شوية كلمات إنجليزي هتعدي علينا (Technical Terminology)
بص يا صاحبي، قبل ما ندخل في الجد، خلينا نتفق على معاني الكلمات دي عشان كل ما تشوفها في الشغل أو الإنترفيو تبقى عارف بتتكلم عن إيه:

| الكلمة | يعني إيه بالبلدي؟ |
| :--- | :--- |
| **Call Stack** | الكومة اللي بيتنفذ فيها الكود العادي؛ آخر دالة بتخش هي أول دالة بتخلص وتطلع (LIFO). |
| **Synchronous Execution** | كلام بيمشي ورا بعضه فوراً سطر بسطر؛ مفيش أي حاجة تقدر تقطعه في النص. |
| **Event Loop** | المايسترو أو الريس اللي قاعد جوه الـ Isolate؛ بيلف على الطوابير ويقول مين اللي عليه الدور يشتغل دلوقتي. |
| **Microtask Queue** | طابور "المستعجل جداً / VIP"؛ بيتحط فيه الحاجات الصغننة السريعة زي `scheduleMicrotask` و `Future.microtask` وتكملة `.then()`. |
| **Event Queue** | الطابور العادي؛ بيتحط فيه `Future(...)` و `Timer` وحاجات النت وضغطات الزرار في Flutter. |
| **FIFO (First-In, First-Out)** | قانون الطابور العادي: اللي جه الأول يمشي الأول. |
| **Starvation** | لما طابور الـ VIP يفضل يتملي كل شوية وميسيبش نفس للطابور العادي يشتغل خالص! |

## 4. تشبيه من الشارع وحياتنا (Real-Life Analogy)
تخيل نفسك واقف قدام **كاشير في سوبرماركت زحمة آخر الشهر**:
1. طول ما الكاشير شغال بيضرب حاجات الزبون اللي قدامه دلوقتي على المكنة (ده الـ **Call Stack / Sync Code**)، **مستحيل** يسيبه في نص الفاتورة ويروح يعمل حاجة تانية! لازم يخلص الفاتورة للآخر.
2. جنبه على الكاشير فيه **صينية صغيرة مكتوب عليها "طلبات مستعجلة VIP"** (ده الـ **Microtask Queue**)، وقدامه **الطابور الطويل بتاع الناس العادية** (ده الـ **Event Queue**).
3. أول ما الزبون اللي قدامه يحاسب ويمشي، الكاشير **لازم يخلص كل الورق اللي في صينية الـ VIP لحد ما تفضى خالص** قبل ما ينده على أول واحد في الطابور العادي.
4. وبعدين ياخد **زبون واحد بس** من الطابور العادي! والحتة الصايعة هنا إيه؟ لو الزبون ده وهو بيتحاسب رمى ورقتين في صينية الـ VIP، الكاشير يخلصهم الأول *تاني* **قبل** ما ينده الزبون اللي وراه في الطابور العادي!

## 5. شرح من الصفر خالص على الهادي (Beginner Explanation)
بص يا سيدي، برنامج Dart أول ما بيقوم بيشتغل جوه أوضة مقفولة فيها صنايعي واحد بس (اسمه **Isolate** — هنجيله بالتفصيل في الوحدة 04). الصنايعي ده عنده إيدين اتنين بس، يعني **بيعمل حاجة واحدة في الثانية الواحدة**.

طب إزاي التطبيق بتاعك بيستقبل ضغطة صباعك، ويعد تايمر، ويجيب داتا من السيرفر، من غير ما الدنيا تخش في بعضها؟
الصنايعي ده ماشي بقانون صعيدي عمره ما بيكسره، **3 خطوات بالترتيب**:

1. **الخطوة الأولى — الكود العادي (Sync / Call Stack):** أي سطر عادي في `main()` بيشتغل في نفس اللحظة من فوق لتحت.
2. **الخطوة الثانية — طابور المستعجل (Microtask Queue):** أول ما `main()` تخلص، يروح يمسح طابور الـ Microtask كله حتة حتة لحد ما يفضى خالص.
3. **الخطوة الثالثة — الطابور العادي (Event Queue):** لما يطمن إن طابور الـ Microtask فاضي على الآخر، يسحب **حاجة واحدة بس** من طابور الـ Event، يخلصها، وأول ما يخلصها يرجع يطل على طابور الـ Microtask تاني قبل ما يسحب الـ Event اللي بعده!

## 6. تعالى نمشي ورا الكود سطر بسطر (Step-by-Step Execution)
عشان متتوهش، تعالى نبص على أصغر مثال عندنا ([`ex01_sync_microtask_event.dart`](../../examples/01_event_loop/ex01_sync_microtask_event.dart)) ونمشي معاه واحدة واحدة:
- سطر `print('1. sync: start');` ← ده عادي، بيتطبع في وشك فوراً.
- سطر `Future(() => print('4. event: Future A'));` ← **استنى!** السطر ده مبيطبعش دلوقتي خالص؛ هو بس بيرمي الورقة في آخر **الطابور العادي (`Event Queue`)** ويكمل.
- سطر `scheduleMicrotask(() => print('3. microtask: scheduleMicrotask'));` ← ده بيرمي الورقة في **طابور المستعجل (`Microtask Queue`)**.
- سطر `Future(() => print('5. event: Future B'));` ← بيوقف الورقة دي في آخر الطابور العادي بعد `Future A`.
- سطر `print('2. sync: end');` ← بيتطبع فوراً! وكده `main()` خلصت.

دلوقتي `main()` خلصت. الريس (`Event Loop`) يصحى ويبص:
1. في حاجة في طابور المستعجل (`Microtask`)؟ أه، `3. microtask` ← يطبعها فوراً!
2. لسه فيه حاجة في المستعجل؟ لأ، فضي.
3. يروح للطابور العادي (`Event`) ← ياخد أول ورقة (`4. event: Future A`) ويطبعها.
4. يرجع يبص على المستعجل تاني ← فاضي.
5. ياخد الورقة التانية من الطابور العادي (`5. event: Future B`) ويطبعها.

## 7. إيه اللي بيحصل تحت الكبوت؟ (Internal Technical Behavior)
في الإنترفيو الشاطر بيفرّق بين حاجتين:
- **الحاجة اللي لغة Dart حالفة عليها ومضمونة 100%:**
  - جوه الـ Isolate الواحد، مستحيل دالتين يشتغلوا فوق بعض ويخربوا متغير واحد.
  - `scheduleMicrotask` و `Future.microtask` بيروحوا طابور الـ Microtask، ولازم يفضى تماماً قبل ما الـ Event اللي جاي يشتغل.
- **الحاجة اللي بتتغير حسب الجهاز والـ Runtime:**
  - إزاي الـ VM بتاع Dart أو المتصفح بيسمع من الويندوز أو الأندرويد أو iOS إن فيه نت رجع أو زرار اتداس (`epoll` / `kqueue` / IOCP / متصفح الويب) — دي شغلانة الـ Runtime تحت، فماتقعدش تحسبها بالمللي ثانية بين الأجهزة.

**طب إيه الفرق بين `scheduleMicrotask(fn)` و `Future.microtask(fn)`؟**
- `scheduleMicrotask(fn)`: خفيفة وبسيطة، بترمي الدالة في طابور الـ Microtask وخلاص ومبترجعلكش `Future`.
- `Future.microtask(fn)`: أشيك وأأمن، بترجعلك `Future<T>` وتنقل النتيجة أو الـ Error جواه عشان تعرف تعمله `await` وتمسك أخطاءه بـ `try/catch`.

## 8. نزوّد العيار حبة (Intermediate & Advanced)
### الكمين المشهور بتاع الإنترفيوهات: الجدولة المتداخلة (Nested Scheduling)
ركز في الحتة دي عشان بتوقع ناس كتير أوي:
تخيل إن **Event A** و **Event B** واقفين في الطابور العادي (`Event Queue`) ورا بعض.
لما ييجي الدور على **Event A**:
1. Event A بيشتغل عادي.
2. وهو جوه، كودك كتب `Future.microtask(...)` (يعني حجز ورقة جديدة في طابور الـ VIP) وكمان كتب `Future(...)` اللي هنسميه **Event C** (حجز في آخر الطابور العادي، يعني ورا Event B!).
3. أول ما Event A يخلص... **المايسترو مش هيروح لـ Event B!**
4. لأ، لازم يطل على طابور الـ VIP الأول! هيلاقي الورقة اللي لسه راميها Event A فينفذها **قبل Event B**، مع إن Event B واقف في الطابور من بدري!
5. لما طابور الـ VIP يفضى تاني، ساعتها يروح ينده لـ Event B، وبعده Event C.

## 9. رسمة تلم الدنيا في ثانيتين (Mermaid Diagrams & Timelines)

```mermaid
flowchart TD
    Sync["1. خلّص الكود العادي على Call Stack"] --> EmptyStack{"الـ Call Stack فضي؟"}
    EmptyStack -- أه --> CheckMicro{"طابور Microtask فاضي؟"}
    CheckMicro -- لأ --> RunMicro["اسحب 1 Microtask وشغّله"]
    RunMicro --> CheckMicro
    CheckMicro -- أه --> CheckEvent{"طابور Event فاضي؟"}
    CheckEvent -- لأ --> RunEvent["اسحب 1 Event وشغّله"]
    RunEvent --> CheckMicro
    CheckEvent -- أه --> Idle["استنى أحداث جديدة أو اقفل"]
```

```mermaid
sequenceDiagram
    participant Stack as Call Stack
    participant Micro as Microtask Queue
    participant Event as Event Queue

    Note over Stack: main() بتطبع السطور العادية (1، 2)
    Stack->>Event: حجز Event A
    Stack->>Micro: حجز Microtask 1
    Stack->>Event: حجز Event B
    Note over Stack: main() خلصت
    Micro->>Stack: شغّل Microtask 1 (3)
    Event->>Stack: شغّل Event A (4، 5)
    Stack->>Micro: حجز Microtask جوه A
    Stack->>Event: حجز Event C
    Note over Micro: ده هينط قدام Event B!
    Micro->>Stack: شغّل Microtask جوه A (6)
    Event->>Stack: شغّل Event B (7)
    Event->>Stack: شغّل Event C (8)
```

## 10. أمثلة صغننة تجربها بإيدك (Small Runnable Examples)
- **المثال الأول (الأساس):** [`examples/01_event_loop/ex01_sync_microtask_event.dart`](../../examples/01_event_loop/ex01_sync_microtask_event.dart) — بيوريك بعينك ترتيب Sync ثم `scheduleMicrotask` ثم `Future(...)`.
- **المثال التاني (الكمين):** [`examples/01_event_loop/ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) — بيوريك إزاي `Future.microtask` جوه Event A سبق Event B.

## 11. المثال الكبير على بعضه (Complete Practical Example)
ده الكود اللي في [`lib/event_loop_tracer.dart`](../../lib/event_loop_tracer.dart) واللي بنختبره بالـ Test عشان نتأكد إن الترتيب عمره ما بيتغير:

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

## 12. لما تشغّله هيطبع إيه وليه؟ (Expected Output)
شغّل [`ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) وهتشوف ده بالظبط:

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

**ليه طلع بالترتيب ده؟**
- `1` و `2` دول سطور عادية في `main()` فطبعوا أول ناس.
- `3` كانت في طابور الـ VIP ففضت نفسها قبل ما أي `Future(...)` يشتغل.
- دخلنا على `Event A` طبع `4` و `5`، بس حدف ورقة في الـ VIP وورقة `Event C` في الطابور العادي.
- قبل ما يبص على `Event B`، رجع نضف الـ VIP (`6`) الأول، وبعدين راح لـ `Event B` (`7`)، وفي الآخر جه `Event C` (`8`).

## 13. بنشوف الكلام ده فين في شغل Flutter بجد؟ (Real-World Flutter Use Cases)
- **جوه `initState()`:** أحياناً بتبقى عايز تنفذ سطر صغنن بعد ما الـ `initState` يخلص فوراً (مثلاً تنده دالة تحديث حالة)، فناس بتستخدم `Future.microtask(...)` — إنما لو عايز تقيس مقاسات Widget بعد ما اترسم على الشاشة، يبقى مكانك `WidgetsBinding.instance.addPostFrameCallback` على الطابور العادي بتاع الفريمات.
- **مواعيد `.then()`:** لما `Future` يخلص، الكود اللي جوه `.then()` بيتجدول كـ microtask؛ يعني بيخلص طيران قبل ما الشاشة ترسم الفريم الجاي أو تستقبل ضغطة جديدة.

## 14. امتى تشتغل بيه وامتى تهرب منه؟ (When to Use & When Not to Use)
- **اشتغل بـ `scheduleMicrotask` أو `Future.microtask`:** في حاجة سريعة جداً وقصيرة ولازم تحصل قبل أي Event جديد.
- **اهرب منه تماماً:** لو هتحط فيه لوب تقيل أو دالة بتنادي نفسها في الـ microtask (`void loop() => scheduleMicrotask(loop);`) — ساعتها هتشلّ الشاشة تماماً وتعمل Starvation ومفيش فريم هيترسم!

## 15. كماين وغلطات مشهورة الناس بتقع فيها (Common Mistakes & Misconceptions)
1. **تفتكر إن `Future(() => ...)` بيشتغل دلوقتي:** لأ، ده لسه راكن في آخر الـ Event Queue.
2. **تفتكر إن `Event B` هيدخل ورا `Event A` طوالي:** لأ، لو `Event A` رمى microtask، المايكروتاسك هيعدّي قبله.
3. **تفتكر إن الـ Microtask ده Thread تاني:** لأ، كله شغال واحد ورا التاني في نفس الأوضة (`Isolate`).

## 16. طب والأداء والسرعة؟ (Performance Considerations)
- لأن الـ Microtask Queue بيأخّر الـ Event Queue (اللي فيه رسم الفريمات وضغطات الشاشة)، أي تأخير في الـ Microtask هيخلي الشاشة تقطّع.
- خليك دايماً في الخفيف السريع.

## 17. بيفرق من الموبايل للويب؟ (Platform-Specific Limitations)
- سواء موبايل/كمبيوتر أو ويب، Dart ضامنلك نفس الترتيب: الـ Microtasks تخلص قبل أي Event جديد. على الويب الطوابير دي بتركب على طابور الـ microtasks وطابور المهام في المتصفح.

## 18. نصايح ع السريع عشان كودك يطلع نضيف (Best Practices)
- اكتب `async` و `await` في شغلك اليومي وبلاش تكتب `scheduleMicrotask` عمال على بطال.
- لو احتجت microtask استخدم `Future.microtask` عشان بترجعلك `Future` تعرف تمسك منه أي Error.

## 19. أسئلة إنترفيو وإزاي ترد زي البرنس (Interview Questions)

### س1: إيه الفرق بين الـ Microtask Queue والـ Event Queue في Dart؟
- **الرد اللي يكسبك:** "في الـ Event Loop، الكود العادي بيخلص الأول خالص. بعدها Dart بتفضي الـ **Microtask Queue** كله (`scheduleMicrotask` و `Future.microtask` وتكملة الـ `Future`) قبل ما تاخد **عنصر واحد بس** من الـ **Event Queue** (`Future(...)` و `Timer` ورسائل الـ UI والنت). وكل ما عنصر من الـ Event Queue يخلص، بترجع تفضي الـ Microtask Queue تاني قبل ما تاخد اللي بعده."
- **رد غلط ناس كتير بتقوله:** *"الـ Microtasks بتشتغل على Thread في الخلفية قبل الـ Events."* ← غلط، الاتنين على **نفس الـ Thread الواحد** والفرق بس في أولوية الطابور.

### س2: لو Event A عمل `Future.microtask` وكان فيه Event B واقف قبله، مين يشتغل الأول بعد Event A؟
- **الرد اللي يكسبك:** "الـ Microtask اللي اتعمل جوه Event A هيسبق Event B، لأن الـ Event Loop لازم يفضي طابور الـ Microtask تاني بعد كل Event قبل ما ياخد Event جديد."
- **رد غلط ناس كتير بتقوله:** *"Event B عشان اتحجز بدري."* ← غلط، طابور الـ VIP دايماً يسبق الطابور العادي.

## 20. تمرين تحله بإيدك + الحل في حتة تانية (Practical Exercises & Solutions)
- **التمرين:** [`exercises/01_event_loop/predict_order_exercise.dart`](../../exercises/01_event_loop/predict_order_exercise.dart)
- **الحل (متفتحوش غير لما تحاول):** [`solutions/01_event_loop/predict_order_solution.dart`](../../solutions/01_event_loop/predict_order_solution.dart)
- **الاختبارات:** [`test/module_01_event_loop_test.dart`](../../test/module_01_event_loop_test.dart)

## 21. الزتونة في كلمتين (Key Takeaways)
- العادي (Sync) يخلص كله الأول.
- طابور الـ Microtask يتصفى بالكامل قبل أول Event وبين كل Event والتاني.
- كتر الـ Microtasks يقفّل نفس التطبيق ويعمل Starvation.

## 22. المصادر الرسمية (Official References)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Mermaid Diagrams](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)
