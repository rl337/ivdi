import Foundation

/// Where "now" comes from.
///
/// ## What
///
/// A one-property abstraction over the clock, with a real implementation and a hand-set one.
///
/// ## Why this exists
///
/// Code that calls `Date()` directly cannot be tested for cooldowns, expiry, or daily resets
/// without waiting. Inject a ``TimeSource`` and move time by hand in tests.
///
/// ## Example
///
/// ```swift
/// let time = ManualTime(Date(timeIntervalSince1970: 0))
/// time.advance(seconds: 90)
/// assert(time.now.timeIntervalSince1970 == 90)
/// ```
public protocol TimeSource {
    /// The current time.
    var now: Date { get }
}

/// The device clock.
public struct SystemTime: TimeSource {
    public init() {}
    public var now: Date { Date() }
}

/// A clock you set yourself. A class, so everything sharing it sees the same time.
public final class ManualTime: TimeSource, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date

    /// Creates a clock stopped at `start`.
    public init(_ start: Date = Date(timeIntervalSince1970: 0)) { current = start }

    public var now: Date { lock.lock(); defer { lock.unlock() }; return current }

    /// Moves the clock forward (or back, with a negative number).
    public func advance(seconds: TimeInterval) {
        lock.lock(); defer { lock.unlock() }
        current = current.addingTimeInterval(seconds)
    }
}
