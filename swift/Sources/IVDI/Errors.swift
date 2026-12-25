/// Errors produced by an ``Injector``.
///
/// ## What
///
/// Every way a request can fail, with the keys involved so the message says what to fix.
///
/// ## Why this exists
///
/// Dependency injection fails far from where the mistake was made. These cases name the missing
/// binding, or print the whole cycle, rather than leaving a crash or a silent nil.
///
/// ## Example
///
/// ```swift
/// let inj = try getInjector(Config())
/// do { _ = try inj.inject(Int.self) } catch let e as InjectorError {
///     assert(e == .noBinding(Key(Int.self)))
/// }
/// ```
public enum InjectorError: Error, Equatable, CustomStringConvertible {
    /// Nothing is registered for the key (and no tagged binding is a close enough match).
    case noBinding(Key)
    /// Several bindings match equally well; add a tag to say which you mean.
    case ambiguous(Key, candidates: [Key])
    /// A dependency needs itself, directly or through others. The path ends where it began.
    case cycle([Key])
    /// The registered factory returned something that is not the requested type.
    case typeMismatch(Key, got: String)

    public var description: String {
        switch self {
        case .noBinding(let k): return "no binding for \(k)"
        case .ambiguous(let k, let c): return "\(k) is ambiguous between \(c.map(\.description).joined(separator: ", "))"
        case .cycle(let path): return "dependency cycle: \(path.map(\.description).joined(separator: " -> "))"
        case .typeMismatch(let k, let got): return "binding for \(k) produced a \(got)"
        }
    }
}
