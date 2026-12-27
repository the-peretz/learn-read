import ReadingCore
import XCTest

final class ReadingTests: XCTestCase {
    func testWholeUnit() {
        XCTAssertEqual(judge(.match, .match), .pass)
        XCTAssertEqual(judge(.match, .unknown), .unsure)
        XCTAssertEqual(judge(.match, .mismatch), .retry)
        XCTAssertEqual(judge(.mismatch, .match), .retry)
        XCTAssertEqual(judge(.mismatch, .unknown), .retry)
        XCTAssertEqual(judge(.mismatch, .mismatch), .retry)
        XCTAssertEqual(judge(.unknown, .match), .unsure)
        XCTAssertEqual(judge(.unknown, .unknown), .unsure)
        XCTAssertEqual(judge(.unknown, .mismatch), .retry)
    }
}
