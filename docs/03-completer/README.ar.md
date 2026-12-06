**اللغة:** [English](README.md) | **المصرية (Egyptian Arabic)** | [← السابق: الوحدة 02](../02-async-await/README.ar.md) | [الصفحة الرئيسية](../../README.ar.md) | [التالي: الوحدة 04 ←](../04-isolates/README.ar.md)

# الوحدة 03 — أداة `Completer`

## 1. أهداف التعلم (Learning Objectives)
بعد ما تخلص الوحدة دي هتكون قادر على:
- تشرح ليه `Completer<T>` موجود جنب `Future<T>` (فصل القراءة عن التحكم في الإنهاء).
- تستخدم `Completer<T>` و `Completer<void>` و `future` و `complete()` و `completeError()` و `isCompleted`.
- تمنع الـ `StateError` اللي بيحصل لو ناديت الإنهاء مرتين (Double Completion).
- تحوّل أي API قديم شغال بالـ Callbacks أو الـ Events لدالة بترجع `Future`.
- تفهم ليه `completer.future.timeout(...)` **مش بيقفل** الـ `Completer` الأصلي ولا بيلغي العملية الأصلية، وإزاي تعمل Retry آمن بـ `Completer` جديد.

## 2. المتطلبات السابقة (Prerequisites)
- [الوحدة 01 — حلقة الأحداث (Event Loop)](../01-event-loop/README.ar.md)
- [الوحدة 02 — الـ Futures و `async` / `await`](../02-async-await/README.ar.md)

## 3. المصطلحات التقنية (Technical Terminology)
| المصطلح | الشرح البسيط |
| :--- | :--- |
| **`Completer<T>`** | أداة تحكم في `dart:async` بتصنع `Future<T>` وتسمحلك تقفله بإيدك لاحقاً من أي مكان. |
| **`completer.future`** | الـ `Future<T>` المقفول للقراءة بس اللي بتديه للناس يعملوا عليه `await` أو `.then()`. |
| **`complete([value])`** | زرار النجاح؛ بيقفل الـ `Future` ويرجع القيمة (أو من غير قيمة في `Completer<void>`). |
| **`completeError(error, [stackTrace])`** | زرار الفشل؛ بيقفل الـ `Future` بـ Error واختياري `StackTrace`. |
| **`isCompleted`** | قيمة `bool` بتتحول لـ `true` أول ما تنادي `complete()` أو `completeError()`. |
| **Double Completion** | محاولة تقفل نفس الـ `Completer` أكتر من مرة، وده بيرمي `StateError` فوراً. |
| **Callback-to-Future Adapter** | تغليف دالة قديمة شغالة بـ `onSuccess`/`onError` جوه `Completer` عشان ترجع `Future`. |

## 4. تشبيه من الحياة الواقعية (Real-Life Analogy)
تخيل **تذكرة استلام فاضية ومعاك ريموت كنترول**:
- في الدالة الـ `async` العادية، المطبخ بيطبخ ويطلع الأكل فوراً بالـ `return`.
- مع **`Completer`**, إنت بتدي العميل **تذكرة انتظار فاضية (`completer.future`)**، وتفضل إنت شايل **الريموت (`completer`)** في جيبك.
- أي حد معاه التذكرة يقدر **يستنى بس (`await`)**، ومستحيل يكتب نتيجة من عنده.
- وبعدين من أي مكان تاني (Callback أو Event)، تدوس على الريموت وتبعت النتيجة (`complete`) أو المشكلة (`completeError`) — **ومسموحلك تدوس مرة واحدة بس!**

## 5. الشرح للمبتدئين (Beginner Explanation)
ممكن تسأل: ليه الـ `Future<T>` نفسه مفيهوش دالة `future.complete(x)` وخلاص؟
عشان مبدأ مهم اسمه **فصل القراءة عن الكتابة (Encapsulation)**:
- **الطرف المستهلك (`Future<T>`):** للقراءة فقط (`await`, `.then`, `.catchError`). محدش واخد الـ `Future` يقدر يقفله أو يبوظ نتيجته من بره.
- **الطرف المنتِج (`Completer<T>`):** للتحكم والكتابة فقط، وبيفضل مستخبي جوه الكود المسؤول عن النتيجة.

امتى بقى بنحتاجه؟ لما نتعامل مع كود **مبيرجعش `Future` أصلاً** — زي SDK قديم بياخد `onSuccess` و `onError`، أو رسالة جاية من Event/Listener، أو Handshake مع Isolate. وقتها `Completer<T>` هو الكوبري اللي بيحول الكلام ده لـ `async`/`await`.

## 6. تتبع التنفيذ خطوة بخطوة (Step-by-Step Execution)
امشِ مع [`ex02_callback_to_future.dart`](../../examples/03_completer/ex02_callback_to_future.dart):
1. الـ `main` بتنادي `fetchAddressAsync()`.
2. الدالة بتعمل `final completer = Completer<String>();` (`isCompleted` ساعتها `false`).
3. بتنادي الدالة القديمة `legacyFetchAddress(...)` وتبعتلها `onSuccess` و `onError`.
4. `fetchAddressAsync()` بترجع `completer.future` فوراً وهو لسه Pending.
5. الـ `main` بتقف عند `await fetchAddressAsync()`.
6. بعد 15ms، الدالة القديمة بتنادي `onSuccess('Cairo, Egypt')`.
7. جوه `onSuccess` بنتأكد من `if (!completer.isCompleted)` وننادي `completer.complete('Cairo, Egypt')`، فتبقى `isCompleted == true` والـ `main` تكمل بالقيمة!

## 7. السلوك الداخلي في وقت التشغيل (Internal Technical Behavior)
- **ضمان اللغة والمكتبة القياسية:**
  - `Completer()` بيعمل كائن داخلي `_AsyncCompleter<T>` مربوط بـ `_Future<T>` لسه Pending.
  - لما تنادي `complete()` أو `completeError()`، الحالة بتتغير فوراً (`isCompleted` تبقى `true`)، وتنفيذ الـ listeners اللي مستنيين بيتجدول في الـ **Microtask Queue** عشان الكود الحالي يكمل من غير مفاجآت.
  - لو ناديت `complete()` أو `completeError()` و `isCompleted` أصلاً `true`، بيضرب `StateError('Future already completed')`.
- **ملحوظة على `Completer.sync()`:**
  - في `dart:async` فيه كمان `Completer.sync()` وده بينفذ الـ listeners فوراً في نفس اللحظة؛ التوثيق الرسمي بينصح بتجنبه إلا في حالات نادرة جداً في نهاية حدث غير متزامن عشان ميبوظش ترتيب تنفيذ الـ `Future`s.
- **سلوك الـ Timeout (`future.timeout(...)`):**
  - لما تكتب `completer.future.timeout(duration)`، ده بيعمل **نسخة `Future` تانية مغلفة** بتضرب `TimeoutException` لو الوقت خلص.
  - **معلومة مصيرية:** الـ `timeout` **مش بيقفل** الـ `Completer` الأصلي (`completer.isCompleted` بتفضل `false`!)، ومش بيلغي الـ `Timer` أو طلب الشبكة الأصلي أوتوماتيك!

## 8. الشرح المتوسط والمتقدم (Intermediate & Advanced Explanations)
### استخدام `Completer<void>`
لما تكون محتاج مجرد إشارة إن خطوة خلصت من غير ما ترجع قيمة (زي انتظار التهيئة)، استخدم `Completer<void>()` ونادي `completer.complete()` فاضية.

### إزاي تعمل Timeout و Retry من غير كوارث؟
لأن `.timeout()` بتسيب الـ `Completer` الأصلي Pending والعملية القديمة لسه شغالة في الخلفية:
1. **إوعى تعيد استخدام نفس الـ `Completer` في الـ Retry!** لو المحاولة الأولى ردت متأخر وإنت في المحاولة التانية، هتضرب `StateError` أو هتبوظ المحاولة التانية بنتيجة قديمة.
2. **اعمل `Completer` جديد تماماً** في كل محاولة Retry.
3. **احمي أي Callback متأخر بـ `if (!completer.isCompleted)`** عشان لما رد المحاولة القديمة ييجي متأخر يعدي بأمان من غير Error.
4. لو العملية نفسها فيها طريقة إلغاء (زي `timer.cancel()` أو `subscription.cancel()`), الغيها بإيدك جوه `onTimeout`.

## 9. الرسوم التوضيحية والخط الزمني (Mermaid Diagrams & Timelines)

```mermaid
stateDiagram-v2
    [*] --> Pending: "إنشاء Completer<T>() (isCompleted == false)"
    Pending --> CompletedValue: "complete(value)"
    Pending --> CompletedError: "completeError(error)"
    CompletedValue --> [*]: "isCompleted == true"
    CompletedError --> [*]: "isCompleted == true"
    Pending --> TimedOutDerivedFuture: "future.timeout() يرمي TimeoutException"
    TimedOutDerivedFuture --> Pending: "الـ Completer الأصلي لسه Pending!"
```

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant Attempt1 as Completer #1
    participant Timer1 as Callback #1
    participant Attempt2 as Completer #2

    Caller->>Attempt1: await attempt1.future.timeout(15ms)
    Note over Caller,Attempt1: عند 15ms: يرمي TimeoutException!
    Note over Attempt1: attempt1.isCompleted لسه false!
    Caller->>Attempt2: الـ Retry بيعمل Completer #2 جديد
    Timer1-->>Attempt1: الرد المتأخر وصل عند 40ms -> بيقفل #1 بأمان
    Attempt2-->>Caller: Completer #2 ينجح بالنتيجة الجديدة
```

## 10. أمثلة صغيرة قابلة للتشغيل (Small Runnable Examples)
- **المثال 01:** [`examples/03_completer/ex01_completer_basics.dart`](../../examples/03_completer/ex01_completer_basics.dart) — الأساسيات و `Completer<void>` و `completeError` و `StateError`.
- **المثال 02:** [`examples/03_completer/ex02_callback_to_future.dart`](../../examples/03_completer/ex02_callback_to_future.dart) — تحويل دوال الـ Callbacks إلى `Future`.
- **المثال 03:** [`examples/03_completer/ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart) — إثبات إن الـ Timeout مش بيلغي العملية ولا بيقفل الـ `Completer` الأصلي، وإزاي نعمل Retry بـ `Completer` جديد.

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

## 12. المخرجات المتوقعة (Expected Output)
عند تشغيل [`ex03_timeout_and_retry.dart`](../../examples/03_completer/ex03_timeout_and_retry.dart):

```text
Attempt 1 timed out!
Original completer.isCompleted right after timeout: false
Late observation: Underlying callback for Attempt-1 still ran!
Attempt 1 completer.isCompleted after late callback: true
Retry succeeded with fresh Completer -> Attempt-2
```

**ليه ده حصل؟**
- عند 15ms، `.timeout()` رمى `TimeoutException` بس `attempt1Completer.isCompleted` لسه `false`.
- عند 40ms، التايمر بتاع المحاولة الأولى اشتغل عادي — وده يثبت إن `.timeout()` ملغاش العملية الأصلية.
- المحاولة التانية نجحت على `Completer` جديد تماماً من غير أي تداخل.

## 13. استخدامات حقيقية في Flutter (Real-World Flutter Use Cases)
- **خريطة جوجل (`GoogleMap`):** انتظار `onMapCreated(GoogleMapController)` عن طريق `Completer<GoogleMapController>()` عشان أي زرار يحرك الكاميرا بعد ما الخريطة تجهز.
- **مكتبات Native أو Bluetooth:** تحويل الـ Listeners (`onConnected` / `onFailed`) إلى دوال بترجع `Future` جوه الـ Repository.
- **كتابة Unit Tests:** إرجاع `completer.future` من Mock Repository عشان توقف الزمن وتختبر حالة الـ `LoadingState` قبل ما تنادي `completer.complete(data)`.

## 14. متى تستخدمه ومتى لا تستخدمه (When to Use & When Not to Use)
- **استخدم `Completer`:** لما تحوّل Callback أو Event أو Isolate Handshake إلى `Future`، أو في الـ Unit Testing للتحكم في توقيت الاستجابة.
- **ممنوع تستخدم `Completer`:** لو الحاجة أصلاً بترجع `Future`! لفّ الـ `Future` جوه `Completer` غلط مشهور (Anti-pattern) بيزود كود وممكن ينسيك نقل الأخطاء.

## 15. أخطاء ومفاهيم شائعة (Common Mistakes & Misconceptions)
1. **نداء `complete()` مرتين من غير `isCompleted`:** بيضرب `StateError`.
2. **نسيان `completeError()` عند الفشل:** بيخلي الـ `await` معلق للأبد.
3. **إعادة استخدام نفس الـ `Completer` في الـ Retry:** الردود المتأخرة بتضرب المحاولة الجديدة.
4. **افتراض إن `.timeout()` بيلغي الطلب الأصلي:** لأ، هو بيفصل الانتظار بس؛ لو عايز تلغي لازم تلغي العملية بإيدك لو متاح.

## 16. اعتبارات الأداء (Performance Considerations)
- تكلفة `Completer` بسيطة جداً مقارنة بتكلفة الـ Callbacks والـ SDKs.
- متسيبش `Completer` متخزن في الذاكرة للأبد من غير ما يتقفل لو مربوط بـ listeners كبيرة.

## 17. القيود الخاصة بالمنصات (Platform-Specific Limitations)
- `Completer<T>` جزء أساسي من `dart:async` وشغال بنفس السلوك بالظبط على كل المنصات (Android و iOS و Desktop و Web).

## 18. أفضل الممارسات (Best Practices)
- خبّي الـ `Completer` كمتغير `private` وطلّع `completer.future` بس.
- دايماً احمي الـ callbacks بـ `if (!completer.isCompleted)`.
- انقل الأخطاء دايماً بـ `completeError(error, stackTrace)`.
- اعمل `Completer` جديد لكل محاولة Retry.

## 19. أسئلة إنترفيو بالإجابات النموذجية (Interview Questions)

### س1: ليه بنحتاج `Completer` مع إن عندنا `async`/`await`، وامتى استخدامه يبقى غلط؟
- **الإجابة النموذجية:** الـ `async`/`await` بتخلص أوتوماتيك عند `return` أو `throw` جوه نفس الدالة. الـ `Completer` بيفصل مكان إنشاء الـ `Future` عن مكان إنهائه، فبنحتاجه لتحويل الـ Callbacks أو الـ Events أو Isolate Handshake لـ `Future`. واستخدامه غلط (Anti-pattern) لما الدالة أصلاً بترجع `Future` جاهز.
- **إجابة غلط شائعة وليه غلط:** *"نستخدم `Completer` جوه كل دالة في الـ Repository."* ← غلط؛ ده تكرار فاضي ومصدر لضياع الـ errors.

### س2: لو عملت `await completer.future.timeout(...)` وحصل `TimeoutException`، هل `isCompleted` بتبقى `true`؟ وهل العملية الأصلية بتقف؟
- **الإجابة النموذجية:** لأ! `isCompleted` بتفضل `false`، والعملية الأصلية مش بتتلغي لوحدها؛ `.timeout()` بيقفل بس الـ `Future` المؤقت اللي راجع منه. عشان كده لازم نعمل `Completer` جديد في كل Retry ونحمي الرد المتأخر بـ `if (!completer.isCompleted)`.
- **إجابة غلط شائعة وليه غلط:** *"بعد الـ Timeout الـ `Completer` بيموت والعملية اللي في الخلفية بتتقفل."* ← غلط؛ لا `isCompleted` بيتغير ولا الـ Producer بيتلغي تلقائياً.

## 20. تمارين عملية وحلول منفصلة (Practical Exercises & Solutions)
- **التمرين:** [`exercises/03_completer/callback_adapter_exercise.dart`](../../exercises/03_completer/callback_adapter_exercise.dart)
- **الحل:** [`solutions/03_completer/callback_adapter_solution.dart`](../../solutions/03_completer/callback_adapter_solution.dart)
- **الاختبارات الآلية:** [`test/module_03_completer_test.dart`](../../test/module_03_completer_test.dart)

## 21. أهم النقاط المستخلصة (Key Takeaways)
- الـ `Future` للقراءة بس، والـ `Completer` هو الريموت للإنهاء من بره.
- الإغلاق مرتين يضرب `StateError` — دايماً شيك على `isCompleted`.
- `.timeout()` مش بيلغي العملية ولا بيقفل الـ `Completer` الأصلي.
- في كل Retry اعمل `Completer` جديد.

## 22. المراجع الرسمية (Official References)
- [`Completer` API Reference](https://api.dart.dev/dart-async/Completer-class.html)
- [Dart Concurrency](https://dart.dev/language/concurrency)
- [Testing Dart Code](https://dart.dev/tools/testing)

