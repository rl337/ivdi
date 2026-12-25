import XCTest
import IVDI
@testable import IVDIStdlib

final class StdlibTests: XCTestCase {
    func testManualTimeMovesOnlyWhenTold() {
        let t = ManualTime(Date(timeIntervalSince1970: 100))
        XCTAssertEqual(t.now.timeIntervalSince1970, 100)
        t.advance(seconds: 5)
        XCTAssertEqual(t.now.timeIntervalSince1970, 105)
    }

    func testSeededRandomRepeats() {
        var a = SeededRandom(seed: 42), b = SeededRandom(seed: 42), c = SeededRandom(seed: 43)
        let xs = (0..<5).map { _ in a.next() }
        XCTAssertEqual(xs, (0..<5).map { _ in b.next() })
        XCTAssertNotEqual(xs, (0..<5).map { _ in c.next() })
    }

    func testMemoryAndDirectoryStoresAgree() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ivdi-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        for store in [MemoryFileStore() as FileStore, try DirectoryFileStore(directory: dir)] {
            XCTAssertNil(try store.read("a"))
            try store.write(Data("x".utf8), to: "a")
            XCTAssertEqual(try store.read("a"), Data("x".utf8))
            try store.write(Data("y".utf8), to: "a")
            XCTAssertEqual(try store.read("a"), Data("y".utf8))
            try store.remove("a"); try store.remove("a")
            XCTAssertNil(try store.read("a"))
        }
    }

    func testDoublesWorkThroughTheInjector() throws {
        let config = Config()
        config.register((any TimeSource).self, scope: .singleton) { _ in ManualTime() }
        let inj = try getInjector(config)
        XCTAssertTrue(try inj.inject((any TimeSource).self) as AnyObject === (inj.inject((any TimeSource).self) as AnyObject))
    }

    // MARK: doc-comment examples, run as tests (docs/DOCUMENTATION.md)

    func testExampleTimeSourceMonotonic() {
        let time = ManualTime(Date(timeIntervalSince1970: 0))
        time.advance(seconds: 90)
        XCTAssertEqual(time.now.timeIntervalSince1970, 90)
        XCTAssertEqual(time.monotonic, 90)
    }

    func testExampleManualTimeWallJumpDoesNotMoveMonotonic() {
        let time = ManualTime(Date(timeIntervalSince1970: 1_000))
        time.advance(seconds: 60)
        time.set(Date(timeIntervalSince1970: 5_000))
        XCTAssertEqual(time.now.timeIntervalSince1970, 5_000)
        XCTAssertEqual(time.monotonic, 60)
        time.advance(seconds: -10)   // wall time may go back; monotonic must not
        XCTAssertEqual(time.monotonic, 60)
    }

    func testSystemTimeMonotonicNeverGoesBack() {
        let t = SystemTime()
        let a = t.monotonic
        XCTAssertGreaterThanOrEqual(t.monotonic, a)
    }

    func testExampleSharedRandom() {
        let a = SharedRandom(SeededRandom(seed: 7)), b = SharedRandom(SeededRandom(seed: 7))
        XCTAssertEqual(a.next(), b.next())
        XCTAssertEqual(a.next(in: 0..<10), b.next(in: 0..<10))
        for _ in 0..<200 {
            let u = a.nextUnit()
            XCTAssertTrue(u >= 0 && u < 1)
            XCTAssertTrue((3..<5).contains(a.next(in: 3..<5)))
        }
    }

    func testRandomSourceHelpersOnTheValueType() {
        var r = SeededRandom(seed: 1)
        XCTAssertTrue((0..<1).contains(r.nextUnit()))
        XCTAssertEqual(r.next(in: 5..<6), 5)
    }

    func testSharedRandomIsOneStreamNotCopies() {
        let shared = SharedRandom(SeededRandom(seed: 9))
        let first = shared.next(), second = shared.next()
        XCTAssertNotEqual(first, second)
        var plain = SeededRandom(seed: 9)
        XCTAssertEqual([first, second], [plain.next(), plain.next()])
    }

    func testExampleMemoryFileStoreListAndExists() throws {
        let store = MemoryFileStore(["levels/1.json": Data("{}".utf8), "save.json": Data()])
        XCTAssertEqual(store.list(prefix: "levels/"), ["levels/1.json"])
        XCTAssertEqual(store.list(prefix: ""), ["levels/1.json", "save.json"])
        XCTAssertTrue(store.exists("save.json"))
        try store.remove("save.json")
        XCTAssertFalse(store.exists("save.json"))
    }

    func testExampleFileStoreProtocol() throws {
        let store: FileStore = MemoryFileStore()
        try store.write(Data("hi".utf8), to: "save.json")
        XCTAssertEqual(try store.read("save.json"), Data("hi".utf8))
        XCTAssertTrue(store.exists("save.json"))
        XCTAssertEqual(store.list(prefix: "save"), ["save.json"])
    }

    func testExampleDirectoryFileStoreNestedNames() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ivdi-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = try DirectoryFileStore(directory: dir)
        try store.write(Data("x".utf8), to: "a/b.txt")
        try store.write(Data("y".utf8), to: "a.txt")
        XCTAssertEqual(store.list(prefix: "a/"), ["a/b.txt"])
        XCTAssertEqual(store.list(prefix: ""), ["a.txt", "a/b.txt"])
        XCTAssertTrue(store.exists("a/b.txt"))
        XCTAssertFalse(store.exists("a"), "a directory is not a stored name")
    }

    func testExampleKeyValueStore() {
        let defaults: KeyValueStore = MemoryKeyValueStore()
        defaults.set(3, forKey: "level")
        defaults.set(true, forKey: "muted")
        XCTAssertEqual(defaults.integer(forKey: "level"), 3)
        XCTAssertTrue(defaults.bool(forKey: "muted"))
        XCTAssertNil(defaults.string(forKey: "name"))
    }

    func testExampleMemoryKeyValueStore() {
        let store = MemoryKeyValueStore(["stars": 12])
        store.set("hello", forKey: "greeting")
        XCTAssertEqual(store.keys, ["greeting", "stars"])
        store.removeObject(forKey: "stars")
        XCTAssertEqual(store.integer(forKey: "stars"), 0)
        store.set(nil, forKey: "greeting")
        XCTAssertEqual(store.keys, [])
        store.set(2.9, forKey: "d"); XCTAssertEqual(store.integer(forKey: "d"), 2)
        store.set(["a"], forKey: "arr"); XCTAssertEqual(store.stringArray(forKey: "arr"), ["a"])
        store.set(Data([1]), forKey: "blob"); XCTAssertEqual(store.data(forKey: "blob"), Data([1]))
    }

    func testUserDefaultsIsAKeyValueStore() {
        let suite = "ivdi-test-\(UUID().uuidString)"
        let store: KeyValueStore = UserDefaults(suiteName: suite)!
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        store.set(5, forKey: "n"); store.set(true, forKey: "b"); store.set("s", forKey: "s")
        XCTAssertEqual(store.integer(forKey: "n"), 5)
        XCTAssertTrue(store.bool(forKey: "b"))
        XCTAssertEqual(store.string(forKey: "s"), "s")
        store.removeObject(forKey: "s")
        XCTAssertNil(store.string(forKey: "s"))
    }

    func testExampleConsole() {
        let console = MemoryConsole()
        console.print("loaded 10 levels")
        XCTAssertEqual(console.lines, ["loaded 10 levels"])
        console.print("a"); console.print("b")
        XCTAssertEqual(console.lines.suffix(2).joined(), "ab")
        console.clear()
        XCTAssertTrue(console.lines.isEmpty)
    }

    func testExampleMemoryStdlibModule() throws {
        let config = Config()
        config.install(MemoryStdlib(seed: 42))
        let injector = try getInjector(config)
        let time = try injector.inject((any TimeSource).self)
        let console = try injector.inject((any Console).self)
        console.print("t=\(time.monotonic)")
        XCTAssertEqual((console as? MemoryConsole)?.lines, ["t=0.0"])
    }

    func testMemoryStdlibSharesOneInstancePerInjectorAndReplaysFromSeed() throws {
        func run() throws -> [UInt64] {
            let config = Config(); config.install(MemoryStdlib(seed: 5))
            let inj = try getInjector(config, stage: .production)
            XCTAssertTrue(try inj.inject((any FileStore).self) as AnyObject === (inj.inject((any FileStore).self) as AnyObject))
            let r = try inj.inject(SharedRandom.self)
            return [r.next(), r.next()]
        }
        XCTAssertEqual(try run(), try run())
    }

    func testOverlayReplacesOneService() throws {
        let base = Config(); base.install(MemoryStdlib())
        let test = base.copy()
        let fixed = ManualTime(Date(timeIntervalSince1970: 99))
        test.register((any TimeSource).self, instance: fixed)
        XCTAssertEqual(try getInjector(test).inject((any TimeSource).self).now.timeIntervalSince1970, 99)
        XCTAssertEqual(try getInjector(base).inject((any TimeSource).self).now.timeIntervalSince1970, 1_700_000_000)
    }

    func testExampleSystemStdlibModule() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ivdi-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let config = Config()
        config.install(SystemStdlib(directory: dir, defaults: MemoryKeyValueStore()))
        let injector = try getInjector(config)
        XCTAssertTrue(try injector.inject((any FileStore).self) is DirectoryFileStore)
        XCTAssertTrue(try injector.inject((any TimeSource).self) is SystemTime)
        XCTAssertTrue(try injector.inject((any Console).self) is StandardConsole)
    }
}
