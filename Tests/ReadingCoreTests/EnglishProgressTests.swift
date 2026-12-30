import XCTest
@testable import ReadingCore

final class EnglishProgressTests: XCTestCase {
    let dog = EnglishCatalog.practice.first { $0.answer == "dog" }!
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }
    func play(_ progress: inout EnglishProgress, day: Int, choice: String = "dog") {
        let date = now.addingTimeInterval(Double(day * 86400))
        progress.begin(dog)
        XCTAssertTrue(progress.apply(.answer(choice), at: progress.checkpoint, now: date, calendar: calendar))
    }

    func testFirstAnswerAndResume() throws {
        var p = EnglishProgress()
        p.begin(dog)
        let boundary = p.checkpoint
        XCTAssertTrue(p.apply(.answer("cat"), at: boundary, now: now))
        XCTAssertFalse(p.apply(.answer("dog"), at: boundary, now: now))
        p = try JSONDecoder().decode(EnglishProgress.self, from: JSONEncoder().encode(p))
        XCTAssertTrue(p.apply(.answer("dog"), at: p.checkpoint, now: now))
        XCTAssertEqual(p.items[dog.target]?.confusions["cat"], 1)
        XCTAssertEqual(p.items[dog.target]?.successes, 0)
        XCTAssertTrue(p.completedWorldIDs.contains(dog.world))
        XCTAssertFalse(p.apply(.answer("dog"), at: p.checkpoint, now: now))
    }

    func testMasteryReviewAndRecovery() {
        var p = EnglishProgress()
        let start = calendar.ordinality(of: .day, in: .era, for: now)!
        for (index, interval) in [1,3,7,14,14].enumerated() {
            let day = index < 3 ? 0 : 1
            play(&p, day: day)
            XCTAssertEqual(p.items[dog.target]?.dueDay, start + day + interval)
            XCTAssertEqual(p.items[dog.target]?.mastered, day > 0)
        }
        XCTAssertEqual(p.daily.count, 2)
        play(&p, day: 2, choice: "cat")
        XCTAssertEqual(p.items[dog.target]?.mastered, true)
        XCTAssertEqual(p.items[dog.target]?.dueDay, start + 2)
        play(&p, day: 2, choice: "cat")
        XCTAssertEqual(p.items[dog.target]?.mastered, false)
        XCTAssertTrue(p.everMasteredIDs.contains(dog.target))
        play(&p, day: 3)
        play(&p, day: 3)
        XCTAssertEqual(p.items[dog.target]?.mastered, false)
        play(&p, day: 4)
        XCTAssertEqual(p.items[dog.target]?.mastered, true)
    }

    func testUnpicturedWordsLeaveTheReviewList() throws {
        var p = EnglishProgress()
        for day in [0,0,0,1] { play(&p,day:day) }
        // A round can no longer teach "path", so rename the mastered word as an older save would hold it.
        let saved = String(decoding:try JSONEncoder().encode(p),as:UTF8.self)
            .replacingOccurrences(of:#""dog""#,with:#""path""#)
        p = try JSONDecoder().decode(EnglishProgress.self,from:Data(saved.utf8))
        XCTAssertTrue(p.everMasteredIDs.contains(.init("path",.meaning)))
        let cat = EnglishCatalog.practice[1]
        for day in [0,0,0,1] {
            p.begin(cat)
            XCTAssertTrue(p.apply(.answer(cat.answer),at:p.checkpoint,
                                  now:now.addingTimeInterval(Double(day * 86400)),calendar:calendar))
        }
        XCTAssertEqual(p.report(now:now.addingTimeInterval(30 * 86400),calendar:calendar).due,[cat.target])
    }

    func testSavedUnpicturedWordIsNeverAGameFocus() {
        var p = EnglishProgress()
        p.begin(EnglishPrompt(target:.init("path",.meaning),world:"forest",cue:"path",hint:"",
                              answer:"path",choices:["path"]))
        for game in [EnglishGame.memory,.spell,.pairs,.suitcase,.monkey,.catchObjects,.repeatAfterMe,.missing] {
            let plan = p.plan(game,world:"forest",seed:3)
            XCTAssertNil(plan.focus,"\(game)")
            XCTAssertFalse(plan.familiar.contains("path"),"\(game)")
        }
    }

    func testNeutralAndAssistedEvents() {
        var p = EnglishProgress()
        p.begin(dog)
        let before = p.items
        _ = p.apply(.memoryMiss, at: p.checkpoint)
        XCTAssertEqual(before, p.items)
        XCTAssertTrue(p.apply(.visual, at: p.checkpoint))
        XCTAssertTrue(p.apply(.answer("dog"), at: p.checkpoint))
        XCTAssertEqual(before, p.items)
        XCTAssertTrue(p.completedWorldIDs.isEmpty)
        p.begin(dog)
        XCTAssertTrue(p.apply(.help, at: p.checkpoint))
        XCTAssertTrue(p.apply(.answer("dog"), at: p.checkpoint))
        XCTAssertEqual(p.items[dog.target]?.assisted, 1)
        XCTAssertEqual(p.items[dog.target]?.successes, 0)
    }

    func testVisualSuggestionsReachAllUnseenPicturesWithoutListeningCredit() {
        var p = EnglishProgress()
        XCTAssertTrue(p.apply(.skipWarmup, at: p.checkpoint))
        for _ in 0..<2 {
            var seen = Set<EnglishTarget>()
            for _ in EnglishCatalog.practice {
                let prompt = p.checkpoint.prompt
                seen.insert(prompt.target)
                XCTAssertTrue(p.apply(.visual, at: p.checkpoint))
                XCTAssertTrue(p.apply(.answer(prompt.answer), at: p.checkpoint))
                XCTAssertTrue(p.apply(.next, at: p.checkpoint))
            }
            XCTAssertEqual(seen, Set(EnglishCatalog.practice.map(\.target)))
        }
        XCTAssertTrue(p.daily.isEmpty)
        XCTAssertTrue(p.completedWorldIDs.isEmpty)
        XCTAssertTrue(p.items.values.allSatisfy { $0.successes == 0 && $0.dueDay == nil })
    }

    func testPlacement() {
        var p = EnglishProgress()
        for prompt in EnglishCatalog.warmup {
            XCTAssertEqual(p.checkpoint.prompt, prompt)
            XCTAssertTrue(p.apply(.answer(prompt.answer), at: p.checkpoint))
            XCTAssertTrue(p.apply(.next, at: p.checkpoint))
        }
        XCTAssertFalse(p.checkpoint.placement)
        XCTAssertTrue(p.completedWorldIDs.isEmpty)
        XCTAssertTrue(p.daily.isEmpty)
        XCTAssertEqual(p.support[.meaning], 1)
        XCTAssertTrue(p.items.values.allSatisfy { $0.successes == 0 })
        var skipped = EnglishProgress()
        XCTAssertTrue(skipped.apply(.skipWarmup, at: skipped.checkpoint))
        XCTAssertFalse(skipped.checkpoint.placement)
        XCTAssertTrue(skipped.support.isEmpty)
    }
}
