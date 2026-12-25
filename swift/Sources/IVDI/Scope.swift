/// How long an injected object lives.
///
/// ## What
///
/// ``Scope`` says whether the injector builds a fresh object per request or reuses one.
///
/// ## Why this exists
///
/// A logger or a database pool should be built once and shared; a request object should be
/// fresh each time. The scope is part of the binding so call sites never decide it.
///
/// ## Example
///
/// ```swift
/// final class Counter { var n = 0 }
/// let config = Config()
/// config.register(Counter.self, scope: .singleton) { _ in Counter() }
/// let inj = try getInjector(config)
/// assert(try inj.inject(Counter.self) === inj.inject(Counter.self))
/// ```
public enum Scope {
    /// A new object for every request.
    case transient
    /// One object per injector. The `production` stage builds it when the injector is made, so a broken graph fails at start.
    case singleton
    /// One object per injector, built the first time it is asked for, even in the `production` stage.
    /// Use it for a service that some programs never ask for or cannot always build.
    case lazySingleton
    /// An object whose lifetime a ``ScopeProvider`` decides (a request, a session, a window).
    case custom(ScopeProvider)
}

/// Extension point for scopes other than transient and singleton.
///
/// ## Why this exists
///
/// Apps have lifetimes the library cannot know: one per window, one per signed-in user. A
/// provider keeps its own cache and decides when to call `create`.
///
/// ## Example
///
/// ```swift
/// final class Latest: ScopeProvider {
///     var made: [Key: Any] = [:]
///     func instance(for key: Key, create: () throws -> Any) throws -> Any {
///         if let v = made[key] { return v }
///         let v = try create(); made[key] = v; return v
///     }
/// }
/// ```
public protocol ScopeProvider: AnyObject {
    /// Returns the object for `key`, calling `create` when a new one is needed.
    func instance(for key: Key, create: () throws -> Any) throws -> Any
}
