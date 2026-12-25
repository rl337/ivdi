import Foundation

/// A source of randomness that can be replayed.
///
/// ## What
///
/// Hands out random numbers, either from the system or from a seed.
///
/// ## Why this exists
///
/// Anything random (spawns, shuffles, jitter) is untestable and unreplayable if it reaches for
/// the global generator. Inject a ``RandomSource`` and a test, a replay, or a bug report can
/// repeat the same run from one seed.
///
/// ## Example
///
/// ```swift
/// var a = SeededRandom(seed: 7), b = SeededRandom(seed: 7)
/// assert(a.next() == b.next())
/// ```
public protocol RandomSource {
    /// The next 64 random bits.
    mutating func next() -> UInt64
}

/// Uses the system generator.
public struct SystemRandom: RandomSource {
    public init() {}
    public mutating func next() -> UInt64 { UInt64.random(in: .min ... .max) }
}

/// A small deterministic generator (SplitMix64): the same seed gives the same sequence.
public struct SeededRandom: RandomSource, RandomNumberGenerator {
    private var state: UInt64

    /// Creates a generator that starts from `seed`.
    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

public extension RandomSource {
    /// A number in `0 ..< 1`, with 53 bits of precision.
    mutating func nextUnit() -> Double { Double(next() >> 11) / Double(1 << 53) }

    /// A number in `range`. Traps on an empty range, like `Int.random(in:)`.
    mutating func next(in range: Range<Int>) -> Int {
        precondition(!range.isEmpty, "empty range")
        return range.lowerBound + Int(next() % UInt64(range.count))
    }
}

/// One random stream shared by reference.
///
/// ## What
///
/// A class that wraps any ``RandomSource`` (or `RandomNumberGenerator`) behind a lock, so every holder draws from the same stream.
///
/// ## Why this exists
///
/// ``RandomSource`` is a value type, so two objects each holding a copy would replay the same numbers.
/// A game wants one stream per run: seed it once, hand the same instance to everything that rolls dice,
/// and the whole run replays from the seed.
///
/// ## Example
///
/// ```swift
/// let a = SharedRandom(SeededRandom(seed: 7))
/// let b = SharedRandom(SeededRandom(seed: 7))
/// assert(a.next() == b.next())
/// assert(a.next(in: 0..<10) == b.next(in: 0..<10))
/// ```
public final class SharedRandom: @unchecked Sendable {
    private let lock = NSLock()
    private var generator: any RandomNumberGenerator

    /// Wraps a generator. The default is the system generator.
    public init(_ generator: any RandomNumberGenerator = SystemRandomNumberGenerator()) { self.generator = generator }

    /// Wraps a ``RandomSource`` that is not also a `RandomNumberGenerator` (``SeededRandom`` is both, so `init(_:)` takes it).
    public convenience init<S: RandomSource>(source: S) { self.init(Adapter(source)) }

    /// The next 64 random bits.
    public func next() -> UInt64 { lock.lock(); defer { lock.unlock() }; return generator.next() }
    /// A number in `0 ..< 1`.
    public func nextUnit() -> Double { Double(next() >> 11) / Double(1 << 53) }
    /// A number in `range`. Traps on an empty range.
    public func next(in range: Range<Int>) -> Int {
        precondition(!range.isEmpty, "empty range")
        return range.lowerBound + Int(next() % UInt64(range.count))
    }

    private struct Adapter<S: RandomSource>: RandomNumberGenerator {
        var source: S
        init(_ source: S) { self.source = source }
        mutating func next() -> UInt64 { source.next() }
    }
}
