import XCTest
@testable import ReadingCore

final class HebrewArcadeTests: XCTestCase {
    func testEveryBoardCanFinish() {
        XCTAssertEqual(HebrewMiniGame.allCases.count, 9)
        for game in HebrewMiniGame.allCases {
            for hard in [true, false] {
                for i in 0..<game.count {
                    var board = HebrewBoard(game, index:i, hard:hard)
                    XCTAssertFalse(board.complete)
                    XCTAssertFalse(board.pick(-1))
                    XCTAssertFalse(board.pick(board.tiles.count))
                    if let wrong = board.tiles.indices.first(where: { !board.fits($0) }) {
                        XCTAssertFalse(board.pick(wrong))
                        XCTAssertTrue(board.selected.isEmpty)
                    }
                    for _ in board.tiles.indices where !board.complete {
                        guard let n = board.tiles.indices.first(where:board.fits) else {
                            return XCTFail("Stalled \(game) \(i)")
                        }
                        XCTAssertTrue(board.pick(n))
                        XCTAssertFalse(board.pick(n))
                    }
                    XCTAssertTrue(board.complete)
                    XCTAssertFalse(board.pick(0))
                }
            }
        }
    }

    func testLetterCoverageAndWords() {
        let letters = Set("אבגדהוזחטיכלמנסעפצקרשת".map(String.init))
        let names = HebrewMiniGame.names
        XCTAssertEqual(Set((0..<names.count).map { HebrewBoard(names,index:$0).answer[0] }), letters)
        XCTAssertEqual(Set((0..<5).map { HebrewBoard(.finals,index:$0).answer[0] }), Set(["ך","ם","ן","ף","ץ"]))
        for i in 0..<HebrewMiniGame.spell.count {
            let board = HebrewBoard(.spell,index:i)
            XCTAssertEqual(board.answer.joined(),board.solution)
            XCTAssertEqual(board.answer.first?.unicodeScalars.first,HebrewBoard(.initial,index:i).answer.first?.unicodeScalars.first)
            XCTAssertTrue(board.answer.allSatisfy { $0.count == 1 })
            XCTAssertNotEqual(board.tiles.map(\.key), board.answer)
        }
    }

    func testHiddenPairsAndRetry() throws {
        var board = HebrewBoard(.pairs,index:0)
        XCTAssertTrue(board.pick(0))
        let wrong = try XCTUnwrap(board.tiles.indices.first { board.tiles[$0].key != board.tiles[0].key })
        XCTAssertFalse(board.pick(wrong))
        XCTAssertEqual(board.mismatch, [0,wrong])
        XCTAssertTrue(board.selected.isEmpty)
        XCTAssertTrue(board.pick(wrong))
        XCTAssertTrue(board.mismatch.isEmpty)
        XCTAssertEqual(board.selected,[wrong])
    }
}
