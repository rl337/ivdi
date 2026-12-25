import Foundation

/// How eagerly an injector builds its singletons.
///
/// ## Why this exists
///
/// A missing binding or a cycle is cheapest to find at launch, not when a player taps a button.
/// `production` builds every singleton up front so a broken graph fails at start.
public enum Stage {
    /// Build objects on first use.
    case development
    /// Build every singleton when the injector is made.
    case production
}

/// Builds an ``Injector`` from a ``Config``.
///
/// ## Example
///
/// ```swift
/// let config = Config()
/// config.register(String.self) { _ in "hello" }
/// let inj = try getInjector(config)
/// assert(try inj.inject(String.self) == "hello")
/// ```
///
/// - Throws: In the `production` stage, the first error met while building singletons.
public func getInjector(_ config: Config, stage: Stage = .development) throws -> Injector {
    let injector = Injector(config: config)
    if stage == .production { try injector.createSingletons() }
    return injector
}

/// Guice-style dependency injection for Swift: asks the config's factories for objects.
///
/// ## What
///
/// ``Injector`` resolves a request for a type (and optional tags) to an object, building what it
/// needs along the way, sharing singletons, and reporting missing bindings and cycles by name.
///
/// ## Why this exists
///
/// Code that builds its own collaborators cannot be tested without them, or run with different
/// ones. Asking an injector means the caller names only the abstraction it needs.
///
/// ## Matching
///
/// A request with tags finds the exact binding if there is one. Otherwise it picks the binding
/// whose tags are the largest subset of the request's tags, so `["prod", "eu"]` can be answered
/// by a binding tagged `["prod"]`. An untagged binding is the fallback for everything. Equally
/// good matches throw ``InjectorError/ambiguous(_:candidates:)``.
///
/// ## Threading
///
/// An injector may be used from any thread. Singleton creation is serialised.
///
/// ## Example
///
/// ```swift
/// let config = Config()
/// config.register(String.self, tags: ["greeting"]) { _ in "hello" }
/// config.register(String.self) { _ in "plain" }
/// let inj = try getInjector(config)
/// assert(try inj.inject(String.self, tags: ["greeting", "extra"]) == "hello")
/// assert(try inj.inject(String.self) == "plain")
/// ```
public final class Injector: @unchecked Sendable {
    private let bindings: [Key: Config.Binding]
    private var singletons: [Key: Any] = [:]
    private var resolving: [Key] = []
    private let lock = NSRecursiveLock()

    init(config: Config) {
        self.bindings = config.bindings
    }

    /// Returns an object for `type`, qualified by `tags`.
    ///
    /// - Throws: ``InjectorError`` when nothing matches, matches are ambiguous, a cycle is found,
    ///   or a factory returns the wrong type. Errors thrown by factories pass through unchanged.
    public func inject<T>(_ type: T.Type = T.self, tags: Set<String> = []) throws -> T {
        let requested = Key(type, tags: tags)
        lock.lock(); defer { lock.unlock() }
        let binding = try find(requested)
        let value = try make(binding)
        guard let typed = value as? T else {
            throw InjectorError.typeMismatch(requested, got: String(describing: Swift.type(of: value)))
        }
        return typed
    }

    /// Like ``inject(_:tags:)`` but returns nil when there is no binding at all.
    /// Other errors (cycles, ambiguity, factory failures) still throw.
    public func injectIfBound<T>(_ type: T.Type = T.self, tags: Set<String> = []) throws -> T? {
        do { return try inject(type, tags: tags) } catch InjectorError.noBinding { return nil }
    }

    /// Whether a request for `type` and `tags` would find a binding.
    public func canInject<T>(_ type: T.Type, tags: Set<String> = []) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return (try? find(Key(type, tags: tags))) != nil
    }

    // MARK: internals

    func createSingletons() throws {
        lock.lock(); defer { lock.unlock() }
        // Sorted so the first error is the same on every run.
        for binding in bindings.values.sorted(by: { $0.key.description < $1.key.description }) {
            if case .singleton = binding.scope { _ = try make(binding) }
        }
    }

    private func find(_ requested: Key) throws -> Config.Binding {
        if let exact = bindings[requested] { return exact }
        let sameType = bindings.values.filter { $0.key.identifier == requested.identifier && $0.key.tags.isSubset(of: requested.tags) }
        guard let best = sameType.map({ $0.key.tags.count }).max() else { throw InjectorError.noBinding(requested) }
        let top = sameType.filter { $0.key.tags.count == best }
        if top.count > 1 { throw InjectorError.ambiguous(requested, candidates: top.map(\.key).sorted { $0.description < $1.description }) }
        return top[0]
    }

    private func make(_ binding: Config.Binding) throws -> Any {
        let key = binding.key
        if let at = resolving.firstIndex(of: key) { throw InjectorError.cycle(Array(resolving[at...]) + [key]) }
        let build: () throws -> Any = { [self] in
            resolving.append(key)
            defer { resolving.removeLast() }
            return try binding.factory(self)
        }
        switch binding.scope {
        case .transient:
            return try build()
        case .singleton, .lazySingleton:
            if let have = singletons[key] { return have }
            let made = try build()
            singletons[key] = made
            return made
        case .custom(let provider):
            return try provider.instance(for: key, create: build)
        }
    }
}
