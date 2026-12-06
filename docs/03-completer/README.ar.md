**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← اللي قبله: الدرس 02](../02-async-await/README.ar.md) | [الرئيسية](../../README.ar.md) | [اللي بعده: الدرس 04 ←](../04-isolates/README.ar.md)

# الدرس 03 — الـ `Completer` والتحكم اليدوي في الـ `Future`

## 1. هتتعلم إيه هنا؟ (Learning Objectives)
بعد ما تخلص الدرس ده هتفهم:
- ليه أصلاً عملوا `Completer<T>` وإيه الفرق بينه وبين الـ `Future<T>`.
- إزاي تستخدم `Completer<T>` و `Completer<void>` و `future` و `complete()` و `completeError()` و `isCompleted`.
- ليه لو دوست `complete()` مرتين الكود بيضرب `StateError`، وإزاي تمنع ده.
- إزاي تحوّل أي دالة قديمة شغالة بالـ Callbacks لدالة نضيفة بترجع `Future` تعرف تعمله `await`.
- ليه `completer.future.timeout(...)` **مش بتقفل** الـ `Completer` الأصلي ولا بتوقف العملية اللي شغالة ورا، وإزاي تعمل Retry آمن بـ `Completer` جديد.

## 2. محتاج تبقى عارف إيه الأول؟ (Prerequisites)
- [الدرس 01 — الـ Event Loop وإزاي Dart بترتّب الكود](../01-event-loop/README.ar.md)
- [الدرس 02 — الـ Futures و `async` / `await` وليه الشاشة بتقطّع](../02-async-await/README.ar.md)

## 3. المصطلحات المهمة (Technical Terminology)
| المصطلح | معناه بالبلدي |
| :--- | :--- |
| **`Completer<T>`** | أداة في `dart:async` بتصنع `Future<T>` وتخليك إنت اللي تقفله بإيدك من أي مكان تاني بعدين. |
| **`completer.future`** | الوصل الفاضي اللي بتديه لغيرك يستنى عليه (`await` أو `.then()`)، وميقدرش يلعب فيه أو يقفله. |
| **`complete([value])`** | زرار النجاح؛ بتدوسه أول ما النتيجة توصل عشان تفك الانتظار (أو فاضي في `Completer<void>`). |
| **`completeError(error, [stackTrace])`** | زرار الطوارئ؛ بتدوسه لو حصلت مشكلة عشان اللي مستني يمسكها في `try/catch`. |
| **`isCompleted`** | قيمة `bool` بتقولك `true` أو `false` — هل الـ `Completer` ده اتقفل ولا لسه مستني؟ |
| **Double Completion** | إنك تنادي القفل مرتين على نفس الـ `Completer`، وساعتها يضرب `StateError`. |
| **Callback-to-Future Adapter** | تغليف دالة قديمة شغالة بـ `onSuccess`/`onError` جوه `Completer` عشان تشتغل بـ `await`. |

## 4. تشبيه بسيط يقرب الفكرة (Real-Life Analogy)
تخيل معاك **وصل استلام فاضي وريموت في جيبك**:
- في الدالة الـ `async` العادية، المطبخ بيطبخ الأكل ويطلعه فوراً بكلمة `return`.
- في **`Completer`** بقى، إنت بتدي الشخص اللي بيناديك **وصل استلام فاضي (`completer.future`)** وتخلي **الريموت (`completer`)** في جيبك إنت.
- أي حد معاه الوصل يقدر **يستنى بس (`await`)** — عمره ما يعرف يكتب نتيجة من دماغه أو يقفل الوصل.
- وبعدها، من مكان تاني خالص (زي Callback أو Listener أو Event)، تدوس إنت على زرار النجاح (`complete`) أو الفشل (`completeError`) — ومسموحلك تدوس مرة واحدة بس.

**توقّع قبل ما تكمّل.** مستني callback بعد 40 مللي ثانية، وحددت 15 مللي ثانية لـ`completer.future.timeout(...)`. بعد ما المهلة تخلص، الـcallback يقدر يرجّع نتيجة للـFuture الأصلي؟

<details>
<summary>شوف الإجابة</summary>

أيوه. الـFuture اللي رجع من `timeout()` خلص بخطأ. الـcallback لسه يقدر يكمّل الـFuture الأصلي لما ييجي دوره.

</details>

## 5. الفكرة من الصفر (Beginner Explanation)
ممكن تسأل: *"طب ما كانوا يخلوا الـ `Future<T>` نفسه فيه `future.complete(x)` وخلاص؟"*
الفكرة كلها في الأمان (**Encapsulation**):
- **الطرف اللي مستني النتيجة (`Future<T>`):** للقراءة والاستماع بس؛ ياخد القيمة أو الـ Error، ومينفعش يقفل الوعد من بره.
- **الطرف اللي بيعمل الشغل (`Completer<T>`):** ده صاحب التحكم، ويفضل مستخبي جوه الكلاس اللي بيعمل الشغل.

امتى بقى بنحتاجه؟ لما تقابل حاجة **مبترجعش `Future` أصلاً** — زي مكتبة قديمة بتاخد `onSuccess` و `onError`، أو حدث جاي من Stream، أو Handshake مع Isolate. ساعتها `Completer` هو الكوبري اللي بيحولهالك لـ `async` و `await`.

## 6. الكود شغال إزاي خطوة بخطوة (Step-by-Step Execution)
افتح [`ex02_callback_to_future.dart`](../../examples/03_completer/ex02_callback_to_future.dart) وامشِ وراه:
1. `main()` بتنادي `fetchAddressAsync()`.
2. الدالة بتعمل `final completer = Completer<String>();` (`isCompleted` لسه `false`).
3. بتنادي الدالة القديمة `legacyFetchAddress(...)` وتبعتلها `onSuccess` و `onError`.
4. `fetchAddressAsync()` بترجع `completer.future` فوراً وهو لسه فاضي (Pending).
5. `main()` بتقف عند `await fetchAddressAsync()` مستنية.
6. بعد 15ms، الدالة القديمة تخلص وتنادي `onSuccess('Cairo, Egypt')`.
7. جوه `onSuccess`، بنبص الأول `if (!completer.isCompleted)` وبعدين ننادي `completer.complete('Cairo, Egypt')` — ساعتها `isCompleted` تقلب `true` والـ `main()` تفك وتاخد `'Cairo, Egypt'`.

## 7. إيه اللي بيحصل جوه Dart؟ (Internal Technical Behavior)
- **الحاجات اللي مضمونة في Dart:**
  - أول ما تعمل `Completer<T>()`، تقدر تدي `completer.future` للي مستني النتيجة، وتحتفظ بالـ`Completer` مع الكود اللي هيوصّلها.
  - مع `Completer()` العادي، أول ما تنادي `complete(value)`، `isCompleted` بتبقى `true`. لو فيه دالة مستنية القيمة بـ`await`، الكود اللي بعد `await` بيكمّل بعدين.
  - أي محاولة تانية إنك تنادي `complete()` أو `completeError()` على نفس الـ`Completer` بترمي `StateError`.
- **معلومة عن `Completer.sync()`:**
  - في `dart:async` فيه `Completer.sync()` وده بيشغّل المستمعين **فوراً في نفس اللحظة** ساعة ما تنادي `complete()`. التوثيق الرسمي بينصح تبعد عنه إلا لو فاهم كويس إنه في آخر سطر في الـ callback، عشان ميبوظش ترتيب التنفيذ.
- **سلوك الـ Timeout (`future.timeout(...)`):**
  - لما تكتب `completer.future.timeout(duration)`، إنت كده عملت **`Future` جديد مؤقت** هيضرب `TimeoutException` لو الوقت خلص.
  - **المهم هنا:** الـ `timeout` **مش بيقفل الـ `Completer` الأصلي** (`completer.isCompleted` بتفضل `false` زي ما هي)، ومش بيلغي التايمر أو طلب الشبكة اللي شغال ورا.

## 8. تفاصيل أعمق شوية (Intermediate & Advanced)
### يعني إيه `Completer<void>`؟
لما تكون مش مستني قيمة ترجع، كل اللي عايزه **"إشارة إن الخطوة دي خلصت"** (زي إن السيرفر أو الداتا بيز فتحت وجاهزة)، بتعمل `Completer<void>()` وتنادي `completer.complete()` فاضية.

### إزاي تعمل Timeout و Retry صح؟
عشان `.timeout()` بتسيب الـ `Completer` الأصلي مفتوح والـ callback القديم لسه شغال:
1. **ممنوع تستخدم نفس الـ `Completer` تاني في المحاولة التانية:** لو الرد المتأخر بتاع المرة الأولى جه وإنت في المرة التانية، هيضرب `StateError` أو هيديك داتا قديمة.
2. **في كل Retry اعمل `Completer` جديد تماماً.**
3. **احمي أي Callback متأخر بـ `if (!completer.isCompleted)`** عشان لما الرد القديم يوصل متأخر يعدي بهدوء.
4. لو العملية نفسها بتتلغي (زي `timer.cancel()` أو `subscription.cancel()`), الغيها بإيدك وقت الـ Timeout.

## 9. رسومات توضيحية (Mermaid Diagrams & Timelines)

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
    Caller->>Attempt2: الـ Retry عمل Completer #2 جديد
    Timer1-->>Attempt1: الرد المتأخر وصل عند 40ms -> بيقفل #1 بأمان
    Attempt2-->>Caller: Completer #2 يرجّع النتيجة الجديدة بنجاح
```

## 10. أمثلة صغيرة تقدر تشغلها (Small Runnable Examples)
- **المثال 01:** [`examples/03_completer/ex01_completer_basics.dart`](../../examples/03_completer/ex01_completer_basics.dart) — الأساسيات و `Completer<void>` و `completeError` وضرب `StateError`.
- **المثال 02:** [`examples/03_completer/ex02_callback_to_future.dart`](../../examples/03_completer/ex02_callback_to_future.dart) — تحويل دالة Callbacks إلى `Future`.
- **المثال 03:** [`examples/03_completer/ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart) — إثبات إن الـ Timeout لا بيلغي العملية ولا بيقفل الـ `Completer` الأصلي، وإزاي نعمل Retry آمن.

## 11. مثال عملي كامل (Complete Practical Example)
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

## 12. المخرجات المتوقعة وسببها (Expected Output)
لما تشغل [`ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart):

```text
Attempt 1 timed out!
Original completer.isCompleted right after timeout: false
Late observation: Underlying callback for Attempt-1 still ran!
Attempt 1 completer.isCompleted after late callback: true
Retry succeeded with fresh Completer -> Attempt-2
```

**ليه طلع كده؟**
- عند 15ms، `.timeout()` رمى `TimeoutException`، بس `attempt1Completer.isCompleted` فضلت `false`.
- عند 40ms، التايمر بتاع المرة الأولى اشتغل عادي — وده يثبت إن `.timeout()` ملغاش الشغل اللي في الخلفية.
- المحاولة التانية اشتغلت على `Completer` جديد تماماً ورجعت النتيجة من غير لخبطة.

## 13. بنشوف ده فين في مشاريع Flutter؟ (Real-World Flutter Use Cases)
- **خريطة جوجل (`GoogleMap`):** الخريطة بتديك `GoogleMapController` جوه `onMapCreated`. بتعمل `Completer<GoogleMapController>()` عشان أي زرار عايز يحرك الكاميرا يعمل `await _controller.future`.
- **مكتبات قديمة أو Bluetooth / SDKs:** تغليف `onConnected` و `onFailed` جوه `Future` نضيف في الـ Repository.
- **في الـ Unit Tests:** ترجع `completer.future` من Mock Repository عشان توقف الزمن وتتأكد إن الشاشة طلعت `LoadingState` قبل ما إنت تقفل الـ `Completer` بإيدك.

## 14. امتى تستخدمه وامتى لأ؟ (When to Use & When Not to Use)
- **استخدم `Completer`:** لما تحول Callback أو Event أو Isolate Handshake إلى `Future`، أو في الـ Tests للتحكم في ميعاد الرد.
- **بلاش تستخدمه:** لو الدالة اللي بتكلمها أصلاً بترجع `Future`؛ لفّ الـ `Future` جوه `Completer` غلطة مشهورة بتكتر الكود على الفاضي وساعات بتضيع الـ Error.

## 15. أشهر الغلطات (Common Mistakes & Misconceptions)
1. **تدوس `complete()` مرتين من غير ما تشيك `!completer.isCompleted`:** هيضرب `StateError`.
2. **تنسى تدوس `completeError()` لما تحصل غلطة:** اللي عامل `await` هيفضل مستني للأبد.
3. **ترجع تستخدم نفس الـ `Completer` في الـ Retry بعد الـ Timeout:** المرة الأولى هتخبط في التانية.
4. **تفتكر إن `.timeout()` بيلغي التايمر أو الطلب الأصلي:** لأ، ده بس بيفك انتظارك إنت.

## 16. الأداء والسرعة (Performance Considerations)
- تكلفة `Completer` صغيرة جداً ومش بتأثر على السرعة.
- بس لو عملت `Completer` وربطت عليه حاجات تقيلة ونسيت تقفله خالص، هيفضل شايلهم في الذاكرة لحد ما يتمسح.

## 17. الفرق بين الموبايل والويب (Platform-Specific Limitations)
- `Completer<T>` جوه `dart:async` الأساسية وشغال بنفس الطريقة بالظبط على الأندرويد والآيفون والديسكتوب والويب من غير أي فرق.

## 18. نصايح لشغل نضيف (Best Practices)
- خبّي الـ `Completer` جوه الكلاس (`private`) وطلّع بس `completer.future`.
- دايماً حط `if (!completer.isCompleted)` جوه أي callback قبل ما تقفله.
- انقل الأخطاء دايماً بـ `completeError(error, stackTrace)`.
- اعمل `Completer` جديد لكل محاولة Retry.

## 19. أسئلة إنترفيو وإجاباتها (Interview Questions)

### س1: ليه `Completer` موجود أصلاً مادام عندنا `async`/`await`، وامتى استخدامه يبقى غلط؟
- **الإجابة الصح:** "`async`/`await` بتخلص لوحدها عند `return` أو `throw` جوه نفس الدالة. إنما `Completer` بيفصل مكان إنشاء الـ `Future` عن مكان إنهائه، فبنحتاجه لما نحول Callbacks أو Events أو Isolate Handshake لـ `Future`. ولو الحاجة أصلاً بترجع `Future`، استخدام `Completer` وقتها غلطة (Anti-pattern) وتكرار على الفاضي."
- **غلط مشهور وليه غلط:** *"نستخدم `Completer` في كل دوال الـ API عشان نتحكم فيها."* ← غلط، ده تعقيد فاضي ومصدر لمشاكل.

### س2: لو عملت `await completer.future.timeout(...)` وحصل `TimeoutException`، هل `isCompleted` بتبقى `true`؟ وهل العملية الأصلية بتقف؟
- **الإجابة الصح:** "لأ! `isCompleted` بتفضل `false`، والعملية الأصلية مش بتتلغي لوحدها؛ `.timeout()` بتقفل بس الـ `Future` المؤقت اللي راجع منها. وعشان كده في أي Retry لازم أعمل `Completer` جديد وأحمي الرد المتأخر بـ `if (!completer.isCompleted)`."
- **غلط مشهور وليه غلط:** *"بعد الـ Timeout الـ `Completer` بيموت والعملية اللي ورا بتقف لوحدها."* ← غلط، لا بيتقفل ولا بيتلغي تلقائياً.

## 20. تمرين تحله بإيدك (والحل منفصل) (Practical Exercises & Solutions)
- **التمرين:** [`exercises/03_completer/callback_adapter_exercise.dart`](../../exercises/03_completer/callback_adapter_exercise.dart)
- **الحل:** [`solutions/03_completer/callback_adapter_solution.dart`](../../solutions/03_completer/callback_adapter_solution.dart)
- **الاختبارات:** [`test/module_03_completer_test.dart`](../../test/module_03_completer_test.dart)

## 21. الخلاصة السريعة (Key Takeaways)
- الـ `Future` للقراءة بس؛ الـ `Completer` هو اللي بيقفله من بره.
- الإغلاق مرتين يضرب `StateError` — دايماً شيك على `isCompleted`.
- `.timeout()` لا بيلغي العملية ولا بيقفل الـ `Completer` الأصلي.
- في كل Retry اعمل `Completer` جديد.

## 22. المصادر الرسمية (Official References)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)
