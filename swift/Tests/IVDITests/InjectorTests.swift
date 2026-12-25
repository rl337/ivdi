import XCTest
@testable import IVDI

final class InjectorTests: XCTestCase {
    func testInject() throws {
        let inj = Injector(bindings: ["Database": "postgres"])
        XCTAssertEqual(try inj.inject("Database"), "postgres")
    }

    func testMissingBinding() {
        let inj = Injector(bindings: [:])
        XCTAssertThrowsError(try inj.inject("Missing")) { error in
            XCTAssertEqual(error as? InjectorError, .noBinding("Missing"))
        }
    }
}
