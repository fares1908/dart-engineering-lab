# Async & Concurrency Visual Diagrams

This document collects visual diagrams for all six Phase 1 modules.

## 1. Event Loop Execution

```mermaid
flowchart TD
    Start["Run Synchronous Code"] --> CheckMicro{"Microtask Queue empty?"}
    CheckMicro -- No --> RunMicro["Pop and run next Microtask"]
    RunMicro --> CheckMicro
    CheckMicro -- Yes --> CheckEvent{"Event Queue empty?"}
    CheckEvent -- No --> RunEvent["Pop and run ONE Event callback"]
    RunEvent --> CheckMicro
    CheckEvent -- Yes --> Done["Isolate idle or exits if no open ports/timers"]
```

## 2. Sequential vs. Concurrent Futures

```mermaid
sequenceDiagram
    participant Main as Main Isolate
    participant TaskA as fetchProfile (40 ms)
    participant TaskB as fetchNotifications (40 ms)

    Note over Main,TaskB: Sequential: await TaskA, then await TaskB (~80 ms)
    Main->>TaskA: start
    TaskA-->>Main: Profile (40 ms)
    Main->>TaskB: start
    TaskB-->>Main: Notifications (80 ms)

    Note over Main,TaskB: Concurrent: Future.wait([TaskA, TaskB]) (~40 ms)
    Main->>TaskA: start
    Main->>TaskB: start
    TaskA-->>Main: Profile (40 ms)
    TaskB-->>Main: Notifications (40 ms)
```

## 3. Main and Worker Isolate Communication

```mermaid
flowchart LR
    subgraph MainIsolate["Main Isolate (Private Heap)"]
        MR["mainReceivePort"]
        WSP["workerSendPort (handle)"]
    end
    subgraph WorkerIsolate["Worker Isolate (Private Heap)"]
        WR["workerReceivePort"]
        MSP["mainSendPort (handle)"]
    end

    WSP -- "Requests copied/sent" --> WR
    MSP -- "Replies copied/sent" --> MR
```

## 4. Completer Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Pending: "Completer<T>() created (isCompleted == false)"
    Pending --> CompletedValue: "completer.complete(value)"
    Pending --> CompletedError: "completer.completeError(error)"
    CompletedValue --> [*]: "future resolves (isCompleted == true)"
    CompletedError --> [*]: "future rejects (isCompleted == true)"
    Pending --> TimedOutView: "future.timeout() throws TimeoutException"
    TimedOutView --> Pending: "Original Completer stays pending!"
```

## 5. Isolate Handshake

```mermaid
sequenceDiagram
    participant Main as Main Isolate
    participant Worker as Worker Isolate

    Main->>Main: Create handshakePort (ReceivePort)
    Main->>Worker: Isolate.spawn(entry, handshakePort.sendPort)
    Worker->>Worker: Initialize state & create workerReceivePort
    Worker-->>Main: handshakePort.sendPort.send(workerReceivePort.sendPort)
    Main->>Main: Store workerSendPort & close handshakePort
    Note over Main,Worker: Handshake complete — ready for requests
```

## 6. Persistent Worker Lifecycle

```mermaid
sequenceDiagram
    participant Caller as Caller / UI
    participant Proxy as PersistentWorker (Main)
    participant Worker as Worker Isolate

    Caller->>Proxy: PersistentWorker.spawn()
    Proxy->>Worker: Isolate.spawn + handshake Completer
    Worker-->>Proxy: Send workerSendPort
    Proxy-->>Caller: Worker ready

    Caller->>Proxy: runTask(id=0, square, 7)
    Proxy->>Worker: {id: 0, taskType: square, input: 7}
    Worker-->>Proxy: {id: 0, ok: true, result: 49}
    Proxy-->>Caller: Completer 0 resolves (49)

    Caller->>Proxy: runTask(id=1, countPrimes, 200000)
    Proxy->>Worker: {id: 1, taskType: countPrimes, input: 200000}
    Worker-->>Proxy: {id: 1, ok: true, result: 17984}
    Proxy-->>Caller: Completer 1 resolves (17984)

    Caller->>Proxy: shutdown()
    Proxy->>Worker: {type: shutdown}
    Worker->>Worker: workerReceivePort.close() & isolate exits
    Proxy->>Proxy: Close responsePort & reject any pending tasks
```

