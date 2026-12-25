import XCTest
import IVDI
@testable import IVDIStdlib

private final class Model: ObservableObject {
    @Published var score = 0
    func bump() { score += 1; objectWillChange.send() }
}

private struct Counter: RandomNumberGenerator {
    var n: UInt64 = 0
    mutating func next() -> UInt64 { n &+= 1; return n &* 0x9E3779B97F4A7C15 }
}

/// A game's own clock, to show that `time:` accepts any `TimeSource`.
private final class OwnClock: TimeSource {
    var now = Date(timeIntervalSince1970: 5)
    var monotonic: TimeInterval = 0
}

final class ServicesTests: XCTestCase {
    func testMemoryServicesShareOneManualClockWithTheScheduler() throws {
        let s = try Services.memory()
        let time = try XCTUnwrap(s.clock as? ManualTime)
        let scheduler = try XCTUnwrap(s.scheduler as? ManualScheduler)
        var ran = false
        scheduler.schedule(after: 20) { ran = true }
        scheduler.advance(seconds: 20)
        XCTAssertTrue(ran)
        XCTAssertEqual(time.monotonic, 20, "the scheduler moved the clock the services expose")
        XCTAssertEqual(s.clock.now.timeIntervalSince1970, 1_700_000_020)
    }

    func testMemoryServicesStartWhereAsked() throws {
        let s = try Services.memory(start: Date(timeIntervalSince1970: 42))
        XCTAssertEqual(s.clock.now.timeIntervalSince1970, 42)
    }

    func testSeedAndGeneratorMakeRandomnessReproducible() throws {
        func draw(_ s: Services) -> [Int] { (0..<5).map { _ in s.random.next(in: 0..<100) } }
        XCTAssertEqual(draw(try Services.memory(seed: 3)), draw(try Services.memory(seed: 3)))
        XCTAssertNotEqual(draw(try Services.memory(seed: 3)), draw(try Services.memory(seed: 4)))
        XCTAssertEqual(draw(try Services.memory(generator: Counter())), draw(try Services.memory(generator: Counter())))
    }

    func testStoresAreInMemoryAndIndependentPerServicesValue() throws {
        let a = try Services.memory(), b = try Services.memory()
        try a.files.write(Data("x".utf8), to: "f")
        a.defaults.set(1, forKey: "k")
        a.console.print("hi")
        XCTAssertTrue(a.files.exists("f")); XCTAssertFalse(b.files.exists("f"))
        XCTAssertEqual(a.defaults.integer(forKey: "k"), 1); XCTAssertEqual(b.defaults.integer(forKey: "k"), 0)
        XCTAssertEqual((a.console as? MemoryConsole)?.lines, ["hi"])
    }

    func testAGamesOwnClockReplacesTheDefault() throws {
        let own = OwnClock()
        let config = Config()
        config.install(MemoryStdlib(time: own))
        let injector = try getInjector(config, stage: .production)
        XCTAssertTrue(try injector.inject((any TimeSource).self) as AnyObject === own)
        // Building the injector in the production stage still worked; only asking for the scheduler fails.
        XCTAssertThrowsError(try injector.inject((any Scheduler).self), "no manual scheduler without a ManualTime; bind your own")
        XCTAssertThrowsError(try Services(injector: injector))
    }

    func testAManualTimeSuppliedByTheCallerGetsAMatchingScheduler() throws {
        let time = ManualTime(Date(timeIntervalSince1970: 9))
        let s = try Services.memory(time: time)
        (s.scheduler as? ManualScheduler)?.advance(seconds: 4)
        XCTAssertEqual(time.monotonic, 4)
    }

    func testSystemServicesUseTheRealThings() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ivdi-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let s = try Services.system(directory: dir, defaults: MemoryKeyValueStore())
        XCTAssertTrue(s.clock is SystemTime)
        XCTAssertTrue(s.scheduler is SystemScheduler)
        XCTAssertTrue(s.files is DirectoryFileStore)
        XCTAssertTrue(s.console is StandardConsole)
    }

    func testObservableObjectCompilesEverywhere() {
        let m = Model()
        m.bump()
        XCTAssertEqual(m.score, 1)
    }
}

/// What a game that installs `MemoryStdlib()` and then replaces the clock afterwards sees.
final class OverrideAfterInstallTests: XCTestCase {
    func testReplacingTheClockAfterInstallStillStartsInProduction() throws {
        let config = Config()
        config.install(MemoryStdlib())
        config.register((any TimeSource).self, instance: ManualTime(Date(timeIntervalSince1970: 3)))
        let inj = try getInjector(config, stage: .production)
        XCTAssertEqual(try inj.inject((any TimeSource).self).now.timeIntervalSince1970, 3)
        // The default scheduler follows the replaced clock, because it asks the injector for it lazily.
        let s = try XCTUnwrap(inj.inject((any Scheduler).self) as? ManualScheduler)
        s.advance(seconds: 2)
        XCTAssertEqual(try inj.inject((any TimeSource).self).monotonic, 2)
    }
}
