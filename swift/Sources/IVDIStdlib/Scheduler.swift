import Foundation

/// A handle on work that was scheduled to run later.
/// ## What
/// What ``Scheduler/schedule(after:repeating:_:)`` returns. It reports whether the work has run and
/// can cancel it before it does.
/// ## Why this exists
/// A banner that hides after 3 seconds must not hide the next banner if it was replaced. Holding the
/// handle lets the owner cancel the old timer.
/// ## Example
/// ```swift
/// let time = ManualTime()
/// let scheduler = ManualScheduler(time: time)
/// let task = scheduler.schedule(after: 5) { print("late") }
/// task.cancel()
/// scheduler.advance(seconds: 10)
/// assert(task.isCancelled && task.runCount == 0)
/// ```
public final class ScheduledTask: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false
    private var runs = 0
    private var onCancel: (() -> Void)?

    public init(onCancel: (() -> Void)? = nil) { self.onCancel = onCancel }

    /// True once ``cancel()`` has been called.
    public var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return cancelled }
    /// How many times the work has run. A one-shot task is 1 after it has run; a repeating task counts up.
    public var runCount: Int { lock.lock(); defer { lock.unlock() }; return runs }

    /// Stops any further runs. Cancelling twice, or after the work has run, is harmless.
    public func cancel() {
        lock.lock()
        let first = !cancelled
        cancelled = true
        let hook = onCancel
        onCancel = nil
        lock.unlock()
        if first { hook?() }
    }

    func didRun() { lock.lock(); runs += 1; lock.unlock() }
}

/// Runs work later.
/// ## What
/// "Do this after N seconds, optionally again every N seconds", plus an `async` ``sleep(for:)``.
/// ``SystemScheduler`` uses Dispatch; ``ManualScheduler`` runs the work when a test advances time.
/// ## Why this exists
/// `Task.sleep`, `DispatchQueue.asyncAfter` and `Timer` all wait in real time, so code that uses
/// them is either untested or tested by sleeping. Inject a ``Scheduler`` and a test can say "20
/// seconds later" and get the result at once.
/// ## Example
/// ```swift
/// let time = ManualTime()
/// let scheduler = ManualScheduler(time: time)
/// var saved = false
/// scheduler.schedule(after: 20) { saved = true }
/// scheduler.advance(seconds: 19)
/// assert(!saved)
/// scheduler.advance(seconds: 1)
/// assert(saved)
/// ```
public protocol Scheduler: AnyObject {
    /// Runs `action` once `delay` seconds from now, and then every `interval` seconds if one is given
    /// (an interval of zero or less means run once). Keep the result to cancel it.
    @discardableResult
    func schedule(after delay: TimeInterval, repeating interval: TimeInterval?, _ action: @escaping () -> Void) -> ScheduledTask
}

public extension Scheduler {
    /// Runs `action` once, `delay` seconds from now.
    @discardableResult
    func schedule(after delay: TimeInterval, _ action: @escaping () -> Void) -> ScheduledTask {
        schedule(after: delay, repeating: nil, action)
    }

    /// Waits `seconds` on this scheduler's clock. Throws `CancellationError` if the calling task is
    /// cancelled first, and then the wait is dropped.
    /// ## Example
    /// ```swift
    /// let scheduler = ManualScheduler(time: ManualTime())
    /// let waiter = Task { try await scheduler.sleep(for: 3); return "done" }
    /// while scheduler.pendingCount == 0 { await Task.yield() }
    /// scheduler.advance(seconds: 3)
    /// assert(try await waiter.value == "done")
    /// ```
    func sleep(for seconds: TimeInterval) async throws {
        let wait = Wait()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                wait.begin(continuation)
                wait.attach(schedule(after: seconds) { wait.finish() })
            }
        } onCancel: {
            wait.cancel()
        }
    }
}

/// The state shared by a sleeping task and the work that wakes it, so it is resumed exactly once.
private final class Wait: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Void, Error>?
    private var task: ScheduledTask?
    private var done = false
    private var cancelled = false

    func begin(_ c: CheckedContinuation<Void, Error>) {
        lock.lock()
        if cancelled { done = true; lock.unlock(); c.resume(throwing: CancellationError()); return }
        continuation = c
        lock.unlock()
    }

    func attach(_ t: ScheduledTask) {
        lock.lock()
        let stale = done
        if !stale { task = t }
        lock.unlock()
        if stale { t.cancel() }
    }

    func finish() {
        lock.lock()
        let c = done ? nil : continuation
        done = true
        continuation = nil
        lock.unlock()
        c?.resume()
    }

    func cancel() {
        lock.lock()
        cancelled = true
        let c = done ? nil : continuation
        done = c != nil || done
        continuation = nil
        let t = task
        lock.unlock()
        t?.cancel()
        c?.resume(throwing: CancellationError())
    }
}

/// The real scheduler, on a Dispatch queue.
/// ## What
/// A ``Scheduler`` that runs work with `DispatchQueue.asyncAfter` on the queue you give it (the main queue by default).
/// ## Why this exists
/// It is the production counterpart of ``ManualScheduler``: the app uses this, tests use that.
/// ## Example
/// ```swift
/// let scheduler = SystemScheduler(queue: DispatchQueue(label: "work"))
/// let done = DispatchSemaphore(value: 0)
/// scheduler.schedule(after: 0.01) { done.signal() }
/// assert(done.wait(timeout: .now() + 5) == .success)
/// ```
public final class SystemScheduler: Scheduler {
    private let queue: DispatchQueue

    public init(queue: DispatchQueue = .main) { self.queue = queue }

    @discardableResult
    public func schedule(after delay: TimeInterval, repeating interval: TimeInterval?, _ action: @escaping () -> Void) -> ScheduledTask {
        let task = ScheduledTask()
        let every = (interval ?? 0) > 0 ? interval : nil
        fire(task, after: max(0, delay), every: every, action)
        return task
    }

    private func fire(_ task: ScheduledTask, after delay: TimeInterval, every: TimeInterval?, _ action: @escaping () -> Void) {
        queue.asyncAfter(deadline: .now() + delay) { [self] in
            guard !task.isCancelled else { return }
            action()
            task.didRun()
            if let every { fire(task, after: every, every: every, action) }
        }
    }
}

/// A scheduler that runs work only when a test moves time.
/// ## What
/// A ``Scheduler`` on a ``ManualTime``. ``advance(seconds:)`` moves the clock and runs, in order,
/// everything that falls due, with the clock set to each task's due time while it runs. Work that
/// schedules more work inside the window is run too.
/// ## Why this exists
/// It makes timing code deterministic: no waiting, no flakiness, the same order every run.
/// Advance through the scheduler, not the clock: moving ``ManualTime`` alone does not run anything.
/// ## Example
/// ```swift
/// let time = ManualTime()
/// let scheduler = ManualScheduler(time: time)
/// var log: [String] = []
/// scheduler.schedule(after: 3.5) { log.append("hide banner") }
/// scheduler.schedule(after: 1, repeating: 1) { log.append("tick") }
/// scheduler.advance(seconds: 4)
/// assert(log == ["tick", "tick", "tick", "hide banner", "tick"])
/// ```
public final class ManualScheduler: Scheduler, @unchecked Sendable {
    private struct Entry {
        let id: Int
        var due: TimeInterval
        let every: TimeInterval?
        let action: () -> Void
        let task: ScheduledTask
    }

    private let lock = NSLock()
    private let time: ManualTime
    private var entries: [Entry] = []
    private var nextID = 0

    /// Creates a scheduler on `time`. Share the same ``ManualTime`` with everything else under test.
    public init(time: ManualTime) { self.time = time }

    /// How many tasks are waiting to run.
    public var pendingCount: Int { lock.lock(); defer { lock.unlock() }; return entries.count }

    /// Seconds from now until the next task is due, or nil if nothing is waiting.
    public var nextDelay: TimeInterval? {
        lock.lock(); defer { lock.unlock() }
        return entries.map(\.due).min().map { max(0, $0 - time.monotonic) }
    }

    @discardableResult
    public func schedule(after delay: TimeInterval, repeating interval: TimeInterval?, _ action: @escaping () -> Void) -> ScheduledTask {
        lock.lock()
        let id = nextID
        nextID += 1
        let task = ScheduledTask(onCancel: { [weak self] in self?.remove(id) })
        let every = (interval ?? 0) > 0 ? interval : nil
        entries.append(Entry(id: id, due: time.monotonic + max(0, delay), every: every, action: action, task: task))
        lock.unlock()
        return task
    }

    /// Moves the clock forward by `seconds` and runs everything that falls due on the way.
    public func advance(seconds: TimeInterval) {
        guard seconds > 0 else { runDue(); return }
        let target = time.monotonic + seconds
        while let next = popDue(by: target) {
            let behind = next.due - time.monotonic
            if behind > 0 { time.advance(seconds: behind) }
            run(next)
        }
        let rest = target - time.monotonic
        if rest > 0 { time.advance(seconds: rest) }
    }

    /// Runs what is already due at the current time, without moving the clock.
    public func runDue() {
        while let next = popDue(by: time.monotonic) { run(next) }
    }

    private func run(_ entry: Entry) {
        guard !entry.task.isCancelled else { return }
        entry.action()
        entry.task.didRun()
        if let every = entry.every, !entry.task.isCancelled {
            lock.lock()
            entries.append(Entry(id: entry.id, due: entry.due + every, every: every, action: entry.action, task: entry.task))
            lock.unlock()
        }
    }

    /// Removes and returns the earliest task due at or before `limit` (ties run in the order scheduled).
    private func popDue(by limit: TimeInterval) -> Entry? {
        lock.lock(); defer { lock.unlock() }
        var best: Int?
        for (i, e) in entries.enumerated() where e.due <= limit {
            if let b = best {
                if e.due < entries[b].due || (e.due == entries[b].due && e.id < entries[b].id) { best = i }
            } else { best = i }
        }
        return best.map { entries.remove(at: $0) }
    }

    private func remove(_ id: Int) {
        lock.lock(); defer { lock.unlock() }
        entries.removeAll { $0.id == id }
    }
}
