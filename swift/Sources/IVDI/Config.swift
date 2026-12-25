/// A group of bindings that can be added to a ``Config`` as one unit.
///
/// ## Why this exists
///
/// A feature (audio, saving, analytics) registers its own bindings in one place, and an app
/// installs only the features it wants. Tests install a different module to swap a whole area.
///
/// ## Example
///
/// ```swift
/// struct AudioModule: Module {
///     func configure(_ config: Config) { config.register(String.self) { _ in "audio" } }
/// }
/// let config = Config()
/// config.install(AudioModule())
/// assert(try getInjector(config).inject(String.self) == "audio")
/// ```
public protocol Module {
    /// Adds this module's bindings to `config`.
    func configure(_ config: Config)
}

/// Owns the bindings: which type is answered by which factory, and for how long it lives.
///
/// ## What
///
/// Fill a ``Config`` with `register` calls, then turn it into an ``Injector`` with
/// ``getInjector(_:stage:)``. This mirrors pyiv's `Config` and `get_injector`.
///
/// ## Why this exists
///
/// Swift has no runtime reflection, so an injector cannot look at an initializer and fill it in.
/// A factory closure takes the injector and builds the object, asking for what it needs with
/// `inject`. All construction knowledge sits in one place, the composition root, and nothing
/// else in the program names a concrete type.
///
/// Registering the same key twice keeps the last one, so an overlay can replace a binding.
///
/// ## Example
///
/// ```swift
/// protocol Store { func load() -> String }
/// struct DiskStore: Store { func load() -> String { "disk" } }
/// struct Model { let store: any Store }
///
/// let config = Config()
/// config.register((any Store).self) { _ in DiskStore() }
/// config.register(Model.self, scope: .singleton) { inj in Model(store: try inj.inject((any Store).self)) }
/// let model = try getInjector(config).inject(Model.self)
/// assert(model.store.load() == "disk")
/// ```
public final class Config {
    struct Binding {
        let key: Key
        let scope: Scope
        let factory: (Injector) throws -> Any
    }

    private(set) var bindings: [Key: Binding] = [:]

    /// Creates an empty config.
    public init() {}

    /// Registers a factory for `type`, optionally qualified by `tags`.
    public func register<T>(
        _ type: T.Type,
        tags: Set<String> = [],
        scope: Scope = .transient,
        factory: @escaping (Injector) throws -> T
    ) {
        let key = Key(type, tags: tags)
        bindings[key] = Binding(key: key, scope: scope, factory: { try factory($0) })
    }

    /// Registers an object that already exists. It is shared by every request.
    public func register<T>(_ type: T.Type, tags: Set<String> = [], instance: T) {
        register(type, tags: tags, scope: .singleton) { _ in instance }
    }

    /// Adds every binding a ``Module`` declares.
    public func install(_ module: Module) {
        module.configure(self)
    }

    /// Returns a copy of this config, so a test can replace a few bindings without touching the original.
    ///
    /// ## Example
    ///
    /// ```swift
    /// let real = Config()
    /// real.register(Int.self) { _ in 1 }
    /// let test = real.copy()
    /// test.register(Int.self) { _ in 2 }
    /// assert(try getInjector(real).inject(Int.self) == 1)
    /// assert(try getInjector(test).inject(Int.self) == 2)
    /// ```
    public func copy() -> Config {
        let c = Config()
        c.bindings = bindings
        return c
    }

    /// Whether `key` has an exact binding.
    public func isRegistered(_ key: Key) -> Bool { bindings[key] != nil }
}
