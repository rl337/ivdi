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
