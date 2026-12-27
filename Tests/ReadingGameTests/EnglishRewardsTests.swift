import XCTest
import ReadingCore
@testable import ReadingGame

@MainActor final class EnglishRewardsTests: XCTestCase {
    func testPracticeStopsAtBackgroundExitAndCompletion() throws {
        let library = Library(memory:true)
        let child = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey())
        XCTAssertTrue(library.save([child]))
        XCTAssertTrue(library.openEnglish())
        let start = Calendar.current.startOfDay(for:Date()).addingTimeInterval(3600)
        func at(_ seconds: Double) -> Date { start.addingTimeInterval(seconds) }
        func elapsed() -> Double {
            library.child.english!.report(now:start).days.reduce(0) { $0 + $1.seconds }
        }
        library.practiceActive(true,now:start)
        library.practiceActive(false,now:at(10))
        XCTAssertEqual(elapsed(),0)
        XCTAssertTrue(library.updateEnglish(child.id,.skipWarmup,at:library.child.english!.checkpoint,now:at(12)))
        library.practiceActive(true,now:at(15))
        library.practiceActive(false,now:at(30))
        library.practiceActive(false,now:at(41))
        XCTAssertEqual(elapsed(),15)
        library.practiceActive(true,now:at(500))
        XCTAssertTrue(library.updateEnglish(child.id,.help,at:library.child.english!.checkpoint,now:at(512)))
        library.practiceActive(false,now:at(612))
        XCTAssertEqual(elapsed(),15 + 12 + 45)
        library.practiceActive(true,now:at(800))
        let step = library.child.english!.checkpoint
        XCTAssertTrue(library.updateEnglish(child.id,.answer(step.prompt.answer),at:step,now:at(803)))
        library.practiceActive(false,now:at(823))
        XCTAssertEqual(elapsed(),15 + 12 + 45 + 3)
        XCTAssertTrue(library.child.log.isEmpty)
    }

    func testAtomicRewardsAndSharedTreat() throws {
        let library = Library(memory:true)
        var child = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey())
        let today = Date()
        child.awardTreat(now:today)
        XCTAssertTrue(library.save([child]))
        XCTAssertTrue(library.openEnglish())
        XCTAssertTrue(library.updateEnglish(child.id,.skipWarmup,at:library.child.english!.checkpoint))
        let sample = try XCTUnwrap(library.child.english?.checkpoint)
        XCTAssertTrue(library.updateEnglish(child.id,.help,at:sample))
        let step = try XCTUnwrap(library.child.english?.checkpoint)
        library.children[0].font = .infinity
        XCTAssertFalse(library.updateEnglish(child.id,.answer(step.prompt.answer),at:step))
        XCTAssertEqual(library.child.points,0)
        XCTAssertTrue(library.child.stickers.isEmpty)
        library.children[0].font = 54
        XCTAssertTrue(library.updateEnglish(child.id,.answer(step.prompt.answer),at:step,now:today))
        XCTAssertFalse(library.updateEnglish(child.id,.answer(step.prompt.answer),at:step))
        XCTAssertEqual(library.child.points,1)
        XCTAssertEqual(library.child.treats,1)
        let tomorrow = today.addingTimeInterval(90000)
        XCTAssertTrue(library.updateEnglish(child.id,.start(.init(.listen)),at:library.child.english!.checkpoint))
        let play = library.child.english!.checkpoint
        let answer = try XCTUnwrap(play.prompt.choices.firstIndex(of:play.prompt.answer))
        XCTAssertTrue(library.updateEnglish(child.id,.choose(answer),at:play,now:tomorrow))
        library.change { $0.awardTreat(now:tomorrow) }
        XCTAssertEqual(library.child.treats,2)
        XCTAssertEqual(library.child.stickers.count,1)
        XCTAssertEqual(library.child.points,1)
        XCTAssertEqual(library.child.score(.english(.listen)),10)
        XCTAssertTrue(library.child.log.isEmpty)
    }

    func testBackfillAndSpeech() throws {
        let library = Library(memory:true)
        var child = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey())
        var p = EnglishProgress()
        let now = Date()
        for day in [0,0,1] {
            p.begin(EnglishCatalog.practice[0])
            XCTAssertTrue(p.apply(.answer("dog"),at:p.checkpoint,now:now.addingTimeInterval(Double(day)*90000)))
        }
        for _ in 0..<2 {
            p.begin(EnglishCatalog.practice[0])
            XCTAssertTrue(p.apply(.answer("cat"),at:p.checkpoint))
        }
        XCTAssertEqual(p.items[.init("dog",.meaning)]?.mastered,false)
        child.english = p
        XCTAssertTrue(library.save([child]))
        library.children[0].font = .infinity
        XCTAssertFalse(library.openEnglish())
        XCTAssertTrue(library.child.stickers.isEmpty)
        library.children[0].font = 54
        XCTAssertTrue(library.openEnglish())
        XCTAssertTrue(library.openEnglish())
        XCTAssertEqual(library.child.stickers.count,1)
        XCTAssertEqual(library.child.points,0)
        XCTAssertEqual(library.child.treats,0)
        XCTAssertEqual(library.child.rewards,[EnglishGift.backpack.id])
        XCTAssertTrue(library.updateEnglish(child.id,.start(.init(.repeatAfterMe)),at:p.checkpoint))
        let step = library.child.english!.checkpoint
        let attempt = EnglishAction.voiced(UUID())
        XCTAssertFalse(library.updateEnglish(child.id,attempt,at:step))
        library.change { $0.english?.settings.captureEnabled = true }
        XCTAssertTrue(library.updateEnglish(child.id,attempt,at:step,now:now))
        XCTAssertFalse(library.updateEnglish(child.id,attempt,at:library.child.english!.checkpoint,now:now))
        XCTAssertTrue(library.updateEnglish(child.id,.voiced(UUID()),at:library.child.english!.checkpoint,now:now))
        XCTAssertEqual(library.child.english?.report(now:now).days.reduce(0) { $0 + $1.voiced },2)
        XCTAssertEqual(library.child.points,0)
        let next = now.addingTimeInterval(90000)
        XCTAssertTrue(library.updateEnglish(child.id,.voiced(UUID()),at:library.child.english!.checkpoint,now:next))
        XCTAssertEqual(library.child.points,0)
        library.change { $0.rewards += [EnglishGift.crown.id,"🎩"] }
        XCTAssertEqual(Standing.table(library.children).first?.score,10)
    }
}
