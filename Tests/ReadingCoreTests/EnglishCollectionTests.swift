import XCTest
@testable import ReadingCore

final class EnglishCollectionTests: XCTestCase {
    func testMilestonesRequireAllLetterSkillsAndSurviveLapse() {
        var history = Set(EnglishCatalog.words.prefix(1000).map { EnglishTarget($0.id,.meaning) })
        for letter in EnglishCatalog.letters {
            for skill in [EnglishSkill.uppercase,.lowercase,.sound] { history.insert(.init(letter.id,skill)) }
        }
        var collection = EnglishCollection()
        collection.unlock(history, worlds:["animals"])
        XCTAssertTrue(collection.letters.isEmpty)
        XCTAssertFalse(collection.owns(.fish))
        XCTAssertFalse(collection.feed())
        XCTAssertTrue(collection.place(.coral))
        XCTAssertFalse(collection.place(.turtle))
        for letter in EnglishCatalog.letters { history.insert(.init(letter.id,.name)) }
        collection.unlock(history, worlds:["animals"])
        XCTAssertTrue(collection.feed())
        XCTAssertEqual(collection.letters.count,26)
        XCTAssertEqual(collection.gifts.count,EnglishGift.allCases.count)
        collection.unlock([], worlds:[])
        XCTAssertTrue(collection.owns(.crown))
        XCTAssertEqual(collection.stamps,["animals"])
        XCTAssertEqual(collection.decorations,[.coral])
    }

    func testIdleCapSplitsAtLocalMidnight() throws {
        var p = EnglishProgress()
        var calendar = Calendar(identifier:.gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT:7200))
        let midnight = calendar.startOfDay(for:Date())
        p.recordPractice(from:midnight.addingTimeInterval(-20),to:midnight.addingTimeInterval(300),calendar:calendar)
        let days = p.report(now:midnight,calendar:calendar).days
        XCTAssertEqual(days.first { $0.date == midnight.addingTimeInterval(-86400) }?.seconds,20)
        XCTAssertEqual(days.first { $0.date == midnight }?.seconds,25)
    }

    func testReportAndSettings() throws {
        var p = EnglishProgress()
        p.settings.difficulty = .advanced
        p.settings.guidance = .english
        XCTAssertTrue(p.apply(.skipWarmup,at:p.checkpoint))
        XCTAssertEqual(p.plan(.listen,seed:0).level,3)
        XCTAssertEqual(p.guidanceLevel(.meaning),3)
        let now = Date()
        for action in [EnglishAction.help,.visual,.answer("correct"),.answer("wrong")] {
            XCTAssertTrue(p.apply(.start(.init(.detective)),at:p.checkpoint))
            let step = p.checkpoint
            if case .answer(let value) = action {
                let index = try XCTUnwrap(step.prompt.choices.firstIndex { ($0 == step.prompt.answer) == (value == "correct") })
                XCTAssertTrue(p.apply(.choose(index),at:step))
            } else {
                XCTAssertTrue(p.apply(action,at:step))
                XCTAssertTrue(p.apply(.choose(0),at:p.checkpoint))
            }
        }
        p.recordPractice(from:now.addingTimeInterval(-25),to:now)
        p.recordPractice(from:now.addingTimeInterval(-3600),to:now)
        let report = p.report(now:now)
        XCTAssertEqual(report.correct,1)
        XCTAssertEqual(report.attempts,2)
        XCTAssertEqual(report.days.count,14)
        XCTAssertEqual(report.days.reduce(0) { $0 + $1.seconds },70,accuracy:0.01)
        XCTAssertEqual(report.confusions.count,1)
        let copy = try JSONDecoder().decode(EnglishProgress.self,from:JSONEncoder().encode(p))
        XCTAssertEqual(copy.settings,p.settings)
    }
}
