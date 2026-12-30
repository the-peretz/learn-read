import ReadingCore
import XCTest

/// Recognizers write everyday spelling, which adds letters that pointed text leaves out.
final class SpellingTests: XCTestCase {
    // Reviewed word by word: bare lesson word to everyday spelling. Others are unchanged.
    private let everyday = [
        "אדם":"אדום", "ואדם":"ואדום", "האדם":"האדום", "כתם":"כתום", "זהב":"זהוב",
        "כחל":"כחול", "אטי":"איטי", "קפוד":"קיפוד", "הקפוד":"הקיפוד", "ארכה":"ארוכה",
        "צהב":"צהוב", "ציץ":"צייץ", "ברוז":"ברווז", "הברוז":"הברווז", "לברוז":"לברווז",
        "חפש":"חיפש", "לקנוח":"לקינוח", "בכורת":"בכוורת", "עינים":"עיניים", "העינים":"העיניים",
        "כפים":"כפיים", "בשמים":"בשמיים", "השמים":"השמיים", "שבשמים":"שבשמיים", "משקפים":"משקפיים",
        "כנפים":"כנפיים", "נעלים":"נעליים", "הנעלים":"הנעליים", "רגלים":"רגליים", "המגפים":"המגפיים",
        "המספרים":"המספריים", "שנים":"שיניים", "הגרבים":"הגרביים", "בגרבים":"בגרביים", "לרוחה":"לרווחה",
        "הצות":"הצוות", "העגן":"העוגן", "עגן":"עוגן", "מלאנו":"מילאנו", "לקרא":"לקרוא",
        "היתה":"הייתה", "קף":"קוף", "התישב":"התיישב", "אתו":"איתו", "תכי":"תוכי",
        "התכי":"התוכי", "ירק":"ירוק", "קבל":"קיבל", "ומאשר":"ומאושר", "אפר":"אפור",
        "הכל":"הכול", "נתז":"ניתז", "נתזו":"ניתזו", "טפות":"טיפות", "טפה":"טיפה",
        "באויר":"באוויר", "אויר":"אוויר", "בץ":"בוץ", "לוה":"ליווה", "רחפה":"ריחפה",
        "אלמג":"אלמוג", "האלמג":"האלמוג", "מחיך":"מחייך", "המחיך":"המחייך", "כלם":"כולם",
        "תף":"תוף", "התף":"התוף", "תפף":"תיפף", "צפור":"ציפור", "אתם":"איתם",
        "מציצת":"מצייצת", "הדב":"הדוב", "לרקד":"לרקוד", "כתמים":"כתומים", "עמק":"עמוק",
        "אבד":"איבד", "אפלו":"אפילו", "מקפל":"מקופל", "צירה":"ציירה", "הורד":"הוורד",
        "שלם":"שילם", "עגה":"עוגה", "השלחן":"השולחן", "קבלו":"קיבלו", "חכתה":"חיכתה",
        "החיט":"החייט", "משלש":"משולש", "זהבה":"זהובה", "כשהכנור":"כשהכינור", "הכנור":"הכינור",
        "נגן":"ניגן", "השגור":"השיגור", "לשגור":"לשיגור", "אזן":"אוזן", "המלוי":"המילוי",
        "עגבניה":"עגבנייה", "אדמה":"אדומה", "ועגלה":"ועגולה", "נסה":"ניסה", "לתפס":"לתפוס",
        "בסלם":"בסולם", "גלתה":"גילתה", "חכה":"חיכה", "בגאוה":"בגאווה", "נקדת":"נקודת",
        "אלמת":"אלומת", "בגנה":"בגינה", "הגנה":"הגינה", "וגנה":"וגינה", "הטיס":"הטייס",
        "חיזר":"חייזר", "החיזר":"החייזר", "ציר":"צייר", "מגש":"מוגש", "לקק":"ליקק",
        "בניר":"בנייר", "ניר":"נייר", "בקר":"בוקר", "בבקר":"בבוקר", "הבקר":"הבוקר",
        "צלמה":"צילמה", "ורדים":"ורודים", "נקדה":"נקודה", "כחלה":"כחולה", "חממו":"חיממו",
        "להמס":"להימס", "דבדבן":"דובדבן", "בחרף":"בחורף", "דבון":"דובון", "הדבון":"הדובון",
        "לחבוק":"לחיבוק", "חבוק":"חיבוק", "מרב":"מרוב", "ארך":"ארוך", "גלה":"גילה",
        "ששי":"שישי", "פזר":"פיזר", "העטוש":"העיטוש", "גלו":"גילו", "השניה":"השנייה",
        "לכתה":"לכיתה", "לשרט":"לשרוט", "עגל":"עגול", "זכרון":"זיכרון", "הזכרון":"הזיכרון",
        "בעפרון":"בעיפרון", "עפרון":"עיפרון", "לעפרון":"לעיפרון", "וחבק":"וחיבק", "בספריה":"בספרייה",
        "דוקא":"דווקא", "מלה":"מילה", "פרות":"פירות", "עכשו":"עכשיו"
    ]
    // Pointed words whose bare letters stand for more than one word.
    private let homographs = [
        "זָהָב":"זהב", "מִלְּאָה":"מילאה", "חֹד":"חוד",
        "לִנְשֹׁף":"לנשוף", "מְכֻסֶּה":"מכוסה"
    ]
    // Everyday spelling adds a yod here that no vowel point of the word stands for.
    private let beyondPoints: Set = ["פרות", "עכשו"]

    private func bare(_ word: String) -> String { Alignment.words(word).joined() }

    func testEveryBookWordInEverydaySpelling() {
        let texts = Book.all.indices.flatMap { index in
            [Game.chest,.train,.pictures].flatMap { Book.mission(index,$0).units.map(\.text) }
        }
        XCTAssertGreaterThan(texts.count, 500)
        for text in texts {
            let words = text.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation }).map(String.init)
            for word in words {
                let spoken = homographs[word] ?? everyday[bare(word)] ?? bare(word)
                XCTAssertTrue(Alignment.full(word,bare(word)), word)
                XCTAssertEqual(Alignment.full(word,spoken), !beyondPoints.contains(bare(word)), "\(word) \(spoken)")
            }
        }
    }

    func testOnlyTheLessonPointsAllowExtraLetters() {
        XCTAssertTrue(Alignment.full("בָּלוֹן אָדֹם","בלון אדום"))
        XCTAssertTrue(Alignment.full("הַכֶּלֶב הַקָּטָן רָץ בַּגִּנָּה","הכלב הקטן רץ בגינה"))
        XCTAssertEqual(Alignment.prefix("בָּלוֹן אָדֹם","בלון אדום"),2)
        XCTAssertFalse(Alignment.full("אָדָם","אדום"))
        XCTAssertFalse(Alignment.full("אדם","אדום"))
        XCTAssertFalse(Alignment.full("אדום","אדם"))
        XCTAssertFalse(Alignment.full("בגנה","בגינה"))
        XCTAssertFalse(Alignment.full("אָדֹם","אדוום"))
        XCTAssertFalse(Alignment.full("אָדֹם","אוםד"))
        XCTAssertFalse(Alignment.full("וֶרֶד","וורד"))
        XCTAssertFalse(Alignment.full("בּוֹ","בוו"))
        XCTAssertFalse(Alignment.full("קוּם","קווּם"))
        // A dotted sin may be written samekh in a word that also gains a letter.
        XCTAssertTrue(Alignment.full("לִשְׂרֹט","לסרוט"))
        XCTAssertFalse(Alignment.full("לִשְׂרֹט","לשרוק"))
    }
}
