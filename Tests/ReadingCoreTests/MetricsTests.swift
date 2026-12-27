import XCTest
@testable import ReadingCore

final class MetricsTests: XCTestCase {
    func testCounts() {
        let rows = [
            Sample(correct: true, verdict: .pass, markMS: 200, endMS: 400),
            Sample(correct: true, verdict: .unsure, markMS: nil, endMS: 600),
            Sample(correct: false, verdict: .pass, markMS: 700, endMS: 900),
            Sample(correct: true, verdict: .retry, markMS: 300, endMS: 500)
        ]
        XCTAssertEqual(report(rows),
            "n=4 falsePass=1/1 falseRetry=1/3 auto=1/3 unsure=1/4 missing=1 mark95=700 end95=900")
        XCTAssertEqual(report([]), "no data")

        let missing = Sample(correct: false, verdict: .retry, markMS: nil, endMS: 100)
        XCTAssertEqual(report([missing]),
            "n=1 falsePass=0/1 falseRetry=0/0 auto=0/0 unsure=0/1 missing=1 mark95=NA end95=100")

        let descending = (1...20).reversed().map {
            Sample(correct: true, verdict: .pass, markMS: $0, endMS: $0 + 20)
        }
        XCTAssertEqual(report(descending),
            "n=20 falsePass=0/0 falseRetry=0/20 auto=20/20 unsure=0/20 missing=0 mark95=19 end95=39")
    }
}
