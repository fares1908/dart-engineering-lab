**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [الصفحة الرئيسية](../../README.ar.md) | [خريطة التعلم](../../ROADMAP.md) | [الدرس اللي بعده: الوحدة 02 ←](../02-async-await/README.ar.md)

# الوحدة 01 — المايسترو اللي بينظم الكود: الـ Event Loop

## 1. هتطلع بإيه من الدرس ده؟ (Learning Objectives)
بعد ما تخلص الدرس ده، هتفهم بإيدك وبوضوح:
- إزاي الـ `Call Stack` والـ `Microtask Queue` والـ `Event Queue` بيشتغلوا جوه دماغ Dart من غير ما يتخانقوا.
- إزاي تتوقّع ترتيب سطور الطباعة بالظبط لما يتلخبط كود عادي (`Sync`) مع `scheduleMicrotask` و `Future.microtask` و `Future(...)`.
- ليه لو حطيت Microtask جوه Event، بيقفز قدّام كل الـ Events اللي كانت مستنية قبله!
- إزاي كتر الـ Microtasks ممكن يجمّد شاشة تطبيق Flutter من غير ما تاخد بالك.

## 2. محتاج تكون عارف إيه قبل ما تبدأ؟ (Prerequisites)
- أساسيات Dart العادية خالص (تكتب `main()`، تعرف الدوال، و `print()`).
- مش محتاج أي خبرة في الـ Async قبل الدرس ده — إحنا بنبدأ من الصفر خالص.

## 3. المصطلحات اللي هتقابلك في الطريق (Technical Terminology)
قبل ما نغوص في الشرح، خد فكرة سريعة عن الكلمات الإنجليزية اللي هنكررها عشان تبقى عارف معناها أول بأول:

| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **Call Stack** | الكومة اللي بيتنفذ فيها الكود العادي دالة ورا دالة (اللي يدخل الآخر يخرج الأول LIFO). |
| **Synchronous Execution** | كود بيمشي ورا بعضه فوراً سطر بسطر؛ محدش يقدر يقطعه في النص لحد ما يخلص. |
| **Event Loop** | المايسترو اللي واقف جوه الـ Isolate؛ مهمته يبص على الطوابير ويختار مين يشتغل دلوقتي. |
| **Microtask Queue** | طابور "الطوارئ" أو الأولوية العالية للحاجات الصغيرة السريعة زي `scheduleMicrotask` و `Future.microtask` وتكملة `.then()`. |
| **Event Queue** | الطابور العادي لكل الأحداث اللي جاية أو متأجلة زي `Future(...)` و `Timer` وبيانات النت وضغطات الزرار في Flutter. |
| **FIFO (First-In, First-Out)** | قانون الطابور الطبيعي: اللي وقف الأول في الطابور يمشي الأول. |
| **Starvation** | "تجويع" أو تعطيل؛ لما طابور الطوارئ يفضل يتملي كل شوية وميسيبش دور للطابور العادي يشتغل خالص! |

## 4. تشبيه من حياتنا اليومية (Real-Life Analogy)
تخيل **كاشير في سوبرماركت زحمة**:
1. طول ما الكاشير بيضرب طلبات الزبون اللي قدامه دلوقتي على المكنة (ده الـ **Call Stack / Synchronous Code**)، **مستحيل** يسيب الزبون في نص الفاتورة ويروح يعمل حاجة تانية! لازم يخلص الفاتورة كلها الأول.
2. جنبه على المكتب فيه **درج صغير مكتوب عليه "طلبات VIP عاجلة جداً"** (ده الـ **Microtask Queue**)، وقدامه **الطابور العادي بتاع الزباين** (ده الـ **Event Queue**).
3. أول ما الكاشير يخلص الزبون اللي في إيده، **لازم يفضي درج الـ VIP كله لآخر ورقة** قبل ما ينادي أي حد من الطابور العادي.
4. وبعدين ياخد **زبون واحد بس** من الطابور العادي! والغريبة بقى: لو الزبون ده وهو ماشي حدف ورقة جديدة في درج الـ VIP، الكاشير لازم يرجع يخلص درج الـ VIP تاني **قبل** ما ينادي الزبون اللي كان واقف في الطابور العادي من الصبح!

## 5. شرح من الصفر للمبتدئين (Beginner Explanation)
في العادي، برنامج Dart لما يشتغل بيكون ماشي جوه أوضة واحدة فيها عامل واحد بس (بنسميه **Isolate** — وهنتكلم عليه بالتفصيل في الوحدة 04). العامل ده **مبيقدرش يعمل حاجتين في نفس اللحظة**.

طب إزاي التطبيق بتاعك بيستقبل ضغطة زرار، ويعد تايمر، ويجيب داتا من النت، وكلهم من غير ما يضربوا في بعض؟
السر في إن العامل ده بيمشي على **3 خطوات بالترتيب عمره ما بيكسرهم**:

1. **الخطوة الأولى — الكود العادي (Call Stack / Sync):** أي سطر عادي في `main()` بيشتغل في ساعتها من فوق لتحت.
2. **الخطوة الثانية — طابور الأولوية العالية (Microtask Queue):** أول ما الدالة العادية تخلص، الـ Event Loop يروح ينضّف طابور الـ Microtask كله لحد ما يبقى فاضي على البلاطة.
3. **الخطوة الثالثة — الطابور العادي (Event Queue):** لما يتأكد إن طابور الـ Microtask فاضي تماماً، يسحب **حاجة واحدة بس** من طابور الـ Event، يشغّلها، وأول ما تخلص يرجع يبص على طابور الـ Microtask تاني قبل ما يسحب الـ Event اللي بعده!

## 6. الكود بيمشي إزاي سطر بسطر؟ (Step-by-Step Execution)
عشان متتوهش، تعال نمشي على أصغر مثال ([`ex01_sync_microtask_event.dart`](../../examples/01_event_loop/ex01_sync_microtask_event.dart)) حتة حتة:
- سطر `print('1. sync: start');` — ده كود عادي، يتطبع فوراً.
- سطر `Future(() => print('4. event: Future A'));` — خد بالك! دي **مبتطبعش دلوقتي**؛ ده بس بيرمي الوظيفة دي في آخر الـ **Event Queue** ويقولها "استني دورك".
- سطر `scheduleMicrotask(() => print('3. microtask: scheduleMicrotask'));` — ده بيرمي الوظيفة دي في الـ **Microtask Queue** (طابور الـ VIP).
- سطر `Future(() => print('5. event: Future B'));` — بيحجز دور في آخر الـ **Event Queue** بعد `Future A`.
- سطر `print('2. sync: end');` — يتطبع فوراً. كده `main()` خلصت!

دلوقتي `main()` خلصت والـ Call Stack فضي. الـ Event Loop يصحى:
1. يبص على الـ Microtask Queue ← يلاقي `3. microtask` ← يشغلها فوراً!
2. يبص تاني على الـ Microtask Queue ← فاضي!
3. يروح للـ Event Queue ← ياخد أول واحد (`4. event: Future A`) ويشغله.
4. يرجع يبص على الـ Microtask Queue ← فاضي!
5. يروح للـ Event Queue ← ياخد تاني واحد (`5. event: Future B`) ويشغله.

## 7. إيه اللي بيحصل جوه Dart تحت الكبوت؟ (Internal Technical Behavior)
مهم جداً في أي إنترفيو تقيل تفرّق بين حاجتين:
- **اللي لغة Dart بتضمنهولك أكيد (Language Guarantee):**
  - Dart بتضمنلك إن في الـ Isolate الواحد، كودين مش هيتقطعوا في نص بعض (مفيش Thread تاني هييجي يبوظ متغير إنت بتعدله دلوقتي).
  - بتضمنلك إن `scheduleMicrotask` و `Future.microtask` بيروحوا طابور الـ Microtask، وإن أي حاجة في طابور الـ Microtask هتخلص **قبل** ما طابور الـ Event ياخد دوره اللي جاي.
- **تفاصيل التشغيل الداخلية (Runtime / VM Detail):**
  - إزاي الـ Dart VM أو المتصفح بيتواصل مع نظام التشغيل (`epoll` على Linux، أو IOCP على Windows، أو طابور المتصفح على Web) عشان يعرف إن فيه ضغطة شاشة أو رد من الشبكة — دي تفاصيل داخلية بتختلف من نظام لنظام، فما تعتمدش أبداً على توقيتات بالمللي ثانية بين نظامين.

**طب إيه الفرق بين `scheduleMicrotask(fn)` و `Future.microtask(fn)`؟**
- `scheduleMicrotask(fn)`: أسرع وأخف، بتحط دالة `void` في الـ Microtask Queue وخلاص من غير ما ترجعلك `Future`.
- `Future.microtask(fn)`: بتعملك وترجعلك `Future<T>`، وتشغّل `fn` في الـ Microtask Queue، ولو رجعت قيمة أو رمت Error بيتنقلوا أوتوماتيك للـ `Future` ده عشان تعرف تعمله `await` أو `try/catch`.

## 8. كلام أعمق شوية للمستوى المتوسط والمتقدم (Intermediate & Advanced)
### الخدعة الكبيرة: الجدولة المتداخلة (Nested Scheduling)
أشهر فخ في الإنترفيوهات هو ده:
افترض إن فيه **Event A** و **Event B** واقفين في طابور الـ Event Queue بالترتيب ده.
لما ييجي الدور على **Event A**:
1. Event A بيشتغل سطر بسطر.
2. وهو شغال، كودك كتب جواه `Future.microtask(...)` (حجز في طابور الـ VIP) وكتب كمان `Future(...)` اللي هنسميه **Event C** (حجز في آخر طابور الـ Event، يعني ورا Event B!).
3. أول ما Event A يخلص... **الـ Event Loop مش هيروح لـ Event B!**
4. لأ، هيروح يشوف طابور الـ Microtask الأول! فيلاقي الـ Microtask اللي لسه محجوز جوه Event A ويشغله **قبل Event B**، رغم إن Event B كان محجوز قبله من بدري!
5. بعد ما طابور الـ Microtask يفضى تاني، ساعتها يروح يشغل Event B، وبعده Event C.

## 9. رسومات بتوضح الصورة (Mermaid Diagrams & Timelines)

```mermaid
flowchart TD
    Sync["1. تنفيذ الكود العادي على Call Stack"] --> EmptyStack{"هل Call Stack فضي؟"}
    EmptyStack -- أه --> CheckMicro{"هل Microtask Queue فاضي؟"}
    CheckMicro -- لأ --> RunMicro["اسحب وشغّل 1 Microtask"]
    RunMicro --> CheckMicro
    CheckMicro -- أه --> CheckEvent{"هل Event Queue فاضي؟"}
    CheckEvent -- لأ --> RunEvent["اسحب وشغّل 1 Event"]
    RunEvent --> CheckMicro
    CheckEvent -- أه --> Idle["استنى أحداث جديدة أو اقفل البرنامج"]
```

```mermaid
sequenceDiagram
    participant Stack as Call Stack
    participant Micro as Microtask Queue
    participant Event as Event Queue

    Note over Stack: main() بتشغّل السطور العادية (1، 2)
    Stack->>Event: حجز Event A
    Stack->>Micro: حجز Microtask 1
    Stack->>Event: حجز Event B
    Note over Stack: main() خلصت
    Micro->>Stack: تشغيل Microtask 1 (3)
    Event->>Stack: تشغيل Event A (4، 5)
    Stack->>Micro: حجز Microtask جوه A
    Stack->>Event: حجز Event C
    Note over Micro: ده هيشتغل قبل Event B!
    Micro->>Stack: تشغيل Microtask جوه A (6)
    Event->>Stack: تشغيل Event B (7)
    Event->>Stack: تشغيل Event C (8)
```

## 10. أمثلة صغيرة تجربها بإيدك (Small Runnable Examples)
- **المثال الأول (الأساس):** [`examples/01_event_loop/ex01_sync_microtask_event.dart`](../../examples/01_event_loop/ex01_sync_microtask_event.dart) — بيوريك الفرق بين Sync و `scheduleMicrotask` و `Future(...)`.
- **المثال التاني (التداخل):** [`examples/01_event_loop/ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) — بيوريك إزاي `Future.microtask` جوه Event A بيسبق Event B.

## 11. مثال عملي كامل على بعضه (Complete Practical Example)
تعال نشوف الكود الكامل من [`lib/event_loop_tracer.dart`](../../lib/event_loop_tracer.dart) اللي بنختبر بيه الترتيب ده أوتوماتيك:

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

## 12. الكود هيطبع إيه وليه؟ (Expected Output)
لما تشغّل [`ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) هيطبع بالظبط كده:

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
- `1` و `2` اتطبعوا أول حاجة لأنهم سطور عادية في `main()`.
- `3` فضّت طابور الـ Microtask قبل ما أي `Future(...)` يبدأ.
- `Event A` اشتغل وطبع `4` و `5`، وحجز جواه microtask و `Event C`.
- أول ما `Event A` خلص، طابور الـ Microtask اتفضّى (`6`) قبل ما `Event B` (`7`) ياخد دوره، وبعدهم جه `Event C` (`8`).

## 13. بنشوف الكلام ده فين في شغل Flutter؟ (Real-World Flutter Use Cases)
- **جوه `initState()`:** ساعات بتكون محتاج تنفذ حاجة صغيرة بعد ما الدالة الحالية تخلص فوراً (مثلاً تدي إشارة لـ controller)، فبتشوف ناس بتستخدم `Future.microtask(...)` — أما لو عايز تقيس مقاسات Widget بعد ما يترسم على الشاشة، فده مكانه `WidgetsBinding.instance.addPostFrameCallback` على الـ Event/Frame pipeline.
- **فهم `.then()`:** لما `Future` يخلص، الكود اللي جوه `.then()` بيتحط في الـ **Microtask Queue**، يعني بيتنفذ بسرعة جداً قبل ما المستخدم يدوس ضغطة جديدة أو الفريم الجاي يترسم.

## 14. امتى تستخدمه وامتى تبعد عنه؟ (When to Use & When Not to Use)
- **استخدم `scheduleMicrotask` أو `Future.microtask`:** بس لما يكون عندك حاجة خفيفة جداً ومستعجلة فعلاً لازم تحصل قبل الـ Event اللي جاي.
- **ابعد عنهم تماماً:** في الحسابات التقيلة أو لما دالة microtask تفضل تحجز نفسها تاني في loop (`void loop() => scheduleMicrotask(loop);`) — لأنك كده هتحبس التطبيق كله ومفيش زرار هيستجيب ولا فريم هيترسم!

## 15. غلطات مشهورة الناس بتقع فيها (Common Mistakes & Misconceptions)
1. **تفتكر إن `Future(() => ...)` بيتنفذ لحظتها:** لأ، ده بيتأجل في آخر الـ Event Queue.
2. **تفتكر إن `Event B` هيشتغل بعد `Event A` علطول:** لأ، لو `Event A` حجز microtask جواه، الـ microtask ده هيسبق `Event B`.
3. **تفتكر إن طابور الـ Microtask شغال على Thread تاني:** لأ، كل الطوابير شغالة بالدور على نفس الـ Isolate الواحد.

## 16. حكاية السرعة والأداء (Performance Considerations)
- لأن طابور الـ Microtask بيوقف طابور الـ Event، كل ما تحط فيه شغل تقيل، إنت بتأخر رسم فريمات شاشة Flutter وبتعمل تقطيع.
- خلي أي microtask خفيفة جداً (`O(1)` وبسيطة).

## 17. بيفرق إزاي بين الموبايل والويب؟ (Platform-Specific Limitations)
- سواء شغال موبايل/ديسكتوب (Native VM) أو متصفح (Web)، Dart بتحافظ على نفس قاعدة الأولوية: الـ Microtasks تخلص قبل الـ Event الجاي. على الويب الطوابير دي بتركب فوق طابور الـ microtasks وطابور المهام بتوع المتصفح نفسه.

## 18. نصايح من الآخر عشان كودك يطلع نضيف (Best Practices)
- في أغلب شغلك اكتب `async` و `await` نضاف ومتحشرش `scheduleMicrotask` من غير سبب قوي.
- لو احتجت microtask، استخدم `Future.microtask` عشان بترجعلك `Future` تعرف تمسك أخطاؤه بدل ما يضيع الـ Error.

## 19. أسئلة إنترفيو وإزاي ترد عليها (Interview Questions)

### س1: إيه الفرق بين الـ Microtask Queue والـ Event Queue في Dart؟
- **الرد الصح اللي تقوله:** "في الـ Event Loop بتاع Dart، الكود العادي (Synchronous) بيخلص الأول، وبعدين الـ Event Loop يفضّي الـ **Microtask Queue** كله (`scheduleMicrotask` و `Future.microtask` وتكملة الـ `Future`) قبل ما ياخد **حاجة واحدة بس** من الـ **Event Queue** (`Future(...)` و `Timer` والـ UI events). وبعد ما الـ Event ده يخلص، يرجع يفضّي الـ Microtask Queue تاني قبل ما ياخد Event جديد."
- **غلط مشهور وليه غلط:** *"الـ Microtask بيشتغل على Thread تاني في الخلفية قبل الـ Events."* ← غلط، الاتنين شغالين على **نفس** الـ Isolate Thread بالدور، والفرق بس في أولوية الطابور.

### س2: لو Event A عمل `Future.microtask` وكان فيه Event B مستني قبله، مين يتطبع الأول بعد Event A؟
- **الرد الصح اللي تقوله:** "الـ Microtask اللي جوه Event A هيسبق Event B، لأن الـ Event Loop بعد كل Event بيخلص لازم يفضّي طابور الـ Microtask تاني قبل ما يسحب Event جديد."
- **غلط مشهور وليه غلط:** *"Event B يشتغل الأول عشان اتحجز قبلهم."* ← غلط، قانون الأول فالأول جوه نفس الطابور بس، وطابور الـ Microtask دايماً بيكسب.

## 20. تمرين تحله بإيدك + الحل لوحده (Practical Exercises & Solutions)
- **التمرين (اكتب توقعك الأول وشغّله):** [`exercises/01_event_loop/predict_order_exercise.dart`](../../exercises/01_event_loop/predict_order_exercise.dart)
- **الحل (بص عليه بعد ما تحاول):** [`solutions/01_event_loop/predict_order_solution.dart`](../../solutions/01_event_loop/predict_order_solution.dart)
- **الاختبارات:** [`test/module_01_event_loop_test.dart`](../../test/module_01_event_loop_test.dart)

## 21. الزتونة — الخلاصة في كلمتين (Key Takeaways)
- الكود العادي (Sync) بيخلص كله الأول.
- الـ Microtask Queue بيتنضف على الآخر قبل أول Event وبين كل Event والتاني.
- كتر الـ Microtasks يحبس رسم شاشة Flutter ويعمل Starvation.

## 22. المصادر الرسمية (Official References)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Mermaid Diagrams](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)
