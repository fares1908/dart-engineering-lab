**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [الرئيسية](../../README.ar.md) | [خريطة المذاكرة](../../ROADMAP.md) | [اللي بعده: الدرس 02 ←](../02-async-await/README.ar.md)

# الدرس 01 — الـ Event Loop وإزاي Dart بترتّب الكود

## 1. هتتعلم إيه هنا؟ (Learning Objectives)
بعد ما تخلص الدرس ده هتفهم:
- إزاي الـ `Call Stack` والـ `Microtask Queue` والـ `Event Queue` متقسمين جوه Dart ومين بيسبق مين.
- إزاي تتوقع ترتيب الطباعة بالظبط لو اتجمع كود عادي (`Sync`) مع `scheduleMicrotask` و `Future.microtask` و `Future(...)`.
- إيه اللي بيحصل لما تحط Microtask جوه Event، وليه بيعدّي قدام كل الـ Events اللي مستنية قبله.
- ليه لو كترت الـ Microtasks زيادة عن اللزوم، شاشة Flutter ممكن تقف ومترسمش فريمات.

## 2. محتاج تبقى عارف إيه الأول؟ (Prerequisites)
- أساسيات Dart العادية بس (`main()`، الدوال، `print()`).
- غير كده مش محتاج حاجة، بنبدأ من الصفر.

## 3. المصطلحات المهمة (Technical Terminology)
دي شوية كلمات إنجليزي هتعدي علينا كتير، خليك عارف معناها من الأول عشان لما تقابلها في الشغل أو الإنترفيو:

| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **Call Stack** | المكان اللي بيتنفذ فيه الكود العادي دالة ورا دالة؛ آخر دالة دخلت هي أول دالة بتخلص وتخرج (LIFO). |
| **Synchronous Execution** | كود ماشي سطر ورا سطر في ساعتها؛ مفيش أي حاجة تقدر تقطعه في النص لحد ما يخلص. |
| **Event Loop** | المسؤول اللي جوه الـ Isolate اللي بيلف على الطوابير ويختار إيه اللي هيشتغل دلوقتي. |
| **Microtask Queue** | طابور الأولوية العالية للحاجات السريعة الصغيرة زي `scheduleMicrotask` و `Future.microtask` وتكملة `.then()`. |
| **Event Queue** | الطابور العادي لكل الأحداث التانية زي `Future(...)` و `Timer` وبيانات النت وضغطات الزرار في Flutter. |
| **FIFO (First-In, First-Out)** | نظام الطابور العادي: اللي وقف الأول يمشي الأول. |
| **Starvation** | لما طابور الأولوية العالية يتملي كل شوية وميسيبش دور للطابور العادي يشتغل خالص. |

## 4. تشبيه بسيط يقرب الفكرة (Real-Life Analogy)
تخيل **كاشير في سوبرماركت زحمة**:
1. طول ما الكاشير بيضرب طلبات الزبون اللي قدامه دلوقتي على المكنة (ده الـ **Call Stack / Sync Code**)، مستحيل يسيبه في نص الفاتورة ويروح يعمل حاجة تانية! لازم يخلص الفاتورة كلها الأول.
2. جنبه على المكتب فيه **درج صغير للطلبات المستعجلة جداً** (ده الـ **Microtask Queue**)، وقدامه **الطابور العادي بتاع الزباين** (ده الـ **Event Queue**).
3. أول ما الزبون اللي قدامه يحاسب ويمشي، الكاشير **لازم يخلص كل الورق اللي في الدرج المستعجل لحد ما يفضى خالص** قبل ما ينادي أي حد من الطابور العادي.
4. وبعدين ياخد **زبون واحد بس** من الطابور العادي! واللي بيحصل هنا: لو الزبون ده وهو بيتحاسب حط ورقتين جداد في الدرج المستعجل، الكاشير يرجع يخلصهم الأول *تاني* **قبل** ما ينادي الزبون اللي واقف في الطابور العادي من بدري!

**توقّع قبل ما تكمّل.** تفتكر الحروف التلاتة هتظهر بأي ترتيب؟ جرّب تكتب توقّعك قبل ما تفتح الإجابة.

```dart
import 'dart:async';

void main() {
  Future<void>(() {
    scheduleMicrotask(() => print('M'));
    print('A');
  });
  Future<void>(() => print('B'));
}
```

<details>
<summary>شوف الإجابة</summary>

هتشوف `A` وبعدين `M` وبعدين `B`. الطباعة جوّه A بتحصل فورًا. أول ما A تخلص، الـmicrotask تاخد دورها قبل B.

</details>

## 5. الفكرة من الصفر (Beginner Explanation)
في العادي، برنامج Dart بيبدأ جوه أوضة واحدة فيها عامل واحد بس (بنسميه **Isolate** — هنتكلم عنه بالتفصيل في الدرس 04). العامل ده **بيعمل حاجة واحدة بس في اللحظة الواحدة**.

طب إزاي التطبيق بتاعك بيستقبل ضغطة صباعك، ويعد تايمر، ويجيب داتا من السيرفر من غير ما الدنيا تخش في بعضها؟
لأنه ماشي على **3 خطوات بالترتيب** عمره ما بيكسرهم:

1. **الخطوة الأولى — الكود العادي (Sync / Call Stack):** أي سطر عادي في `main()` بيشتغل فوراً من فوق لتحت.
2. **الخطوة الثانية — طابور المستعجل (Microtask Queue):** أول ما `main()` تخلص، بيروح ينضّف طابور الـ Microtask كله حتة حتة لحد ما يفضى خالص.
3. **الخطوة الثالثة — الطابور العادي (Event Queue):** لما يتأكد إن طابور الـ Microtask فاضي تماماً، يسحب **حاجة واحدة بس** من طابور الـ Event، يشغّلها، وأول ما تخلص يرجع يبص على طابور الـ Microtask تاني قبل ما يسحب الـ Event اللي بعده.

## 6. الكود شغال إزاي خطوة بخطوة (Step-by-Step Execution)
تعالى نمشي على أصغر مثال ([`ex01_sync_microtask_event.dart`](../../examples/01_event_loop/ex01_sync_microtask_event.dart)) واحدة واحدة:
- `print('1. sync: start');` ← ده كود عادي، بيتطبع فوراً.
- `Future(() => print('4. event: Future A'));` ← خد بالك! دي **مبتطبعش دلوقتي**؛ ده بس بيرمي الوظيفة دي في آخر الـ **Event Queue** ويكمل.
- `scheduleMicrotask(() => print('3. microtask: scheduleMicrotask'));` ← ده بيرمي الوظيفة في **Microtask Queue** (الطابور المستعجل).
- `Future(() => print('5. event: Future B'));` ← بيحجز مكان في آخر الطابور العادي بعد `Future A`.
- `print('2. sync: end');` ← بيتطبع فوراً. وكده `main()` خلصت.

دلوقتي `main()` خلصت والـ Call Stack فضي. الـ Event Loop يبدأ يبص:
1. فيه حاجة في طابور الـ Microtask؟ أه، `3. microtask` ← يشغلها فوراً.
2. لسه فيه حاجة في الـ Microtask؟ لأ، فضي.
3. يروح للـ Event Queue ← ياخد أول واحد (`4. event: Future A`) ويشغله.
4. يرجع يبص على الـ Microtask تاني ← فاضي.
5. ياخد تاني واحد من الـ Event Queue (`5. event: Future B`) ويشغله.

## 7. إيه اللي بيحصل جوه Dart؟ (Internal Technical Behavior)
في الإنترفيو مهم تفرّق بين حاجتين:
- **اللي لغة Dart بتضمنهولك أكيد (Language Guarantee):**
  - جوه الـ Isolate الواحد، مستحيل دالتين يقطعوا بعض في النص ويبوظوا متغير واحد.
  - `scheduleMicrotask` و `Future.microtask` بيروحوا طابور الـ Microtask، والطابور ده لازم يفضى تماماً قبل ما الـ Event اللي جاي يشتغل.
- **تفاصيل التشغيل الداخلية (Runtime / VM Detail):**
  - إزاي الـ Dart VM أو المتصفح بيتكلم مع نظام التشغيل (`epoll` على Linux، أو `kqueue` على macOS، أو IOCP على Windows، أو حلقة المتصفح على Web) عشان يجيب أحداث النت أو الشاشة — دي تفاصيل داخلية بتختلف من نظام لنظام، فما تبنيش كودك على افتراضات توقيت دقيقة بالمللي ثانية بين الأجهزة.

**طب إيه الفرق بين `scheduleMicrotask(fn)` و `Future.microtask(fn)`؟**
- `scheduleMicrotask(fn)`: خفيفة وبسيطة، بتحط دالة `void` في الـ Microtask Queue وخلاص من غير ما ترجع `Future`.
- `Future.microtask(fn)`: بترجعلك `Future<T>` وتنقل النتيجة أو الـ Error جواه، عشان تعرف تعمله `await` وتمسك أخطاءه بـ `try/catch`.

## 8. تفاصيل أعمق شوية (Intermediate & Advanced)
### فخ الجدولة المتداخلة (Nested Scheduling)
دي أشهر حتة بتلخبط الناس في الإنترفيوهات:
تخيل إن **Event A** و **Event B** واقفين في الـ `Event Queue` بالترتيب ده.
لما ييجي الدور على **Event A**:
1. Event A بيشتغل سطر بسطر.
2. وهو شغال، كودك كتب جواه `Future.microtask(...)` (حجز في طابور الـ Microtask) وكتب كمان `Future(...)` اللي هنسميه **Event C** (حجز في آخر الـ Event Queue، يعني ورا Event B).
3. أول ما Event A يخلص... **الـ Event Loop مش هيروح لـ Event B!**
4. لأ، بيرجع يبص على طابور الـ Microtask الأول! هيلاقي الـ Microtask اللي لسه متحجز جوه Event A فينفذه **قبل Event B**، مع إن Event B واقف في الطابور من بدري.
5. بعد ما طابور الـ Microtask يفضى تاني، ساعتها يروح يشغل Event B، وبعده Event C.

## 9. رسومات توضيحية (Mermaid Diagrams & Timelines)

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
    Note over Micro: ده هيشتغل قبل Event B!
    Micro->>Stack: شغّل Microtask جوه A (6)
    Event->>Stack: شغّل Event B (7)
    Event->>Stack: شغّل Event C (8)
```

## 10. أمثلة صغيرة تقدر تشغلها (Small Runnable Examples)
- **المثال الأول:** [`examples/01_event_loop/ex01_sync_microtask_event.dart`](../../examples/01_event_loop/ex01_sync_microtask_event.dart) — بيوريك ترتيب Sync ثم `scheduleMicrotask` ثم `Future(...)`.
- **المثال التاني:** [`examples/01_event_loop/ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) — بيوريك إزاي `Future.microtask` جوه Event A سبق Event B.

## 11. مثال عملي كامل (Complete Practical Example)
ده الكود اللي في [`lib/event_loop_tracer.dart`](../../lib/event_loop_tracer.dart) واللي بنختبره في الـ Test عشان نضمن إن الترتيب ثابت دايماً:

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

## 12. المخرجات المتوقعة وسببها (Expected Output)
لما تشغل [`ex02_nested_microtasks_and_events.dart`](../../examples/01_event_loop/ex02_nested_microtasks_and_events.dart) هيطبع:

```text
1. sync: start
2. sync: end
3. microtask: top-level
4. event A: start
5. event A: end
6. microtask: queued inside event A
7. event B: queued at top level
8. event C: queued inside event A
```

**ليه طلع بالترتيب ده؟**
- `1` و `2` اتطبعوا الأول لأنهم سطور عادية في `main()`.
- `3` كانت في طابور الـ Microtask فخلصت قبل ما أي `Future(...)` يبدأ.
- `Event A` اشتغل وطبع `4` و `5`، وحجز جواه microtask و `Event C`.
- قبل ما يروح لـ `Event B`، رجع فضّى الـ Microtask (`6`) الأول، وبعدين راح لـ `Event B` (`7`)، وفي الآخر جه `Event C` (`8`).

## 13. بنشوف ده فين في مشاريع Flutter؟ (Real-World Flutter Use Cases)
- **جوه `initState()`:** ساعات بتحتاج تشغّل خطوة صغيرة بعد ما `initState` يخلص فوراً، فناس بتستخدم `Future.microtask(...)` — أما لو عايز تقيس مقاسات Widget بعد ما اترسم على الشاشة، فده مكانه `WidgetsBinding.instance.addPostFrameCallback` على طابور الفريمات.
- **توقيت `.then()`:** لما `Future` يخلص، الكود اللي جوه `.then()` بيتحط في الـ **Microtask Queue**، يعني بيتنفذ بسرعة جداً قبل ما الشاشة ترسم الفريم الجاي أو تستقبل ضغطة جديدة.

## 14. امتى تستخدمه وامتى لأ؟ (When to Use & When Not to Use)
- **استخدم `scheduleMicrotask` أو `Future.microtask`:** في حاجة خفيفة وسريعة جداً ولازم تحصل قبل أي Event جديد.
- **بلاش تستخدمه:** في أي حسابات تقيلة أو في دالة بتنادي نفسها جوه microtask (`void loop() => scheduleMicrotask(loop);`) — لأنك كده بتخنق الـ Event Queue وتوقّف رسم الشاشة خالص.

## 15. أشهر الغلطات (Common Mistakes & Misconceptions)
1. **تفتكر إن `Future(() => ...)` بيتنفذ لحظتها:** لأ، ده بيتحجز في آخر الـ Event Queue.
2. **تفتكر إن `Event B` هيدخل بعد `Event A` علطول:** لأ، لو `Event A` رمى microtask، المايكروتاسك هيعدّي قبله.
3. **تفتكر إن الـ Microtask ده Thread تاني:** لأ، كله شغال بالترتيب جوه نفس الـ Isolate.

## 16. الأداء والسرعة (Performance Considerations)
- لأن الـ Microtask Queue بيأخّر الـ Event Queue (اللي فيه رسم الفريمات وضغطات الشاشة)، أي تأخير فيه بيخلي الشاشة تقطّع.
- خلي أي microtask خفيفة وسريعة (`O(1)`).

## 17. الفرق بين الموبايل والويب (Platform-Specific Limitations)
- سواء موبايل/كمبيوتر أو ويب، Dart ضامنلك نفس ترتيب الأولوية: الـ Microtasks تخلص قبل أي Event جديد. على الويب الطوابير دي بتركب فوق طابور الـ microtasks وطابور المهام في المتصفح.

## 18. نصايح لشغل نضيف (Best Practices)
- اكتب `async` و `await` في شغلك العادي ومتستخدمش `scheduleMicrotask` من غير سبب واضح.
- لو احتجت microtask استخدم `Future.microtask` عشان بترجعلك `Future` تعرف تمسك أخطاءه.

## 19. أسئلة إنترفيو وإجاباتها (Interview Questions)

### س1: إيه الفرق بين الـ Microtask Queue والـ Event Queue في Dart؟
- **الإجابة الصح:** "في الـ Event Loop، الكود العادي بيخلص الأول خالص. بعدها Dart بتفضي الـ **Microtask Queue** كله (`scheduleMicrotask` و `Future.microtask` وتكملة الـ `Future`) قبل ما تاخد **عنصر واحد بس** من الـ **Event Queue** (`Future(...)` و `Timer` والـ UI والنت). وكل ما عنصر من الـ Event Queue يخلص، بترجع تفضي الـ Microtask Queue تاني قبل ما تاخد اللي بعده."
- **غلط مشهور وليه غلط:** *"الـ Microtasks بتشتغل على Thread في الخلفية قبل الـ Events."* ← غلط، الاتنين على **نفس الـ Thread الواحد** والفرق في أولوية الطابور بس.

### س2: لو Event A عمل `Future.microtask` وكان فيه Event B واقف قبله، مين يشتغل الأول بعد Event A؟
- **الإجابة الصح:** "الـ Microtask اللي اتعمل جوه Event A هيسبق Event B، لأن الـ Event Loop لازم يفضي طابور الـ Microtask تاني بعد كل Event قبل ما يسحب Event جديد."
- **غلط مشهور وليه غلط:** *"Event B عشان اتحجز بدري."* ← غلط، الـ Microtask Queue دايماً له أولوية على الـ Event Queue.

## 20. تمرين تحله بإيدك (والحل منفصل) (Practical Exercises & Solutions)
- **التمرين:** [`exercises/01_event_loop/predict_order_exercise.dart`](../../exercises/01_event_loop/predict_order_exercise.dart)
- **الحل (بص عليه بعد ما تحاول):** [`solutions/01_event_loop/predict_order_solution.dart`](../../solutions/01_event_loop/predict_order_solution.dart)
- **الاختبارات:** [`test/module_01_event_loop_test.dart`](../../test/module_01_event_loop_test.dart)

## 21. الخلاصة السريعة (Key Takeaways)
- الكود العادي (Sync) بيخلص كله الأول.
- طابور الـ Microtask بيتفضى بالكامل قبل أول Event وبين كل Event والتاني.
- كتر الـ Microtasks بيعطل رسم شاشة Flutter ويعمل Starvation.

## 22. المصادر الرسمية (Official References)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)
- [GitHub Mermaid Diagrams](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)
