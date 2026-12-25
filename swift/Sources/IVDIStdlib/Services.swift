import Foundation
import IVDI

/// The six services a game run needs, in one value.
/// ## What
/// A struct holding a ``TimeSource``, ``Scheduler``, ``KeyValueStore``, ``FileStore``, ``Console`` and
/// ``SharedRandom``. Build it from an injector with ``init(injector:)``, or use ``memory(seed:start:time:generator:)``
/// or ``system(directory:defaults:)``.
/// ## Why this exists
/// Game code should not look services up. It takes the ones it needs as plain initializer
/// parameters, and only the places that start a program (the app, a headless run, a test) build an
/// injector and call ``init(injector:)``. This struct is the handful they hand around, so a model
/// takes one `Services` instead of six arguments, and a test swaps the whole set for in-memory ones.
/// ## Example
/// ```swift
/// let services = Services.memory(seed: 7)
/// let model = (clock: services.clock, saves: services.files)   // pass only what each type needs
/// try model.saves.write(Data("{}".utf8), to: "save.json")
/// assert(model.saves.exists("save.json"))
/// services.scheduler.schedule(after: 20) { print("autosave") }
/// ```
public struct Services {
    public var clock: any TimeSource
    public var scheduler: any Scheduler
    public var defaults: any KeyValueStore
    public var files: any FileStore
    public var console: any Console
    public var random: SharedRandom

    public init(clock: any TimeSource, scheduler: any Scheduler, defaults: any KeyValueStore,
                files: any FileStore, console: any Console, random: SharedRandom) {
        self.clock = clock; self.scheduler = scheduler; self.defaults = defaults
        self.files = files; self.console = console; self.random = random
    }

    /// Resolves the six services from `injector`. Throws ``InjectorError/noBinding(_:)`` if one is missing.
    public init(injector: Injector) throws {
        self.init(clock: try injector.inject((any TimeSource).self),
                  scheduler: try injector.inject((any Scheduler).self),
                  defaults: try injector.inject((any KeyValueStore).self),
                  files: try injector.inject((any FileStore).self),
                  console: try injector.inject((any Console).self),
                  random: try injector.inject(SharedRandom.self))
    }

    /// In-memory services: a manual clock and scheduler, memory stores, a seeded random stream.
    /// Pass `time` to use your own clock (then bind a scheduler for it, or use a ``ManualTime``), or
    /// `generator` to supply the random numbers yourself.
    public static func memory(seed: UInt64 = 1,
                              start: Date = Date(timeIntervalSince1970: 1_700_000_000),
                              time: (any TimeSource)? = nil,
                              generator: (any RandomNumberGenerator)? = nil) throws -> Services {
        let config = Config()
        config.install(MemoryStdlib(seed: seed, start: start, time: time, generator: generator))
        return try Services(injector: getInjector(config, stage: .production))
    }

    /// The real services: the device clock, Dispatch scheduler, files under `directory`, and `defaults`.
    public static func system(directory: URL, defaults: any KeyValueStore = UserDefaults.standard) throws -> Services {
        let config = Config()
        config.install(SystemStdlib(directory: directory, defaults: defaults))
        return try Services(injector: getInjector(config, stage: .production))
    }
}
