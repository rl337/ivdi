import Foundation

/// Where a program prints.
///
/// ## What
///
/// One method, `print(_:)`, with a real implementation that writes to standard output and a recording one.
///
/// ## Why this exists
///
/// Output printed straight to the terminal cannot be asserted on. Take a ``Console`` and a test
/// can check exactly what was said (``MemoryConsole/lines``), and a headless run can stay quiet.
///
/// ## Example
///
/// ```swift
/// let console = MemoryConsole()
/// console.print("loaded 10 levels")
/// assert(console.lines == ["loaded 10 levels"])
/// ```
public protocol Console: AnyObject {
    /// Writes one line.
    func print(_ line: String)
}

/// Standard output.
public final class StandardConsole: Console {
    public init() {}
    public func print(_ line: String) { Swift.print(line) }
}

/// Records every line instead of printing it.
///
/// ## What
///
/// A ``Console`` that keeps what it was given, in order.
///
/// ## Why this exists
///
/// So a test can assert on messages (or on their absence) without capturing a process's output.
///
/// ## Example
///
/// ```swift
/// let console = MemoryConsole()
/// console.print("a"); console.print("b")
/// assert(console.lines.joined() == "ab")
/// console.clear()
/// assert(console.lines.isEmpty)
/// ```
public final class MemoryConsole: Console, @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [String] = []

    public init() {}

    /// Every line printed so far, oldest first.
    public var lines: [String] { lock.lock(); defer { lock.unlock() }; return recorded }

    public func print(_ line: String) { lock.lock(); recorded.append(line); lock.unlock() }

    /// Forgets everything recorded.
    public func clear() { lock.lock(); recorded.removeAll(); lock.unlock() }
}
