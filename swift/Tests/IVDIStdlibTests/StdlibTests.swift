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
}
