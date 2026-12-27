import XCTest
@testable import ReadingCore

final class LetterTests: XCTestCase {
    func testHeDoubleYodFromBothRecognizers() {
        for (first,second) in [("היי","היי"),("היי.","הי"),("ה׳","היי")] {
            XCTAssertTrue(LetterEval("הַ",first:first,second:second,sound:"unknown",nameSound:"match").passes([:]))
        }
        XCTAssertTrue(LetterEval("הַ",first:"היי",second:"היי",sound:"unknown",nameSound:"unknown").passes([:]))
        XCTAssertTrue(LetterEval.phrasePasses("הַ",first:"זאת האות היי",second:"זאת האות ה׳",sound:"match"))
        XCTAssertFalse(LetterEval.phrasePasses("הַ",first:"זאת האות היי",second:"זאת האות גימל",sound:"match"))
        XCTAssertFalse(LetterEval("הַ",first:"היי",second:"",sound:"unknown",nameSound:"unknown").passes([:]))
        for wrong in ["היי שלום","בית","הייתי"] {
            XCTAssertFalse(LetterEval("הַ",first:"היי",second:wrong,sound:"match",nameSound:"match").passes([:]))
        }
        XCTAssertFalse(LetterEval("אַ",first:"היי",second:"היי",sound:"match",nameSound:"match").passes([:]))
    }

    func testHeNameAndPatahSound() throws {
        XCTAssertEqual(LetterEval.name("הַ"), "הֵי")
        let phrase = try XCTUnwrap(LetterEval.phrase("הַ"))
        XCTAssertEqual(phrase, "זֹאת הָאוֹת הֵי")
        for spelling in ["הי", "הא"] {
            XCTAssertTrue(LetterEval.matchesPhrase(phrase,spoken:"זאת האות " + spelling))
            XCTAssertTrue(LetterEval("הַ",first:spelling,second:spelling,sound:"unknown",nameSound:"match").passes([:]))
        }
        XCTAssertTrue(LetterEval("הַ",first:"הַ",second:"הַ",sound:"match",nameSound:"unknown").passes([:]))
        XCTAssertFalse(LetterEval("הַ",first:"הִ",second:"הִ",sound:"match",nameSound:"unknown").passes([:]))
    }

    func testEval() {
        let samples: [(String,String,String,String,Bool)] = [
            ("א'","א.","unknown","unknown",true),
            ("אל״ף","א","unknown","unknown",true),
            ("האות אלף","זאת האות א׳","unknown","unknown",true),
            ("אלף","בית","unknown","unknown",false),
            ("אלף","אלף בית","match","match",false),
            ("אלף","","unknown","unknown",false),
            ("א","א","unknown","unknown",false),
            ("אה","אה","unknown","unknown",false),
            ("","א"+String(repeating:"ה",count:200),"match","unknown",true),
            ("","אהההההה","unknown","match",false),
            ("","אהההההה עכשיו","match","match",false),
            ("ב","אהההההה","match","match",false),
            ("","אה","match","unknown",true),
            ("א'","א.","unknown","match",true),
            ("","אלף","unknown","match",true),
            ("","אהה","unknown","unknown",false),
            ("","אי","unknown","unknown",false),
            ("","ב.","match","unknown",false),
            ("א","ב","match","match",false),
            ("","אה עכשיו","match","unknown",false),
            ("","", "match","match",false),
            ("ג","ג","match","unknown",false)
        ]
        for (a,b,s,n,expected) in samples {
            let e = LetterEval("אַ",first:a,second:b,sound:s,nameSound:n)
            XCTAssertEqual(e.passes([:]),expected,"\(a) / \(b)")
        }
        for t in Book.all.filter({$0.world == 0}).flatMap(\.units) {
            XCTAssertNotNil(LetterEval.name(t.text))
        }
        XCTAssertNil(LetterEval.name("סֵפֶר"))
        XCTAssertFalse(LetterEval("אֵ",first:"",second:"אה",sound:"match",nameSound:"unknown").passes([:]))
    }

    func testVerifiedLearningIsScoped() throws {
        let e = LetterEval("אַ",first:"",second:"אה",sound:"near",nameSound:"unknown")
        let key = try XCTUnwrap(e.candidate)
        var feedback = [String:Int]()
        XCTAssertFalse(e.passes(feedback))
        feedback[key] = 1
        XCTAssertFalse(e.passes(feedback))
        feedback[key] = 2
        XCTAssertTrue(e.passes(feedback))
        for other in [
            LetterEval("אַ",first:"ב",second:"אה",sound:"near",nameSound:"unknown"),
            LetterEval("אַ",first:"",second:"אה",sound:"unknown",nameSound:"unknown"),
            LetterEval("בָּ",first:"",second:"ב",sound:"near",nameSound:"unknown"),
            LetterEval("אַ",first:"",second:"א",sound:"near",nameSound:"unknown")
        ] { XCTAssertFalse(other.passes(feedback)) }
        XCTAssertFalse(e.passes([:]))
    }

    func testPhoneticSpellingsAndPunctuation() {
        for (target, word) in [("גֶּ","גה"),("זֶ","זה."),("חָ","חה"),("כֶּ","כה"),
                               ("מַ","מה?"),("צָ","צא"),("רַ","רע"),("סַ","סע")] {
            XCTAssertTrue(LetterEval(target,first:"",second:word,sound:"match",nameSound:"unknown").passes([:]),word)
            XCTAssertFalse(LetterEval(target,first:"",second:word,sound:"unknown",nameSound:"match").passes([:]))
        }
        for (target, word) in [("אַ","אל״ף"),("בָּ","בֵּי״ת"),("פַּ","פה"),("צָ","צדיק"),("גֶּ","גימל")] {
            XCTAssertTrue(LetterEval(target,first:"",second:word,sound:"unknown",nameSound:"match").passes([:]),word)
        }
        XCTAssertTrue(LetterEval("אַ",first:"",second:"\u{202B}א׳.\u{202C}",sound:"match",nameSound:"unknown").passes([:]))
        for phrase in ["אלף בית","א ב","א־ב","אִ","אֵ","אי","אני"] {
            XCTAssertFalse(LetterEval("אַ",first:"",second:phrase,sound:"match",nameSound:"match").passes([:]),phrase)
        }
    }

    func testLearningDoesNotCrossReferenceOrTranscript() throws {
        let e = LetterEval("אַ",first:"א",second:"",sound:"near",nameSound:"unknown")
        let counts = [try XCTUnwrap(e.candidate):2]
        XCTAssertTrue(e.passes(counts))
        XCTAssertFalse(LetterEval("אַ",first:"א",second:"",sound:"unknown",nameSound:"near").passes(counts))
        XCTAssertNil(LetterEval("אַ",first:"א",second:"",sound:"near",nameSound:"near").candidate)
        let ah = LetterEval("אַ",first:"",second:"אה",sound:"near",nameSound:"unknown")
        XCTAssertFalse(LetterEval("אַ",first:"",second:"אהה",sound:"near",nameSound:"unknown").passes([try XCTUnwrap(ah.candidate):2]))
    }

    func testAllLetterPhraseAbbreviationsAndWrongEndings() throws {
        let targets = Book.all.filter { $0.world == 0 }.flatMap(\.units).map(\.text)
        XCTAssertEqual(targets.count,22)
        for target in targets {
            let prompt = try XCTUnwrap(LetterEval.phrase(target))
            for other in targets {
                let letter = try XCTUnwrap(Alignment.words(other).first)
                let heard = "\u{202B}זאת האות " + letter + "׳.\u{202C}"
                XCTAssertEqual(LetterEval.matchesPhrase(prompt,spoken:heard),target == other)
                XCTAssertEqual(LetterEval.phrasePasses(target,first:prompt,second:heard,sound:"match"),target == other)
            }
        }
        XCTAssertTrue(LetterEval.phrasePasses("גֶּ",first:"זאת האות ג'",second:"זאת האות גימ״ל",sound:"match"))
        XCTAssertFalse(LetterEval.matchesPhrase("גימל",spoken:"ג"))
        XCTAssertTrue(Alignment.full("הַדָּג שָׂחָה","\u{202B}הדג שחה.\u{202C}"))
    }

    func testRetryNeedsBothRecognizersAndTheWholePhrase() {
        XCTAssertTrue(LetterEval.phrasePasses("דָּ",first:"זאת האות דלת",second:"זאת האות דלת.",sound:"match"))
        XCTAssertTrue(LetterEval.phrasePasses("רַ",first:"זאת האות ר׳",second:"זאת האות רש",sound:"match"))
        for second in ["זאת האות גימל", "זאת האות", "דלת", "זאת האות דלת ובית", ""] {
            XCTAssertFalse(LetterEval.phrasePasses("דָּ",first:"זאת האות דלת",second:second,sound:"match"))
        }
        XCTAssertFalse(LetterEval.phrasePasses("דָּ",first:"זאת האות דלת",second:"זאת האות דלת",sound:"unknown"))
        XCTAssertFalse(LetterEval.phrasePasses("דָּ",first:"זאת האות דה",second:"זאת האות דה",sound:"match"))
    }
}
