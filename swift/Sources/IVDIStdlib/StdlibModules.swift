import Foundation
import IVDI

/// Binds the stdlib doubles for a test or a headless run.
///
/// ## What
///
/// A ``Module`` that registers an in-memory ``TimeSource`` (``ManualTime``), ``KeyValueStore``,
/// ``FileStore`` and ``Console``, plus a seeded ``SharedRandom``, each as a per-injector singleton.
///
/// ## Why this exists
///
/// Every test and every headless run wants the same five things, wired the same way. Install this
/// module instead of repeating the wiring, then override only what the test cares about (a later
/// `register` wins, so `Config.copy()` plus one `register` replaces a single service).
///
/// ## Example
///
/// ```swift
/// let config = Config()
/// config.install(MemoryStdlib(seed: 42))
/// let injector = try getInjector(config)
/// let time = try injector.inject((any TimeSource).self)
/// let console = try injector.inject((any Console).self)
/// console.print("t=\(time.monotonic)")
/// assert((console as? MemoryConsole)?.lines == ["t=0.0"])
/// ```
public struct MemoryStdlib: Module {
    /// The seed for the shared random stream.
    public let seed: UInt64

    /// Creates the module. The same `seed` gives the same random numbers on every run.
    public init(seed: UInt64 = 1) { self.seed = seed }

    public func configure(_ config: Config) {
        config.register((any TimeSource).self, scope: .singleton) { _ in ManualTime(Date(timeIntervalSince1970: 1_700_000_000)) }
        config.register((any KeyValueStore).self, scope: .singleton) { _ in MemoryKeyValueStore() }
        config.register((any FileStore).self, scope: .singleton) { _ in MemoryFileStore() }
        config.register((any Console).self, scope: .singleton) { _ in MemoryConsole() }
        let seed = self.seed
        config.register(SharedRandom.self, scope: .singleton) { _ in SharedRandom(SeededRandom(seed: seed)) }
    }
}

/// Binds the real services for an app.
///
/// ## What
///
/// A ``Module`` that registers ``SystemTime``, a `UserDefaults` ``KeyValueStore``, a
/// ``DirectoryFileStore`` under `directory`, ``StandardConsole``, and a system-seeded ``SharedRandom``.
///
/// ## Why this exists
///
/// It is the production counterpart of ``MemoryStdlib``: the app installs this, tests install that,
/// and nothing else in the program changes.
///
/// ## Example
///
/// ```swift
/// let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ivdi-\(UUID().uuidString)")
/// defer { try? FileManager.default.removeItem(at: dir) }
/// let config = Config()
/// config.install(SystemStdlib(directory: dir, defaults: MemoryKeyValueStore()))
/// let injector = try getInjector(config)
/// assert(try injector.inject((any FileStore).self) is DirectoryFileStore)
/// ```
public struct SystemStdlib: Module {
    /// Where the ``FileStore`` keeps its files.
    public let directory: URL
    /// The key-value store to bind; `UserDefaults.standard` unless overridden (a suite, or a memory store for a dry run).
    public let defaults: any KeyValueStore

    public init(directory: URL, defaults: any KeyValueStore = UserDefaults.standard) {
        self.directory = directory
        self.defaults = defaults
    }

    public func configure(_ config: Config) {
        let directory = self.directory, defaults = self.defaults
        config.register((any TimeSource).self, scope: .singleton) { _ in SystemTime() }
        config.register((any KeyValueStore).self, instance: defaults)
        config.register((any FileStore).self, scope: .singleton) { _ in try DirectoryFileStore(directory: directory) }
        config.register((any Console).self, scope: .singleton) { _ in StandardConsole() }
        config.register(SharedRandom.self, scope: .singleton) { _ in SharedRandom() }
    }
}
