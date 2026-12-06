# دليل التعلم بالعامية المصرية — Dart Async & Concurrency (Phase 1)

الدليل ده بيشرح كل المفاهيم اللي في الريبو بطريقة بسيطة وبالعامية المصرية، مع الحفاظ على المصطلحات الإنجليزية الصح عشان تكون جاهز للـ Interviews والشغل الحقيقي.

---

## Module 01 — Event Loop

### الفكرة ببساطة
لغة Dart في العادي بتشغّل كودك على Thread واحد جوه الـ **Main Isolate**. عشان تنظم إيه يشتغل الأول، عندها طابورين مهمين:
1. **Microtask Queue**: طابور الأولوية العالية (مهام صغيرة سريعة زي `scheduleMicrotask` أو تكملة `.then()`).
2. **Event Queue**: طابور الأحداث العادية (زي `Future(...)`، الـ `Timer`، الـ I/O، وضغطات المستخدم في Flutter).

### القاعدة الذهبية لترتيب التنفيذ
1. أي كود **Synchronous** بيخلص الأول بالكامل.
2. بعد ما الـ Synchronous يخلص، الـ Event Loop يفضّي الـ **Microtask Queue** كله لحد ما يبقى فاضي.
3. بعدين ياخد **Event واحد بس** من الـ **Event Queue** وينفذه.
4. أول ما الـ Event ده يخلص، يرجع يبص على الـ **Microtask Queue** تاني ويفضّيه قبل ما يروح للـ Event اللي بعده!

### غلطة شائعة
إنك تحط شغل تقيل جوه `scheduleMicrotask` أو تعمل loop من microtasks — ده بيعمل starvation ومش هيخلي الـ Event Queue (ولا رسم شاشة Flutter) يلحق يشتغل.

---

## Module 02 — Future and Async/Await

### الـ Future Lifecycle
أي `Future<T>` بيكون في واحدة من 3 حالات:
- **Uncompleted (Pending)**: لسه شغال ومستني النتيجة.
- **Completed with value**: خلص ورجع قيمة من نوع `T`.
- **Completed with error**: خلص ورمى Error.

### سر مهم في `async`
أول ما تنادي دالة `async`، الكود اللي قبل أول `await` **بيشتغل فوراً بشكل Synchronous**! الدالة مش بتستنى ولا بتروح Thread تاني. أول ما توصل لأول `await`، الدالة بتقف مؤقتاً (**suspend**) وترجع `Future` للـ caller وتسيب الـ Event Loop يكمل باقي الشغل لحد ما النتيجة ترجع.

### Sequential vs. Concurrent (`Future.wait`)
- لو عندك حاجتين ملهمش علاقة ببعض (مثلاً `fetchProfile()` و `fetchNotifications()`):
  - `await a(); await b();` -> هيشتغلوا **ورا بعض** (Sequential) وياخدوا مجموع الوقتين.
  - `await Future.wait([a(), b()])` -> هيبدأوا مع بعض (**Concurrent**) وياخدوا وقت أبطأ واحدة بس.

### Blocking vs. Non-Blocking
- `await Future.delayed(...)` أو انتظار API ده **Non-Blocking**: بيسيب الـ Event Loop يرسم الفريمات عادي.
- إنما `while` loop تقيلة أو حسابات ضخمة حتى لو جوه دالة `async` دي **Blocking**: بتحبس الـ Main Isolate وتوقف الشاشة.

---

## Module 03 — Isolate Fundamentals

### ليه `async/await` مش بيعمل Parallel Execution؟
لأن `async/await` مجرد تنظيم للشغل على **نفس الـ Main Isolate** (ممتاز للـ I/O-bound زي الشبكة والملفات). إنما لو عندك شغل **CPU-bound** (زي فك ضغط، تشفير، JSON ضخم جداً، حسابات كتير)، لازم تنقله لـ **Isolate** تاني عشان يشتغل **Parallel** على Core تاني من البروسيسور.

### يعني إيه Isolated Memory؟
كل Isolate ليه الـ **Memory Heap** الخاص بيه لوحده. مفيش متغيرات Shared بتتعدل من اتنين isolates في نفس الوقت (وده بيحمينا من مشاكل الـ Race Conditions والـ Locks). لو بعتّ `List` جوه `Isolate.run` وعدّلتها هناك، النسخة الأصلية في الـ Main Isolate مش هتتغير.

### `Isolate.run` والـ Frame Budgets في Flutter
عشان UI بتاع Flutter يبان ناعم ومفيش تقطيع (**Jank**)، لازم الفريم يترسم جوه ميزانية الوقت:
- **60 Hz** -> حوالي **16.67 ms** لكل فريم
- **90 Hz** -> حوالي **11.11 ms** لكل فريم
- **120 Hz** -> حوالي **8.33 ms** لكل فريم

أي شغل CPU بياخد 30ms على الـ Main Isolate هيضيّع فريمات كتير على شاشة 120 Hz! الحل السريع لمهمة واحدة تقيلة هو `Isolate.run(() => heavyWork())`.

---

## Module 04 — Isolate Communication

لما نحتاج نتحكم في Isolate بنفسنا أو نخليه مفتوح يتواصل معانا، بنستخدم:
- **`Isolate.spawn`**: بتفتح Isolate جديد وتبعتله دالة top-level أو static.
- **`ReceivePort`**: صندوق بريد بيستقبل الرسائل على هيئة `Stream`. **مهم جداً:** لازم تقفله بـ `.close()` لما تخلص وإلا البرنامج هيفضل متعلق ومش هيقفل!
- **`SendPort`**: العنوان اللي بنبعت عليه رسائل للـ `ReceivePort` المقابل ليه.

### الـ Handshake
في التواصل الثنائي (Two-Way):
1. الـ Main يعمل `ReceivePort` ويبعت الـ `sendPort` بتاعه للـ Worker وقت الـ `spawn`.
2. الـ Worker يجهّز نفسه ويعمل `ReceivePort` خاص بيه، وبعدين يبعت الـ `sendPort` بتاعه للـ Main.
3. كده الطرفين معاهم عناوين بعض ويقدروا يتبادلوا رسائل رايح جاي.

---

## Module 05 — Completer

الـ `Completer<T>` هو أداة بتخليك تصنع `Future<T>` وتتحكم بنفسك امتى يخلص بنجاح أو بفشل.

- `completer.future`: الـ Future اللي الناس بتعمله `await`.
- `completer.complete(value)`: بتقفل الـ Future بقيمة نجاح.
- `completer.completeError(err)`: بتقفل الـ Future بـ Error.
- `completer.isCompleted`: بتقولك هل اتقفل قبل كده ولا لسه Pending.
- **Double Completion Error**: لو ناديت `complete()` أو `completeError()` مرتين على نفس الـ `Completer` هيرمي `StateError` فوراً!

### استخداماته الأساسية
1. تحويل API قديم شغال بـ **Callbacks** (زي SDK أو Bluetooth listener) لـ `Future` نضيف.
2. `Completer<void>`: لما تكون عايز إشارة إن حاجة خلصت من غير قيمة راجعة.

### غلطة الـ Timeout والـ Retry (مهمة جداً في الـ Interviews!)
لما تعمل `completer.future.timeout(Duration(seconds: 2))` والوقت يخلص:
- الـ `timeout` بيرمي `TimeoutException` على الـ Future اللي راجع من `.timeout()` بس.
- **الـ `Completer` الأصلي نفسه بيفضل Pending (`isCompleted == false`)!**
- عشان كده لو هتعمل **Retry**، لازم دايماً تعمل **`Completer` جديد** للمحاولة الجديدة، وتتحقق من `if (!completer.isCompleted)` قبل ما تندّه `complete()` لما الرد المتأخر يوصل.

---

## Module 06 — Persistent Worker Isolate

لو بتبعت مهام متكررة (زي تشفير أو بحث محلي أو معالجة صور صغيرة كل شوية)، إنك تفتح وتقفل Isolate كل مرة بـ `Isolate.run` بيزود تكلفة الـ spawn.

الحل إننا نعمل **Persistent Worker**:
1. نعمل `spawn` للـ Worker **مرة واحدة بس**.
2. نستنى الـ `SendPort` بتاعه بالـ `Handshake` باستخدام `Completer<SendPort>`.
3. نبعت كذا مهمة ورا بعض أو مع بعض على نفس الـ Isolate، وكل مهمة ليها `id` و`Completer` خاص بيها.
4. نحط **Bounded Wait** (`timeout`) عشان لو مهمة اتأخرت متفضلش مستنية للأبد.
5. لما نخلص (مثلاً في `dispose` في Flutter)، نبعت إشارة **Shutdown** للـ Worker عشان يقفل الـ `ReceivePort` بتاعه، ونقفل الـ `ReceivePort` اللي في الـ Main عشان مفيش Memory أو Isolate Leak.

> **ملحوظة مهمة:** النسخة اللي في المشروع تعليمية عشان تشرح الفكرة بوضوح. في الـ Production بنزود حاجات زي مراقبة موت الـ Isolate وإعادة تشغيله (`addOnExitListener`)، حدود لطابور المهام (Backpressure)، وإلغاء المهام (Cancellation).

