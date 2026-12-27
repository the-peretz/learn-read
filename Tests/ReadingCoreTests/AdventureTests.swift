import XCTest
@testable import ReadingCore

final class AdventureTests: XCTestCase {
    func testQualityIsSeparateFromReading() {
        for value in InputCheck.allCases {
            let flag = value == .ok ? "yes" : "no"
            XCTAssertEqual(InputCheck(["voice":flag,"quality":value.rawValue]),value)
            XCTAssertEqual(value.instruction.isEmpty,value == .ok)
        }
        XCTAssertEqual(InputCheck(["voice":"yes","quality":"noise"]),.invalid)
        XCTAssertEqual(InputCheck(["voice":"no","quality":"ok"]),.invalid)
        XCTAssertEqual(InputCheck([:]),.invalid)
    }

    func testBoundedPauseLearning() {
        XCTAssertEqual(ReadingPace.limit(previous:nil,retrying:false),175)
        XCTAssertEqual(ReadingPace.limit(previous:nil,retrying:true),225)
        let learned = ReadingPace.updated(previous:nil,observed:162)
        XCTAssertEqual(learned,212)
        XCTAssertEqual(ReadingPace.updated(previous:learned,observed:35),207)
        XCTAssertEqual(ReadingPace.limit(previous:260,retrying:true),275)
        XCTAssertEqual(ReadingPace.updated(previous:999,observed:990),275)
    }

    func testFallbackRequiresMissingPrimaryAndSound() {
        for (first,second,match,expected) in [("","דג",true,true),("","דג",false,false),
                                            ("גג","דג",true,false),("","גג",true,false)] {
            var r = Review()
            r.assess("דָּג",first:first,second:second,comparable:match)
            XCTAssertEqual(r.state == .accepted,expected)
        }
        var sensitive = Review()
        sensitive.assess("סֵפֶר",first:"",second:"ספר",comparable:true)
        XCTAssertNotEqual(sensitive.state,.accepted)
    }

    func testSinRequiresLeftDotAndCompleteReading() {
        let prompt = "הַדָּג שָׂחָה בַּיָּם."
        XCTAssertTrue(Alignment.full(prompt,"הדג סחה בים"))
        XCTAssertTrue(Alignment.full(prompt,"הדג שחה בים"))
        XCTAssertFalse(Alignment.full("שָׁם","סם"))
        XCTAssertFalse(Alignment.full("שם","סם"))
        XCTAssertFalse(Alignment.full(prompt,"הדג סחה"))
        XCTAssertFalse(Alignment.full(prompt,"הדג קפץ בים"))
        var r = Review()
        r.assess(prompt,first:"הדג סחה בים",second:nil,comparable:false)
        XCTAssertNotEqual(r.state,.accepted)
        r.assess(prompt,first:"הדג סחה בים",second:"הדג שחה בים",comparable:true)
        XCTAssertEqual(r.state,.accepted)
    }

    func testHetHomophoneNeedsAcousticEvidence() {
        for evidence in ["match","unknown"] {
            XCTAssertEqual(LetterEval("חָ",first:"חטא",second:"ח.",sound:"match",nameSound:evidence).passes([:]),evidence == "match")
            XCTAssertEqual(LetterEval.phrasePasses("חָ",first:"זאת האות חטא",second:"זאת האות חטא",sound:evidence),evidence == "match")
        }
        XCTAssertFalse(LetterEval("טָ",first:"חטא",second:"ח.",sound:"match",nameSound:"match").passes([:]))
    }

    func testContent() {
        XCTAssertEqual(Set(Book.all.map(\.name)).count,50)
        XCTAssertEqual(Set(Book.all.map(\.world)), Set(0..<7))
        for story in Book.all {
            XCTAssertFalse(story.units.isEmpty)
            XCTAssertTrue(story.units.allSatisfy { !$0.text.isEmpty && !$0.icon.isEmpty })
        }
    }
    func testUniqueMissionsAndCompleteSentences() {
        var titles = Set<String>()
        for (index,story) in Book.all.enumerated() {
            let tasks = [Game.chest,.train,.pictures].map { Book.mission(index,$0) }
            for task in tasks {
                XCTAssertTrue(titles.insert(Alignment.words(task.name).joined(separator:" ")).inserted,task.name)
                XCTAssertEqual(task.units.map(\.icon),story.units.map(\.icon))
                XCTAssertEqual(task.world,story.world)
            }
            XCTAssertEqual(tasks[0].units,story.units)
            for i in story.units.indices {
                let texts = tasks.map { $0.units[i].text }
                XCTAssertEqual(Set(texts.map(Alignment.words)).count,3,"\(texts)")
                for text in texts.dropFirst() {
                    XCTAssertGreaterThanOrEqual(Alignment.words(text).count,2,text)
                    XCTAssertTrue(text.unicodeScalars.contains { (0x5B0...0x5BB).contains($0.value) },text)
                }
                XCTAssertTrue(texts[2].last?.isPunctuation == true)
            }
        }
        XCTAssertEqual(titles.count,150)
    }

    func testMissingWordAcrossAllTrains() throws {
        for story in Book.all.indices {
            let tale = Book.mission(story,.train)
            for i in tale.units.indices {
                let puzzle = MissingWord(tale,position:i,pieces:[])
                if i.isMultiple(of:2) {
                    XCTAssertNil(puzzle)
                    continue
                }
                let round = try XCTUnwrap(puzzle)
                XCTAssertEqual(Set(round.options.map(Alignment.words)).count,3)
                XCTAssertEqual(round.options.filter(round.accepts).count,1)
                XCTAssertFalse(Alignment.words(round.clue).contains(Alignment.words(round.answer)[0]))
                XCTAssertTrue(round.clue.contains("___"))
                XCTAssertNil(MissingWord(tale,position:i,pieces:[0]))
                var journey = Journey(story:story,game:.train)
                XCTAssertFalse(journey.complete(story,.train,read:false,solved:true,count:tale.units.count))
            }
        }
    }

    func testSequence() throws {
        var p = Journey()
        XCTAssertFalse(p.complete(1, .chest, read: true, solved: true, count: 2))
        XCTAssertFalse(p.complete(0, .chest, read: true, solved: false, count: 2))
        for game in [Game.chest,.train,.pictures] {
            XCTAssertFalse(p.complete(0, game, read: false, solved: true, count: 2))
            for unit in 0..<2 {
                XCTAssertEqual(p.unit,unit)
                XCTAssertEqual(p.story,0)
                XCTAssertTrue(p.complete(0, game, read: true, solved: true, count: 2))
                p = try JSONDecoder().decode(Journey.self,from: JSONEncoder().encode(p))
            }
        }
        XCTAssertEqual(p.story,1)
        XCTAssertEqual(p.game,.chest)
    }
    func testAlignment() {
        let text = "הַדָּג שָׂחָה בַּיָּם."
        XCTAssertEqual(Alignment.prefix(text,"הדג הדג שחה בים"),3)
        XCTAssertEqual(Alignment.prefix(text,"הדג קפץ שחה בים"),1)
        XCTAssertFalse(Alignment.full(text,"הדג בים"))
        XCTAssertFalse(Alignment.full(text,"הדג שחה בים עכשיו"))
        XCTAssertFalse(Alignment.full(text,"הדג שוחה בים"))
        XCTAssertTrue(Alignment.full(text,"הדג שחה בים"))
    }
    func testNoFalseApproval() {
        XCTAssertFalse(Alignment.full("הכלב רץ","הכלב לא רץ"))
        var r = Review()
        r.assess("סֵפֶר", first:"ספר", second:nil, comparable:true)
        r.assess("סֵפֶר", first:"ספר", second:"ספר", comparable:true)
        XCTAssertEqual(r.state,.parent)
        var conflict = Review()
        conflict.assess("דָּג",first:"",second:nil,comparable:false)
        conflict.assess("דָּג",first:"דג",second:"גג",comparable:true)
        XCTAssertEqual(conflict.state,.parent)
        conflict.assess("דָּג",first:"דג",second:"דג",comparable:true)
        XCTAssertEqual(conflict.state,.accepted)
        var correction = Review()
        let utterance = "הכלב הגדול הקטן רץ בגינה"
        correction.assess("הכלב הקטן רץ בגינה",first:utterance,second:nil,comparable:true)
        correction.assess("הכלב הקטן רץ בגינה",first:utterance,second:utterance,comparable:true)
        XCTAssertEqual(correction.state,.parent)
        var reject = Review()
        reject.assess("דָּג",first:"גג",second:nil,comparable:true)
        reject.assess("דָּג",first:"גג",second:"גג",comparable:true)
        XCTAssertEqual(reject.state,.listening)
    }
}
