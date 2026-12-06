**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← اللي قبله: الوحدة 02](../02-async-await/README.ar.md) | [الصفحة الرئيسية](../../README.ar.md) | [اللي بعده: الوحدة 04 ←](../04-isolates/README.ar.md)

# الوحدة 03 — الـ `Completer` (الريموت كنترول بتاع الـ `Future`)

## 1. هتطلع بإيه من الدرس ده؟ (Learning Objectives)
بعد ما تخلص الدرس ده، هتفهم بإيدك وبوضوح:
- ليه أصلاً اخترعوا حاجة اسمها `Completer<T>` وإيه الفرق بينه وبين الـ `Future<T>`.
- إزاي تستخدم `Completer<T>` و `Completer<void>` و `future` و `complete()` و `completeError()` و `isCompleted`.
- ليه لو ناديت `complete()` مرتين على نفس الـ `Completer` الكود بيضرب `StateError`، وإزاي تحمي نفسك منه.
- إزاي تحوّل أي مكتبة قديمة شغالة بالـ Callbacks إلى دالة نضيفة بترجع `Future` تعرف تعمله `await`.
- ليه `completer.future.timeout(...)` **مش بتقفل** الـ `Completer` الأصلي ولا بتلغي العملية الأصلية، وإزاي تعمل Retry آمن بـ `Completer` جديد.

## 2. محتاج تكون عارف إيه قبل ما تبدأ؟ (Prerequisites)
- [الوحدة 01 — المايسترو اللي بينظم الكود: الـ Event Loop](../01-event-loop/README.ar.md)
- [الوحدة 02 — الـ Futures و `async` / `await` وميزانية الفريم](../02-async-await/README.ar.md)

## 3. المصطلحات اللي هتقابلك في الطريق (Technical Terminology)
| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **`Completer<T>`** | جهاز تحكم في `dart:async` بيصنع `Future<T>` ويخليك إنت اللي تقفله بإيدك من أي مكان تاني بعدين. |
| **`completer.future`** | البون الفاضي اللي بتديه لغيرك يستنى عليه (`await` أو `.then()`)، وميقدرش يقفله من عنده. |
| **`complete([value])`** | زرار النجاح؛ بتدوسه لما النتيجة تجهز عشان تفك الانتظار (أو فاضي في `Completer<void>`). |
| **`completeError(error, [stackTrace])`** | زرار الطوارئ؛ بتدوسه لما تحصل مشكلة عشان اللي عامل `await` يمسكها في `try/catch`. |
| **`isCompleted`** | لمبة بتقولك `true` أو `false` — هل البون ده اتقفل قبل كده ولا لسه مستني؟ |
| **Double Completion** | غلطة إنك تقفل نفس الـ `Completer` مرتين، وساعتها Dart بتضرب `StateError` في وشك. |
| **Callback-to-Future Adapter** | تغليف دالة قديمة شغالة بـ `onSuccess`/`onError` جوه `Completer` عشان ترجع `Future`. |

## 4. تشبيه من حياتنا اليومية (Real-Life Analogy)
تخيل معاك **ظرف فاضي ومقفول، ومعاك ريموت كنترول**:
- في الدالة الـ `async` العادية، المطبخ بيطبخ الأكل ويطلعه في ساعتها بكلمة `return`.
- مع الـ **`Completer`** بقى، إنت بتدي الشخص اللي بيناديك **تذكرة انتظار فاضية (`completer.future`)**، وتفضل شايل **الريموت (`completer`)** في جيبك.
- أي حد معاه التذكرة دي يقدر **يستنى بس (`await`)** — مستحيل يلعب في النتيجة أو يكتب حاجة من عنده!
- وبعدها، من مكان تاني خالص (زي Callback أو Listener أو Event)، تدوس على زرار النجاح (`complete`) أو زرار الفشل (`completeError`) — **ومسموحلك تدوس الزرار مرة واحدة بس!**

## 5. شرح من الصفر للمبتدئين (Beginner Explanation)
سؤال حلو: *"طب ليه مخلوش الـ `Future<T>` نفسه فيه دالة `future.complete(x)` وخلاص؟"*
السبب هو الأمان وفصل الصلاحيات (**Encapsulation**):
- **اللي بيستنى (`Future<T>`):** للقراءة بس! ياخد النتيجة أو الـ Error، وميقدرش يقفل الوعد من بره ويبوظه.
- **اللي بينفذ الشغل (`Completer<T>`):** للتحكم والكتابة بس، وبيفضل مستخبي جوه الكود المسؤول عن الشغل.

طيب بنحتاجه امتى؟ لما تقابل حاجة **مش بترجع `Future` أصلاً** — زي مكتبة قديمة بتقولك *"اديني دالة `onSuccess` ودالة `onError`"*، أو حدث جاي من Stream، أو Handshake مع Isolate. هنا `Completer` هو الكوبري اللي بيحول الكلام ده لـ `async` و `await`.

## 6. الكود بيمشي إزاي سطر بسطر؟ (Step-by-Step Execution)
امشِ مع [`ex02_callback_to_future.dart`](../../examples/03_completer/ex02_callback_to_future.dart) خطوة بخطوة:
1. الـ `main()` بتنادي `fetchAddressAsync()`.
2. الدالة بتعمل `final completer = Completer<String>();` (ساعتها `isCompleted` بتكون `false`).
3. بتنادي الدالة القديمة `legacyFetchAddress(...)` وتبعتلها `onSuccess` و `onError`.
4. `fetchAddressAsync()` بترجع `completer.future` فوراً وهو لسه Pending.
5. الـ `main()` بتقف عند `await fetchAddressAsync()` مستنية.
6. بعد 15ms، الدالة القديمة تخلص وتنادي `onSuccess('Cairo, Egypt')`.
7. جوه `onSuccess`، بنشيك الأول `if (!completer.isCompleted)` وبعدين ننادي `completer.complete('Cairo, Egypt')` — في اللحظة دي `isCompleted` تبقى `true` والـ `main()` تكمل وتستلم `'Cairo, Egypt'`.

## 7. إيه اللي بيحصل جوه Dart تحت الكبوت؟ (Internal Technical Behavior)
- **ضمان اللغة والمكتبة القياسية:**
  - `Completer()` العادي بيعمل كائن داخلي `_AsyncCompleter<T>` مربوط بـ `_Future<T>` فاضي.
  - أول ما تنادي `complete()` أو `completeError()`، الحالة بتتقفل فوراً (`isCompleted` بتبقى `true` عشان محدش يقفله تاني)، وبعدها أي حد كان مستني بالـ `await` أو `.then()` بيتجدول في الـ **Microtask Queue** عشان يكمل بعد السطر الحالي من غير مفاجآت.
  - لو ناديت `complete()` أو `completeError()` تاني بعد ما اتقفل، بيضرب فوراً `StateError('Future already completed')`.
- **حتة إضافية (`Completer.sync()`):**
  - `dart:async` فيها كمان `Completer.sync()` وده بينادي اللي مستنيين **فوراً في نفس اللحظة** ساعة `complete()`. التوثيق الرسمي بيقولك ابعد عنه إلا لو إنت فاهم كويس أوي إنه في آخر سطر في الـ callback، عشان ميبوظش ترتيب الكود.
- **معلومة بتوقع ناس كتير في الـ Timeout (`future.timeout(...)`):**
  - لما تكتب `completer.future.timeout(duration)`، ده بيعمل **`Future` جديد مؤقت** يضرب `TimeoutException` لو الوقت خلص.
  - **ركز هنا:** الـ `timeout` **مش بيقفل الـ `Completer` الأصلي** (`completer.isCompleted` بتفضل `false` زي ما هي!)، ومش بيلغي الـ `Timer` أو طلب الشبكة اللي شغال ورا!

## 8. كلام أعمق شوية للمستوى المتوسط والمتقدم (Intermediate & Advanced)
### يعني إيه `Completer<void>`؟
لما تكون مش مستني قيمة ترجع، بس مستني **"إشارة إن الخطوة دي خلصت"** (زي مثلاً السيرفر أو الداتا بيز فتحت وجاهزة)، بتعمل `Completer<void>()` وبتنادي `completer.complete()` فاضية من غير أقواس.

### إزاي تعمل Timeout و Retry صح من غير ما تتلخبط؟
بما إن `.timeout()` بتسيب الـ `Completer` الأصلي مفتوح والـ callback القديم لسه حيّ:
1. **إوعى أبداً تعيد استخدام نفس الـ `Completer` في المحاولة التانية!** لو الرد المتأخر بتاع المحاولة الأولى جه وإنت في المحاولة التانية، هتضرب `StateError` أو هتاخد نتيجة غلط قديمة!
2. **في كل Retry، اعمل `Completer` جديد خالص.**
3. **اقفل أي Callback متأخر بـ `if (!completer.isCompleted)`** عشان لما الرد القديم يوصل متأخر يعدي بهدوء من غير Error.
4. لو الحاجة اللي في الخلفية ليها طريقة تتلغي (زي `timer.cancel()` أو `subscription.cancel()`), الغيها بإيدك وقت الـ Timeout.

## 9. رسومات بتوضح الصورة (Mermaid Diagrams & Timelines)

```mermaid
stateDiagram-v2
    [*] --> Pending: "عملنا Completer جديد (isCompleted == false)"
    Pending --> CompletedValue: "complete(value)"
    Pending --> CompletedError: "completeError(error)"
    CompletedValue --> [*]: "isCompleted == true"
    CompletedError --> [*]: "isCompleted == true"
    Pending --> TimedOutDerivedFuture: "future.timeout() رمى TimeoutException"
    TimedOutDerivedFuture --> Pending: "الـ Completer الأصلي لسه مستني!"
```

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant Attempt1 as Completer #1
    participant Timer1 as Callback #1
    participant Attempt2 as Completer #2

    Caller->>Attempt1: await attempt1.future.timeout(15ms)
    Note over Caller,Attempt1: عند 15ms: ضرب TimeoutException!
    Note over Attempt1: attempt1.isCompleted لسه false!
    Caller->>Attempt2: المحاولة التانية بتعمل Completer #2 جديد
    Timer1-->>Attempt1: الرد المتأخر جه عند 40ms -> بيقفل #1 بأمان
    Attempt2-->>Caller: Completer #2 يرجّع النتيجة الجديدة بنجاح
```

## 10. أمثلة صغيرة تجربها بإيدك (Small Runnable Examples)
- **المثال 01:** [`examples/03_completer/ex01_completer_basics.dart`](../../examples/03_completer/ex01_completer_basics.dart) — الأساسيات و `Completer<void>` و `completeError` وضرب `StateError`.
- **المثال 02:** [`examples/03_completer/ex02_callback_to_future.dart`](../../examples/03_completer/ex02_callback_to_future.dart) — تحويل دالة Callbacks إلى `Future`.
- **المثال 03:** [`examples/03_completer/ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart) — إثبات عملي إن الـ Timeout لا بيلغي العملية ولا بيقفل الـ `Completer` الأصلي، وإزاي نعمل Retry آمن.

## 11. مثال عملي كامل على بعضه (Complete Practical Example)
من ملف [`examples/03_completer/ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart):

```dart
import 'dart:async';

Future<String> attemptOperation({
  required Duration operationDelay,
  required Duration timeout,
  required String resultLabel,
  required List<String> sideEffectLog,
  void Function(Completer<String>)? onCreated,
}) {
  final completer = Completer<String>();
  onCreated?.call(completer);

  Timer(operationDelay, () {
    sideEffectLog.add('Underlying callback for $resultLabel still ran!');
    if (!completer.isCompleted) {
      completer.complete(resultLabel);
    }
  });

  return completer.future.timeout(timeout);
}
```

## 12. الكود هيطبع إيه وليه؟ (Expected Output)
لما تشغل [`ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart):

```text
Attempt 1 timed out!
Original completer.isCompleted right after timeout: false
Late observation: Underlying callback for Attempt-1 still ran!
Attempt 1 completer.isCompleted after late callback: true
Retry succeeded with fresh Completer -> Attempt-2
```

**ليه طلع كده؟**
- عند 15ms، `.timeout()` رمى `TimeoutException`، لكن `attempt1Completer.isCompleted` كانت لسه `false`!
- عند 40ms، التايمر بتاع المحاولة الأولى اشتغل عادي وكتب في `sideEffectLog` — وده دليل إن `.timeout()` ملغاش الشغل اللي في الخلفية!
- المحاولة التانية اشتغلت على `Completer` جديد تماماً ورجعت النتيجة من غير أي لخبطة.

## 13. بنشوف الكلام ده فين في شغل Flutter؟ (Real-World Flutter Use Cases)
- **خريطة جوجل (`GoogleMap`):** الخريطة بتديك الـ `GoogleMapController` جوه callback اسمه `onMapCreated`. فبتعمل `Completer<GoogleMapController>()` عشان أي زرار عايز يحرك الكاميرا يعمل `await _controller.future`.
- **مكتبات قديمة أو Bluetooth / SDKs:** تغليف `onConnected` و `onFailed` جوه `Future` نضيف في الـ Repository.
- **كتابة الـ Unit Tests:** ترجّع `completer.future` من Mock Repository عشان توقف الزمن وتتأكد إن الشاشة طلعت `LoadingState` قبل ما إنت تقفل الـ `Completer` بإيدك!

## 14. امتى تستخدمه وامتى تبعد عنه؟ (When to Use & When Not to Use)
- **استخدم `Completer`:** لما تحوّل Callback أو Event أو Handshake مع Isolate إلى `Future`، أو في الـ Tests للتحكم في وقت النتيجة.
- **ابعد عنه تماماً:** لو الدالة اللي بتكلمها أصلاً بترجع `Future`! لَفّ الـ `Future` جوه `Completer` غلط مشهور بيكبر الكود على الفاضي وممكن ينسيك تنقل الـ Error.

## 15. غلطات مشهورة الناس بتقع فيها (Common Mistakes & Misconceptions)
1. **تنادي `complete()` مرتين من غير ما تشيك `!completer.isCompleted`:** هيضرب `StateError`.
2. **تنسى تنادي `completeError()` لما تحصل غلطة:** اللي عامل `await` هيفضل مستني ليوم القيامة!
3. **تستخدم نفس الـ `Completer` في الـ Retry بعد الـ Timeout:** المحاولة الأولى هتضرب في التانية.
4. **تفتكر إن `.timeout()` بيلغي الـ Timer أو الطلب الأصلي:** لأ، ده بس بيوقف انتظارك إنت.

## 16. حكاية السرعة والأداء (Performance Considerations)
- تكلفة `Completer` تافهة جداً ومش بتأثر على الأداء.
- بس لو عملت `Completer` وربطت عليه listeners تقيلة وبعدين نسيته ومقفلتوش أبداً، هيفضل حاجز الحاجات دي في الميموري لحد ما يتمسح.

## 17. بيفرق إزاي بين الموبايل والويب؟ (Platform-Specific Limitations)
- `Completer<T>` موجود في `dart:async` الأساسية وشغال بنفس الطريقة بالظبط على الموبايل والكمبيوتر والويب من غير أي فرق.

## 18. نصايح من الآخر عشان كودك يطلع نضيف (Best Practices)
- خبّي الـ `Completer` جوه الكلاس (`private`) وطلّع بس `completer.future`.
- دايماً حط `if (!completer.isCompleted)` جوه أي callback قبل ما تقفله.
- انقل الـ Errors دايماً بـ `completeError(error, stackTrace)`.
- اعمل `Completer` جديد لكل محاولة Retry.

## 19. أسئلة إنترفيو وإزاي ترد عليها (Interview Questions)

### س1: ليه `Completer` موجود أصلاً مادام عندنا `async`/`await`، وامتى استخدامه يبقى غلط؟
- **الرد الصح اللي تقوله:** "`async`/`await` بتخلص أوتوماتيك عند `return` أو `throw` جوه نفس الدالة. إنما `Completer` بيفصل مكان إنشاء الـ `Future` عن مكان إنهائه، فبنحتاجه لما نحول كود شغال بالـ Callbacks أو الـ Events أو الـ Isolate Handshake إلى `Future`. ولو الدالة أصلاً بترجع `Future`، استخدام `Completer` وقتها غلط (Anti-pattern) ومش محتاجينه."
- **غلط مشهور وليه غلط:** *"نستخدم `Completer` في كل دوال الـ API عشان نتحكم فيها."* ← غلط، ده تعقيد فاضي ومصدر لمشاكل كتير.

### س2: لو عملت `await completer.future.timeout(...)` وحصل `TimeoutException`، هل `isCompleted` بتبقى `true`؟ وهل العملية اللي ورا بتقف؟
- **الرد الصح اللي تقوله:** "لأ! `isCompleted` بتفضل `false`، والعملية الأصلية مش بتتلغي لوحدها؛ `.timeout()` بتقفل بس الـ `Future` المؤقت اللي راجع منها. وعشان كده لو هعمل Retry لازم أعمل `Completer` جديد وأحمي الرد المتأخر بـ `if (!completer.isCompleted)`."
- **غلط مشهور وليه غلط:** *"بعد الـ Timeout الـ `Completer` بيتقفل والعملية اللي في الخلفية بتقف لوحدها."* ← غلط، لا بيتقفل ولا بيتلغي تلقائياً.

## 20. تمرين تحله بإيدك + الحل لوحده (Practical Exercises & Solutions)
- **التمرين:** [`exercises/03_completer/callback_adapter_exercise.dart`](../../exercises/03_completer/callback_adapter_exercise.dart)
- **الحل:** [`solutions/03_completer/callback_adapter_solution.dart`](../../solutions/03_completer/callback_adapter_solution.dart)
- **الاختبارات:** [`test/module_03_completer_test.dart`](../../test/module_03_completer_test.dart)

## 21. الزتونة — الخلاصة في كلمتين (Key Takeaways)
- الـ `Future` للقراءة بس؛ الـ `Completer` هو الريموت اللي بيقفله من بره.
- الإغلاق مرتين يضرب `StateError` — دايماً شيك على `isCompleted`.
- `.timeout()` مش بيلغي العملية ولا بيقفل الـ `Completer` الأصلي.
- في كل Retry اعمل `Completer` جديد.

## 22. المصادر الرسمية (Official References)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)
