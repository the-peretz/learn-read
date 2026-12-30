import ReadingCore
import XCTest

final class ReviewTests: XCTestCase {
    func testConfirmation() {
        var review = Review()
        XCTAssertEqual(review.state, .listening)
        review.confirm()
        review.resolve(.pass, conflict: false)
        XCTAssertEqual(review.state, .listening)

        review.read(.unsure)
        XCTAssertEqual(review.state, .listenAgain)
        review.confirm()
        review.resolve(.retry, conflict: false)
        XCTAssertEqual(review.state, .listenAgain)
        review.read(.retry)
        XCTAssertEqual(review.state, .listening)

        review.read(.unsure)
        XCTAssertEqual(review.state, .listenAgain)
        review.read(.unsure)
        XCTAssertEqual(review.state, .secondModel)
        review.confirm()
        review.read(.pass)
        review.read(.retry)
        XCTAssertEqual(review.state, .secondModel)

        review.resolve(.unsure, conflict: false)
        XCTAssertEqual(review.state, .parent)
        review.resolve(.pass, conflict: false)
        XCTAssertEqual(review.state, .parent)
        var retry = review
        retry.read(.retry)
        XCTAssertEqual(retry.state, .listening)
        retry.read(.pass)
        XCTAssertEqual(retry.state, .accepted)

        review.confirm()
        XCTAssertEqual(review.state, .accepted)
        review.read(.retry)
        review.read(.unsure)
        review.resolve(.retry, conflict: false)
        XCTAssertEqual(review.state, .accepted)
    }

    func testResolution() {
        var pending = Review()
        pending.read(.unsure)
        var reread = pending
        reread.read(.pass)
        XCTAssertEqual(reread.state, .accepted)
        pending.read(.unsure)

        let outcomes: [(Verdict, ReviewState)] = [
            (.pass, .accepted), (.retry, .listening), (.unsure, .parent)
        ]
        for (verdict, expected) in outcomes {
            var resolved = pending
            resolved.resolve(verdict, conflict: false)
            XCTAssertEqual(resolved.state, expected)

            var conflicting = pending
            conflicting.resolve(verdict, conflict: true)
            XCTAssertEqual(conflicting.state, .parent)
        }
    }

    func testRepeatedAgreedMistakeAsksParent() {
        var review = Review()
        review.assess("דָּג",first:"גג",second:nil,comparable:true)
        review.assess("דָּג",first:"גג",second:"גג",comparable:true)
        XCTAssertEqual(review.state, .listening)
        XCTAssertEqual(review.mistakes, 1)
        review.assess("דָּג",first:"גג",second:nil,comparable:true)
        review.assess("דָּג",first:"גג",second:"גג",comparable:true)
        XCTAssertEqual(review.state, .parent)
        XCTAssertEqual(review.mistakes, 2)
        review.assess("דָּג",first:"גג",second:"גג",comparable:true)
        XCTAssertEqual(review.state, .parent)
        review.confirm()
        XCTAssertEqual(review.state, .accepted)
    }
}
