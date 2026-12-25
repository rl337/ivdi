import Foundation
import IVDI

/// Binds the stdlib doubles for a test or a headless run.
///
/// ## What
///
/// A ``Module`` that registers an in-memory ``TimeSource`` (``ManualTime``), a ``Scheduler``
/// (``ManualScheduler`` on that clock), ``KeyValueStore``, ``FileStore`` and ``Console``, plus a seeded
/// ``SharedRandom``, each as a per-injector singleton.
///
/// ## Why this exists
///
/// Every test and every headless run wants the same six things, wired the same way. Install this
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
    /// Where the default ``ManualTime`` starts.
    public let start: Date
    /// A clock to bind instead of a fresh ``ManualTime``, for a game's own clock type.
    public let time: (any TimeSource)?
    /// A generator to feed the shared random stream instead of ``SeededRandom``, for a test's own sequence.
    public let generator: (any RandomNumberGenerator)?

    /// Creates the module. The same `seed` gives the same random numbers on every run.
    /// Pass `time` or `generator` to replace one default and keep the rest.
    public init(seed: UInt64 = 1,
                start: Date = Date(timeIntervalSince1970: 1_700_000_000),
                time: (any TimeSource)? = nil,
                generator: (any RandomNumberGenerator)? = nil) {
        self.seed = seed
        self.start = start
        self.time = time
        self.generator = generator
    }

    public func configure(_ config: Config) {
        let start = self.start, seed = self.seed, generator = self.generator
        // The scheduler runs on the manual clock, so it is bound only when the clock is a ManualTime.
        // A game that brings its own clock type binds its own scheduler.
        if let time = self.time {
            config.register((any TimeSource).self, instance: time)
            if let manual = time as? ManualTime {
                config.register((any Scheduler).self, instance: ManualScheduler(time: manual))
            }
        } else {
            config.register((any TimeSource).self, scope: .singleton) { _ in ManualTime(start) }
            // Lazy, so a game that replaces the clock with its own type and never asks for a scheduler
            // still starts in the production stage.
            config.register((any Scheduler).self, scope: .lazySingleton) { injector in
                guard let manual = try injector.inject((any TimeSource).self) as? ManualTime else {
                    throw InjectorError.noBinding(Key((any Scheduler).self))
                }
                return ManualScheduler(time: manual)
            }
        }
        config.register((any KeyValueStore).self, scope: .singleton) { _ in MemoryKeyValueStore() }
        config.register((any FileStore).self, scope: .singleton) { _ in MemoryFileStore() }
        config.register((any Console).self, scope: .singleton) { _ in MemoryConsole() }
        config.register(SharedRandom.self, scope: .singleton) { _ in
            SharedRandom(generator ?? SeededRandom(seed: seed))
        }
    }
}

/// Binds the real services for an app.
///
/// ## What
///
/// A ``Module`` that registers ``SystemTime``, a `UserDefaults` ``KeyValueStore``, a
/// ``DirectoryFileStore`` under `directory`, ``StandardConsole``, a ``SystemScheduler`` on the main queue, and a system-seeded ``SharedRandom``.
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
        config.register((any Scheduler).self, scope: .singleton) { _ in SystemScheduler() }
        config.register(SharedRandom.self, scope: .singleton) { _ in SharedRandom() }
    }
}
