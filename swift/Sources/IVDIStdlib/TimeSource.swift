import Foundation

/// Where "now" comes from.
///
/// ## What
///
/// A two-property abstraction over the clock, wall time and a monotonic count, with a real implementation and a hand-set one.
///
/// ## Why this exists
///
/// Code that calls `Date()` directly cannot be tested for cooldowns, expiry, or daily resets
/// without waiting. Inject a ``TimeSource`` and move time by hand in tests. Wall time can jump (a
/// user changes the clock, a time zone changes), so durations and frame timing read ``monotonic``,
/// which only ever moves forward.
///
/// ## Example
///
/// ```swift
/// let time = ManualTime(Date(timeIntervalSince1970: 0))
/// time.advance(seconds: 90)
/// assert(time.now.timeIntervalSince1970 == 90)
/// assert(time.monotonic == 90)
/// ```
public protocol TimeSource {
    /// The current time.
    var now: Date { get }
    /// Seconds since an arbitrary start that only increases. Use it to measure durations; never to show a date.
    var monotonic: TimeInterval { get }
}

/// The device clock.
public struct SystemTime: TimeSource {
    public init() {}
    public var now: Date { Date() }
    public var monotonic: TimeInterval { ProcessInfo.processInfo.systemUptime }
}

/// A clock you set yourself.
///
/// ## What
///
/// A ``TimeSource`` that stands still until told to move. A class, so everything sharing it sees the same time.
///
/// ## Why this exists
///
/// Tests of cooldowns, daily resets and expiry need to be able to say "a day later" without waiting
/// a day, and to say it the same way every run.
///
/// ## Example
///
/// ```swift
/// let time = ManualTime(Date(timeIntervalSince1970: 1_000))
/// time.advance(seconds: 60)
/// time.set(Date(timeIntervalSince1970: 5_000))   // a wall-clock jump
/// assert(time.now.timeIntervalSince1970 == 5_000)
/// assert(time.monotonic == 60)                   // monotonic time did not jump
/// ```
public final class ManualTime: TimeSource, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date
    private var elapsed: TimeInterval = 0

    /// Creates a clock stopped at `start`.
    public init(_ start: Date = Date(timeIntervalSince1970: 0)) { current = start }

    public var now: Date { lock.lock(); defer { lock.unlock() }; return current }
    public var monotonic: TimeInterval { lock.lock(); defer { lock.unlock() }; return elapsed }

    /// Moves the clock forward, or back with a negative number. Monotonic time only follows forward moves.
    public func advance(seconds: TimeInterval) {
        lock.lock(); defer { lock.unlock() }
        current = current.addingTimeInterval(seconds)
        if seconds > 0 { elapsed += seconds }
    }

    /// Sets wall time to `date` without touching monotonic time, as when a user changes the device clock.
    public func set(_ date: Date) {
        lock.lock(); defer { lock.unlock() }
        current = date
    }
}
