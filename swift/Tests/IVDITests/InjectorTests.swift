import XCTest
@testable import IVDI

protocol Store { func load() -> String }
struct DiskStore: Store { func load() -> String { "disk" } }
struct MemStore: Store { func load() -> String { "mem" } }
final class Counter { var n = 0 }
struct Model { let store: any Store }

final class InjectorTests: XCTestCase {
    func testResolvesByTypeAndBuildsDependencies() throws {
        let config = Config()
        config.register((any Store).self) { _ in DiskStore() }
        config.register(Model.self) { inj in Model(store: try inj.inject((any Store).self)) }
        XCTAssertEqual(try getInjector(config).inject(Model.self).store.load(), "disk")
    }

    func testTransientBuildsEachTimeSingletonOnce() throws {
        let config = Config()
        config.register(Counter.self) { _ in Counter() }
        config.register(Counter.self, tags: ["one"], scope: .singleton) { _ in Counter() }
        let inj = try getInjector(config)
        XCTAssertFalse(try inj.inject(Counter.self) === inj.inject(Counter.self))
        XCTAssertTrue(try inj.inject(Counter.self, tags: ["one"]) === inj.inject(Counter.self, tags: ["one"]))
    }

    func testInstanceIsShared() throws {
        let c = Counter()
        let config = Config()
        config.register(Counter.self, instance: c)
        XCTAssertTrue(try getInjector(config).inject(Counter.self) === c)
    }

    func testMissingBindingNamesTheKey() throws {
        let inj = try getInjector(Config())
        XCTAssertThrowsError(try inj.inject(Int.self)) { XCTAssertEqual($0 as? InjectorError, .noBinding(Key(Int.self))) }
        XCTAssertNil(try inj.injectIfBound(Int.self))
        XCTAssertFalse(inj.canInject(Int.self))
    }

    func testTaggedMatchPicksLargestSubset() throws {
        let config = Config()
        config.register(String.self) { _ in "none" }
        config.register(String.self, tags: ["prod"]) { _ in "prod" }
        config.register(String.self, tags: ["prod", "eu"]) { _ in "prod-eu" }
        let inj = try getInjector(config)
        XCTAssertEqual(try inj.inject(String.self, tags: ["prod", "eu", "x"]), "prod-eu")
        XCTAssertEqual(try inj.inject(String.self, tags: ["prod", "us"]), "prod")
        XCTAssertEqual(try inj.inject(String.self, tags: ["dev"]), "none")
        XCTAssertEqual(try inj.inject(String.self), "none")
    }

    func testTagsWithoutUntaggedFallbackAreNotMatchedByPlainRequest() throws {
        let config = Config()
        config.register(String.self, tags: ["prod"]) { _ in "prod" }
        let inj = try getInjector(config)
        XCTAssertThrowsError(try inj.inject(String.self))
    }

    func testEquallyGoodMatchesAreAmbiguous() throws {
        let config = Config()
        config.register(String.self, tags: ["a"]) { _ in "a" }
        config.register(String.self, tags: ["b"]) { _ in "b" }
        XCTAssertThrowsError(try getInjector(config).inject(String.self, tags: ["a", "b"])) {
            guard case .ambiguous(_, let c)? = $0 as? InjectorError else { return XCTFail("\($0)") }
            XCTAssertEqual(c.count, 2)
        }
    }

    func testCycleIsReportedWithItsPath() throws {
        final class A { let b: B; init(b: B) { self.b = b } }
        final class B { let a: A; init(a: A) { self.a = a } }
        let config = Config()
        config.register(A.self) { inj in A(b: try inj.inject(B.self)) }
        config.register(B.self) { inj in B(a: try inj.inject(A.self)) }
        XCTAssertThrowsError(try getInjector(config).inject(A.self)) {
            guard case .cycle(let path)? = $0 as? InjectorError else { return XCTFail("\($0)") }
            XCTAssertEqual(path.map(\.typeName), ["A", "B", "A"])
        }
    }

    func testFactoryErrorsPassThrough() throws {
        struct Boom: Error {}
        let config = Config()
        config.register(Int.self) { _ in throw Boom() }
        XCTAssertThrowsError(try getInjector(config).inject(Int.self)) { XCTAssertTrue($0 is Boom) }
    }

    func testProductionStageBuildsSingletonsAtStart() throws {
        var built = 0
        let config = Config()
        config.register(Counter.self, scope: .singleton) { _ in built += 1; return Counter() }
        let dev = try getInjector(config)
        XCTAssertEqual(built, 0)
        _ = dev
        _ = try getInjector(config, stage: .production)
        XCTAssertEqual(built, 1)
    }

    func testProductionStageFailsAtStartOnABrokenGraph() throws {
        let config = Config()
        config.register(Model.self, scope: .singleton) { inj in Model(store: try inj.inject((any Store).self)) }
        XCTAssertThrowsError(try getInjector(config, stage: .production))
        XCTAssertNoThrow(try getInjector(config))
    }

    func testSingletonsArePerInjector() throws {
        let config = Config()
        config.register(Counter.self, scope: .singleton) { _ in Counter() }
        let a = try getInjector(config), b = try getInjector(config)
        XCTAssertFalse(try a.inject(Counter.self) === b.inject(Counter.self))
    }

    func testModulesAndCopyOverlay() throws {
        struct StoreModule: Module {
            func configure(_ config: Config) { config.register((any Store).self) { _ in DiskStore() } }
        }
        let real = Config()
        real.install(StoreModule())
        let test = real.copy()
        test.register((any Store).self) { _ in MemStore() }
        XCTAssertEqual(try getInjector(real).inject((any Store).self).load(), "disk")
        XCTAssertEqual(try getInjector(test).inject((any Store).self).load(), "mem")
    }

    func testCustomScope() throws {
        final class Latest: ScopeProvider {
            var made: [Key: Any] = [:]
            var resets = 0
            func instance(for key: Key, create: () throws -> Any) throws -> Any {
                if let v = made[key] { return v }
                let v = try create(); made[key] = v; return v
            }
            func reset() { made = [:]; resets += 1 }
        }
        let scope = Latest()
        let config = Config()
        config.register(Counter.self, scope: .custom(scope)) { _ in Counter() }
        let inj = try getInjector(config)
        let first = try inj.inject(Counter.self)
        XCTAssertTrue(first === (try inj.inject(Counter.self)))
        scope.reset()
        XCTAssertFalse(first === (try inj.inject(Counter.self)))
    }

    func testConcurrentSingletonIsBuiltOnce() throws {
        let lock = NSLock()
        var built = 0
        let config = Config()
        config.register(Counter.self, scope: .singleton) { _ in lock.lock(); built += 1; lock.unlock(); return Counter() }
        let inj = try getInjector(config)
        DispatchQueue.concurrentPerform(iterations: 64) { _ in _ = try? inj.inject(Counter.self) }
        XCTAssertEqual(built, 1)
    }

    func testLazySingletonIsSharedButNotBuiltAtProductionStart() throws {
        final class Slow { static var built = 0; init() { Slow.built += 1 } }
        Slow.built = 0
        let config = Config()
        config.register(Slow.self, scope: .lazySingleton) { _ in Slow() }
        let inj = try getInjector(config, stage: .production)
        XCTAssertEqual(Slow.built, 0, "nothing is built until it is asked for")
        XCTAssertTrue(try inj.inject(Slow.self) === inj.inject(Slow.self))
        XCTAssertEqual(Slow.built, 1)
        XCTAssertFalse(try getInjector(config).inject(Slow.self) === inj.inject(Slow.self), "one per injector")
    }

    func testBrokenLazySingletonFailsOnRequestNotAtStart() throws {
        struct Boom: Error {}
        let config = Config()
        config.register(Int.self, scope: .lazySingleton) { _ in throw Boom() }
        let inj = try getInjector(config, stage: .production)
        XCTAssertThrowsError(try inj.inject(Int.self))
    }
}
