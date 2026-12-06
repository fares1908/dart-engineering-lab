# Mid-Level Flutter & Dart Interview Questions (Phase 1: Async & Concurrency)

Practical interview questions covering Event Loop, `Future`/`async`/`await`, `Isolate` fundamentals & communication, `Completer`, and persistent background workers.

---

## 1. What is the difference between the Microtask Queue and the Event Queue in Dart?

### Simple Egyptian Arabic Explanation
الـ Event Loop في Dart بيفضّي كل الـ **Microtask Queue** الأول بعد ما الكود الـ synchronous يخلص، وبعدين ياخد **Event واحد بس** من الـ **Event Queue**، وأول ما يخلصه يرجع يفضّي الـ Microtask Queue تاني قبل ما ياخد Event جديد. عشان كده الـ Microtasks ليها أولوية أعلى، ولو كترت زيادة ممكن تأخر رسم الفريمات في Flutter.

### Professional English Answer
In Dart's single-threaded Event Loop, synchronous code executes to completion first. Next, the Event Loop drains the entire **Microtask Queue** (populated by `scheduleMicrotask`, `Future.microtask`, and completed `Future` continuations) before pulling a single item from the **Event Queue** (populated by `Future(...)`, `Timer`, I/O events, and UI gestures/frames). After each Event Queue callback finishes, the Event Loop drains any newly queued microtasks again before processing the next event.

### Code Example
```dart
void main() {
  print('1. sync');
  Future(() => print('3. event'));
  scheduleMicrotask(() => print('2. microtask'));
}
// Output: 1. sync -> 2. microtask -> 3. event
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Microtasks run on a separate background thread before events."*
- **Why incorrect:** Both queues run sequentially on the **same** isolate thread. Microtasks simply have scheduling priority within that isolate's Event Loop.

---

## 2. When does an `async` function actually pause, and what happens before the first `await`?

### Simple Egyptian Arabic Explanation
أول ما تنادي دالة `async`، الجزء اللي قبل أول `await` بيشتغل **فوراً وبشكل synchronous**! أول ما توصل لأول `await`، الدالة بتقف مؤقتاً (suspend) وترجع `Future` لسه مش خلصان للـ caller عشان الـ Event Loop يكمل شغله.

### Professional English Answer
Calling an `async` function executes its body **synchronously** up to the first `await` expression. At that `await`, execution suspends if the awaited `Future` is not yet completed, and the `async` function immediately returns an uncompleted `Future` to its caller. Once the awaited `Future` resolves, the remainder of the function is scheduled to resume asynchronously.

### Code Example
```dart
Future<void> load() async {
  print('A: runs synchronously');
  await Future<void>.delayed(Duration.zero);
  print('C: runs after suspension');
}

void main() {
  load();
  print('B: runs right after A');
}
// Output: A -> B -> C
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Marking a function `async` defers the entire function body to the Event Queue."*
- **Why incorrect:** Only code *after* the first `await` is deferred; any setup (or even a blocking loop) before the first `await` blocks the caller immediately.

---

## 3. Why does `async/await` NOT prevent UI jank for heavy JSON parsing or image processing in Flutter?

### Simple Egyptian Arabic Explanation
لأن `async/await` مش بيعمل Thread جديد! هو بينظم الانتظار للـ **I/O-bound** (زي الشبكة) على نفس الـ Main Isolate. لو حطيت شغل **CPU-bound** تقيل (زي `jsonDecode` لملف ضخم) جوه دالة `async`، الـ Main Isolate هيتحبس ومش هيعرف يرسم الفريمات في وقتها (16.67 ms على 60 Hz أو 8.33 ms على 120 Hz)، وده يعمل Jank.

### Professional English Answer
`async/await` provides cooperative concurrency on a **single** isolate (the Main/UI Isolate in Flutter). It excels at **I/O-bound** work because the isolate yields while the OS handles network/disk I/O. However, **CPU-bound** work (large JSON decoding, encryption, image filtering) occupies the isolate's CPU continuously without yielding, starving frame rendering and missing frame budgets (`16.67 ms` at 60 Hz, `11.11 ms` at 90 Hz, `8.33 ms` at 120 Hz). CPU-bound work must be offloaded to another `Isolate`.

### Code Example
```dart
// Offloads CPU-bound parsing to a background isolate:
final parsed = await Isolate.run(() => expensiveDecode(rawJson));
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Just wrap heavy computation in `Future(() => heavyWork())` or mark it `async` to run it in the background."*
- **Why incorrect:** `Future(...)` merely schedules `heavyWork()` on the *same* Main Isolate's Event Queue; once it starts, it still freezes the UI for its entire duration.

---

## 4. When should you use `Future.wait` instead of sequential `await` statements?

### Simple Egyptian Arabic Explanation
لما يكون عندك أكتر من عملية مستقلة عن بعضها (مثلاً تحميل البروفايل والإشعارات في نفس الوقت). لو عملت `await` ورا بعض هتاخد مجموع الوقتين، إنما `Future.wait` بتبدأهم سوا وتستناهم يخلصوا في وقت أبطأ واحدة بس.

### Professional English Answer
Use `Future.wait` when multiple asynchronous operations are **independent** and can execute concurrently (e.g., fetching profile, settings, and feed from separate endpoints). Sequential `await` forces the second call to wait until the first completes, summing their latencies. `Future.wait` starts them together and returns a `List` of results in input order once all finish (or fails early if `eagerError: true`, which is the default).

### Code Example
```dart
final results = await Future.wait([
  api.fetchProfile(),
  api.fetchNotifications(),
]);
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Always use `Future.wait` for every list of async calls, even if step 2 needs step 1's output, or for huge lists of 10,000 requests."*
- **Why incorrect:** Dependent calls must be sequential, and firing thousands of unbounded concurrent requests can exhaust sockets or hit server rate limits (use batching/pooling instead).

---

## 5. How do Dart Isolates share data, and what happens if you mutate a captured `List` inside `Isolate.run`?

### Simple Egyptian Arabic Explanation
الـ Isolates مش بتشارك الذاكرة (Isolated Memory). كل Isolate ليه Heap خاص بيه. لو عدّلت `List` اتبعتت جوه `Isolate.run`، التعديل بيحصل على نسخة الـ Worker بس، والـ `List` الأصلية في الـ Main Isolate بتفضل زي ما هي.

### Professional English Answer
Dart isolates do **not** share mutable memory; each isolate has its own private heap and Event Loop, communicating exclusively via message passing (`SendPort`/`ReceivePort`). When an object like a `List` is captured by `Isolate.run`, it is copied (or transferred if immutable/exit-optimized) to the worker isolate. Mutating it inside the worker modifies only the worker's copy; the original `List` in the Main Isolate remains unchanged.

### Code Example
```dart
final items = [1, 2, 3];
final copy = await Isolate.run(() {
  items.add(99);
  return items;
});
// copy == [1, 2, 3, 99], items == [1, 2, 3]
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Isolates share static variables and singletons, just like Java/Kotlin threads."*
- **Why incorrect:** Each isolate gets fresh static/global state; updating a singleton `AuthCache` inside a worker isolate does **not** update the Main Isolate's `AuthCache`.

---

## 6. When would you choose `Isolate.spawn` with a persistent worker over `Isolate.run`?

### Simple Egyptian Arabic Explanation
`Isolate.run` ممتازة لمهمة تقيلة واحدة وخلاص لأنها بتفتح Isolate وتقفله أوتوماتيك. بس لو عندك مهام متكررة كتير (مثلاً فلترة بحث مع كل حرف أو تشفير متكرر)، تكلفة فتح وقفْل Isolate كل شوية بتضيع وقت؛ ساعتها الأفضل تعمل **Persistent Worker** بـ `Isolate.spawn` وتبعتله المهام على نفس الـ Isolate.

### Professional English Answer
`Isolate.run` is ideal for **one-off** CPU tasks because it handles spawning, error forwarding, and teardown automatically. However, spawning a new isolate per call adds startup overhead and cannot retain warm in-memory state (such as a preloaded search index or database handle). For **frequent, repeated** background jobs or stateful workers, `Isolate.spawn` with a persistent `ReceivePort`/`SendPort` loop amortizes startup cost across the app lifecycle.

### Code Example
```dart
// One-off heavy work -> Isolate.run
final summary = await Isolate.run(() => parseReport(rawJson));

// Repeated tasks across a session -> Persistent Worker via Isolate.spawn
final worker = await PersistentWorker.spawn();
final a = await worker.runTask(WorkerTaskType.countPrimes, 10000);
final b = await worker.runTask(WorkerTaskType.countPrimes, 20000);
await worker.shutdown();
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Always use `Isolate.spawn` manually because `Isolate.run` is slower for single calls."*
- **Why incorrect:** For single calls, `Isolate.run` uses the same underlying VM isolate mechanism with less boilerplate and automatic cleanup, avoiding port leaks.

---

## 7. Why do programs using `Isolate.spawn` sometimes hang forever after completing their work?

### Simple Egyptian Arabic Explanation
لأن الـ `ReceivePort` المفتوح بيخلي الـ Isolate صاحي ومستني رسائل جديدة. لو نسيت تقفل الـ `ReceivePort` في الـ Main أو في الـ Worker (بـ `.close()`)، البرنامج أو الـ test هيفضل معلق ومش هيقفل.

### Professional English Answer
An open `ReceivePort` keeps an isolate's Event Loop alive because Dart assumes more messages may arrive. If either the Main Isolate or a long-lived Worker Isolate forgets to close its `ReceivePort` (via `port.close()`) once communication ends, the process or test runner will hang indefinitely.

### Code Example
```dart
final port = ReceivePort();
await Isolate.spawn(worker, port.sendPort);
final result = await port.first;
port.close(); // Crucial: lets the isolate terminate cleanly
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Once a spawned worker sends its reply, Dart automatically closes all `ReceivePort`s and exits the isolate."*
- **Why incorrect:** An isolate stays alive as long as it has an open `ReceivePort` (whether listened to with `.listen(...)`, held by a `StreamIterator`, or never closed). Both Main and persistent Worker must explicitly close their ports (e.g., via `port.close()` or `subscription.cancel()`).

---

## 8. What is `Completer<T>`, when should you use it, and what happens if `complete()` is called twice?

### Simple Egyptian Arabic Explanation
الـ `Completer<T>` أداة بتعملك `Future<T>` وتديك إمكانية تقفله بإيدك بـ `complete()` أو `completeError()`. بنستخدمه لما نحول API قديم شغال بـ Callbacks لـ `Future`، أو وقت الـ Handshake مع Isolate. لو ناديت `complete()` مرتين على نفس الـ `Completer` بيرمي `StateError`.

### Professional English Answer
`Completer<T>` lets you create a `Future<T>` (`completer.future`) and resolve or reject it manually later via `complete(value)` or `completeError(error)`. Its primary valid use case is adapting **callback-based** or event-driven APIs (e.g., native SDK listeners or isolate handshakes) into `Future`-based APIs. Calling `complete()` or `completeError()` more than once throws a `StateError` ("Future already completed"), so guard callbacks with `if (!completer.isCompleted)`.

### Code Example
```dart
final completer = Completer<String>();
completer.complete('ok');
// completer.complete('again'); // Throws StateError!
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Use `Completer` inside every `async` function to return the result."*
- **Why incorrect:** Wrapping an already `Future`-returning call in a `Completer` is an unnecessary anti-pattern that frequently drops errors; `async`/`await` already creates and completes a `Future` for you.

---

## 9. If you call `completer.future.timeout(...)` and it times out, is `completer.isCompleted` now `true`? How do you retry safely?

### Simple Egyptian Arabic Explanation
لأ! الـ `timeout()` بيقفل الـ Future المؤقت اللي راجع منه بـ `TimeoutException` بس، إنما **الـ `Completer` الأصلي بيفضل Pending (`isCompleted == false`)**. عشان كده في الـ Retry لازم دايماً تعمل **`Completer` جديد**، وفي الـ callback القديم تتأكد من `isCompleted` قبل ما تكمل.

### Professional English Answer
No. `completer.future.timeout(...)` only completes the *derived* `Future` returned by `.timeout()` with a `TimeoutException`. The original `Completer` remains uncompleted (`isCompleted == false`). If you try to reuse the same `Completer` for a retry and the stale callback from attempt 1 arrives during attempt 2, it can collide or trigger a `StateError`. Always create a **fresh `Completer`** per retry attempt and guard late callbacks with `if (!completer.isCompleted)`.

### Code Example
```dart
Future<String> attemptOnce() {
  final c = Completer<String>(); // Fresh Completer per attempt
  sdkCall((val) {
    if (!c.isCompleted) c.complete(val);
  });
  return c.future.timeout(const Duration(seconds: 2));
}
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Once `TimeoutException` is thrown, the `Completer` is dead/completed and can't receive `complete()`."*
- **Why incorrect:** Calling `complete()` later on the original `Completer` *still succeeds* (unless already completed), which is why stale responses must be isolated from retry attempts.

---

## 10. What happens in a Persistent Worker if a task throws an exception or times out on the caller side?

### Simple Egyptian Arabic Explanation
لو دالة الشغل جوه الـ Worker رمَت Exception وممسكناهاش بـ `try/catch` وبعتناها كرسالة Error، الـ `Completer` في الـ Main هيفضل مستني لحد الـ timeout أو للأبد! ولو حصل `timeout` على الـ Main، لازم نشيل الـ `Completer` من الـ `_pending` map عشان لو الرد وصل متأخر مينفذش `complete` بالغلط.

### Professional English Answer
Inside the worker isolate, task execution should be wrapped in `try/catch` so errors are sent back as structured error replies (`{'id': id, 'ok': false, 'error': ...}`), allowing the main isolate to call `completer.completeError(...)` and keep the worker alive for future tasks. On the caller side, `.timeout(...)` should remove the task ID from the `_pending` map so any late response from the worker is safely ignored rather than causing unexpected state mutations.

### Code Example
```dart
// Inside worker: catch exceptions and reply with structured error
try {
  final result = executeTask(taskName, input);
  replyPort.send({'id': id, 'ok': true, 'result': result});
} catch (e) {
  replyPort.send({'id': id, 'ok': false, 'error': e.toString()});
}
```

### Common Incorrect Answer & Why It Is Incorrect
- **Incorrect:** *"Unhandled exceptions in a spawned worker automatically reject the caller's `Future`."*
- **Why incorrect:** Unless wired explicitly via `errorsAreFatal: false` + `addErrorListener` or caught inside the worker's message handler, an unhandled exception crashes the worker isolate without resolving pending per-task `Completer`s.

