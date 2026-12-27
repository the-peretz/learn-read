# Hebrew Reading Feasibility — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** להקים ב־Xcode חבילת Swift שמאפשרת לבדוק החלטות קריאה, מעבר בין שלושת המשחקים וניתוח תוצאות הניסוי לפני הרחבת התוכן.

**Architecture:** הליבה מקבלת ראיות מסווגות על ניסיון קריאה שלם. היא מבודדת את בדיקת הקריאה מהפעולות במשחק ומגבילה מעבר לפי ההשלמות שנשמרו. כלי מדידה מקומי משווה החלטות לתיוג אנושי.

**Tech Stack:** Xcode 26.6, Swift 6.3, Swift Package Manager, XCTest, Foundation, macOS על Apple Silicon.

---

## מפת הפיתוח

[האפיון המאושר](../specs/2026-12-21-learn-read-design.md) הוא מקור הדרישות. בתיקייה אין עדיין פרויקט Xcode. אפשר לפתוח את Package.swift ישירות ב־Xcode. שלב א מפורט לביצוע כאן. לכל שלב נוסף תיכתב תוכנית עצמאית לפי תוצאות קודמו.

| שלב | תוצר | תנאי לסיום |
|---|---|---|
| א · הכנת ניסוי | חבילת ReadingCore וכלי מדידה עם קלט מדומה | בדיקות חוזרות ללא מיקרופון, כולל נעילת הסיפור ומדדים |
| ב · ניסוי דיבור מקומי | יישום ReadingLab ב־SwiftUI עם מיקרופון, טקסט מנוקד ומשוב בזמן אמת | דוח מדידות על M2 Pro לפי הנוהל בסוף המסמך |
| ג · מסלול משחק מלא | שני סיפורים עם שלוש משימות שונות בכל אחד, פרופילים, PIN ושמירה | אין קיצור דרך בין המשימות גם בהפעלה מחדש |
| ד · משחק ותוכן | שבעה עולמות, מסע היכרות, חיה, מפה, אלבום, שמע ופרסים | מסלול מלא לפי רמת התחלה, RTL וניקוד תקינים, אין כפל פרסים |
| ה · כלי הורים | דוחות, תרגול מותאם וייבוא מנוקד, רגיל ומתמונה | טיוטה נבדקת לפני פרסום ועובדת ללא רשת |

הצלחה בשלב א אינה ראיה לזיהוי דיבור. אין להשתמש בקלט המדומה לציוני ילדים. חיבור שמע, אחסון קבוע וממשק הורים מחוץ לחבילת הניסוי הראשונה.

## קבצים ופקודות

כל הנתיבים יחסיים לשורש המאגר. לכל קובץ Swift תחת Sources/ReadingCore יש קובץ בדיקה מקביל תחת Tests/ReadingCoreTests. יוצרים את הקבצים בשלבים שלהלן. קטעי Swift מופיעים בסדר בדיקה ואז מימוש, עם נתיב בתחילת כל קטע. מוסיפים לתיקיית העבודה רק קוד, בדיקות ודוגמאות סינתטיות.

- [x] הכנה במסוף zsh בשורש הפרויקט. הפקודה boundedSwift מגבילה את ריצת החזית לשתי דקות. מריצים פקודה אחת בכל פעם. במקרה של חריגה בודקים את התהליך לפני ניסיון נוסף.

```sh
mkdir -p Sources/ReadingCore Sources/ReadingReport Tests/ReadingCoreTests Examples
boundedSwift() { /usr/bin/perl -e 'alarm 120; exec @ARGV' /usr/bin/xcrun swift "$@"; }
```

### Task 1 — יעד החבילה והחלטה על קריאת יחידה

- [x] יוצרים `Package.swift` ו־`.gitignore` עם השורות `.build/`, `.swiftpm/`, `DerivedData/`, `.superpowers/`, `.DS_Store`. אין להוסיף הקלטות למאגר.

```swift
// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "LearnRead",
    platforms: [.macOS(.v14)],
    products: [.library(name: "ReadingCore", targets: ["ReadingCore"])],
    targets: [
        .target(name: "ReadingCore"),
        .testTarget(name: "ReadingCoreTests", dependencies: ["ReadingCore"])
    ]
)
```

- [x] יוצרים קובץ ריק בפקודה `touch Sources/ReadingCore/Reading.swift` וכותבים את הבדיקה.

```swift
// Tests/ReadingCoreTests/ReadingTests.swift
import XCTest
@testable import ReadingCore

final class ReadingTests: XCTestCase {
    func testWholeUnit() {
        XCTAssertEqual(judge(.match, .match), .pass)
        XCTAssertEqual(judge(.match, .unknown), .unsure)
        XCTAssertEqual(judge(.match, .mismatch), .retry)
        XCTAssertEqual(judge(.mismatch, .match), .retry)
        XCTAssertEqual(judge(.unknown, .match), .unsure)
    }
}
```

- [x] מריצים `boundedSwift test -j 2 --filter ReadingTests`. צפויה שגיאת קומפילציה על judge.
- [x] כותבים את הקוד הבא. match במילים פירושו רצף מלא לאחר טיפול בהיסוסים ותיקון עצמי. match בהגייה דורש ראיה אקוסטית עצמאית. תמלול ״ספר״ לבדו מקבל unknown בהגייה.

```swift
// Sources/ReadingCore/Reading.swift
public enum Evidence: Equatable { case match, mismatch, unknown }
public enum Verdict: String, Codable { case pass, retry, unsure }

public func judge(_ words: Evidence, _ sounds: Evidence) -> Verdict {
    if words == .mismatch || sounds == .mismatch { return .retry }
    return words == .match && sounds == .match ? .pass : .unsure
}
```

- [x] מריצים שוב `boundedSwift test -j 2 --filter ReadingTests`. צפוי מעבר של בדיקה אחת.
- [x] שומרים `git add .gitignore Package.swift Sources/ReadingCore/Reading.swift Tests/ReadingCoreTests/ReadingTests.swift && git commit -m "Require complete word and pronunciation evidence"`.

### Task 2 — הכרעה בספק ואישור קריאה

- [x] כותבים בדיקות למכונת מצבים אחת לכל יחידת קריאה. קריאה חוזרת אחרי ספק משתמשת באותו מופע. אחרי עזרה במילה בודדת בודקים שוב את המשפט כולו.

```swift
// Tests/ReadingCoreTests/ReviewTests.swift
import XCTest
@testable import ReadingCore

final class ReviewTests: XCTestCase {
    func testConfirmation() {
        var review = Review()
        review.confirm()
        XCTAssertEqual(review.state, .listening)
        review.read(.unsure)
        XCTAssertEqual(review.state, .listenAgain)
        review.read(.unsure)
        XCTAssertEqual(review.state, .secondModel)
        review.resolve(.pass, conflict: true)
        XCTAssertEqual(review.state, .parent)
        review.confirm()
        XCTAssertEqual(review.state, .accepted)
    }
    func testResolution() {
        for (verdict, expected) in [(Verdict.pass, State.accepted),
                                     (.retry, .listening), (.unsure, .parent)] {
            var r = Review()
            r.read(.unsure)
            r.read(.retry)
            r.read(.unsure)
            XCTAssertEqual(r.state, .listenAgain)
            r.read(.unsure)
            r.resolve(verdict, conflict: false)
            XCTAssertEqual(r.state, expected)
        }
    }
}
```

- [x] מריצים `boundedSwift test -j 2 --filter ReviewTests`. צפויה שגיאה על Review.
- [x] מוסיפים את המימוש. confirm הוא אירוע פנימי שמגיע רק לאחר אימות הורה והאזנה לקריאה שלמה בשלב ג. במעבדה הוא מדומה. אין להפעילו ישירות מכפתור הילד. תקלה טכנית אינה מוזנת כניסיון.

```swift
// Sources/ReadingCore/Review.swift
public enum State: Equatable {
    case listening, listenAgain, secondModel, parent, accepted
}
public struct Review {
    public private(set) var state = State.listening
    public init() {}
    public mutating func read(_ verdict: Verdict) {
        guard state != .accepted && state != .secondModel else { return }
        switch verdict {
        case .pass: state = .accepted
        case .retry: state = .listening
        case .unsure: state = state == .listening ? .listenAgain : .secondModel
        }
    }
    public mutating func resolve(_ verdict: Verdict, conflict: Bool) {
        guard state == .secondModel else { return }
        if conflict || verdict == .unsure { state = .parent }
        else { state = verdict == .pass ? .accepted : .listening }
    }
    public mutating func confirm() {
        if state == .parent { state = .accepted }
    }
}
```

- [x] מריצים `boundedSwift test -j 2 --filter ReviewTests`. שתי בדיקות עוברות.
- [x] שומרים `git add Sources/ReadingCore/Review.swift Tests/ReadingCoreTests/ReviewTests.swift && git commit -m "Route persistent uncertainty to second review"`.

### Task 3 — שלושה משחקי חובה בכל סיפור

- [x] בודקים שתי עלילות ואתחול מחדש. כל מופע Route מייצג פרופיל ועולם אחד. עותק מועמד לשמירה הופך לפעיל רק אחרי הצלחת השמירה.

```swift
// Tests/ReadingCoreTests/RouteTests.swift
import XCTest
import Foundation
@testable import ReadingCore

final class RouteTests: XCTestCase {
    func testThreeDifferentGames() throws {
        var route = Route()
        XCTAssertFalse(route.finish(1, .train, units: true, action: true))
        XCTAssertFalse(route.finish(1, .chest, units: false, action: true))
        XCTAssertFalse(route.finish(1, .chest, units: true, action: false))
        XCTAssertTrue(route.finish(1, .chest, units: true, action: true))
        XCTAssertFalse(route.finish(1, .chest, units: true, action: true))
        XCTAssertFalse(route.finish(2, .chest, units: true, action: true))
        XCTAssertTrue(route.finish(1, .train, units: true, action: true))
        let data = try JSONEncoder().encode(route)
        route = try JSONDecoder().decode(Route.self, from: data)
        XCTAssertFalse(route.finish(2, .chest, units: true, action: true))
        XCTAssertFalse(route.finish(1, .pictures, units: true, action: false))
        let saved = route
        XCTAssertTrue(route.finish(1, .pictures, units: true, action: true))
        XCTAssertEqual(saved.story, 1)
        XCTAssertEqual(route.story, 2)
        XCTAssertEqual(route.next, .chest)
        XCTAssertEqual(Route().story, 1)
    }
}
```

- [x] מריצים `boundedSwift test -j 2 --filter RouteTests`. צפויה שגיאה על Route.
- [x] מממשים סדר קשיח. units פירושו שכל היחידות במשימה הנוכחית אושרו. action הוא אישור של מנוע המשחק לפתיחת התיבה, סידור כל הקרונות או התאמת כל התמונות. בניסוי בודקים רצף ליניארי בלבד. בשלב ג משחזרים את הרצף מהשלמות שמורות ומגבילים את מספר הסיפורים לפי קטלוג העולם.

```swift
// Sources/ReadingCore/Route.swift
public enum Game: String, Codable { case chest, train, pictures }
public struct Route: Codable {
    public private(set) var story = 1
    public private(set) var next = Game.chest
    public init() {}
    public mutating func finish(_ number: Int, _ game: Game,
                                units: Bool, action: Bool) -> Bool {
        guard story == number, game == next, units, action else { return false }
        switch game {
        case .chest: next = .train
        case .train: next = .pictures
        case .pictures:
            story += 1
            next = .chest
        }
        return true
    }
}
```

- [x] מריצים `boundedSwift test -j 2 --filter RouteTests`. בדיקה אחת עוברת.
- [x] שומרים `git add Sources/ReadingCore/Route.swift Tests/ReadingCoreTests/RouteTests.swift && git commit -m "Gate each story on all three distinct games"`.

### Task 4 — מדידת תוצאות על סדרת ניסיונות

- [x] מוסיפים בדיקה לנתונים מסומנים מראש. מחשבים כל מדד בנפרד לכל קבוצת ניסוי. דגימה אחת מייצגת החלטה אחת לפני אישור הורה.

```swift
// Tests/ReadingCoreTests/MetricsTests.swift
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
    }
}
```

- [x] מריצים `boundedSwift test -j 2 --filter MetricsTests`. צפויה שגיאה על Sample.
- [x] יוצרים מדדים עם מונים ומכנים מפורשים. מכנה אפס פירושו שאין דוגמאות. זמן הדגשה חסר נספר בנפרד.

```swift
// Sources/ReadingCore/Metrics.swift
import Foundation

public struct Sample: Codable {
    public let correct: Bool
    public let verdict: Verdict
    public let markMS: Int?
    public let endMS: Int
}

public func report(_ rows: [Sample]) -> String {
    guard !rows.isEmpty else { return "no data" }
    func p95(_ values: [Int]) -> String {
        guard !values.isEmpty else { return "NA" }
        return String(values.sorted()[(95 * values.count - 1) / 100])
    }
    let good = rows.filter { $0.correct }
    let bad = rows.filter { !$0.correct }
    let marks = rows.compactMap { $0.markMS }
    return [
        "n=\(rows.count)",
        "falsePass=\(bad.filter { $0.verdict == .pass }.count)/\(bad.count)",
        "falseRetry=\(good.filter { $0.verdict == .retry }.count)/\(good.count)",
        "auto=\(good.filter { $0.verdict == .pass }.count)/\(good.count)",
        "unsure=\(rows.filter { $0.verdict == .unsure }.count)/\(rows.count)",
        "missing=\(rows.count - marks.count)",
        "mark95=\(p95(marks))",
        "end95=\(p95(rows.map { $0.endMS }))"
    ].joined(separator: " ")
}
```

- [x] מריצים `boundedSwift test -j 2 --filter MetricsTests`. בדיקה אחת עוברת.
- [x] שומרים `git add Sources/ReadingCore/Metrics.swift Tests/ReadingCoreTests/MetricsTests.swift && git commit -m "Measure false decisions, uncertainty and latency"`.

### Task 5 — הפעלה מקומית מתוך Xcode ומהמסוף

- [x] יוצרים קובץ קלט סינתטי `Examples/demo.json`.

```json
[
  {"correct":true,"verdict":"pass","markMS":410,"endMS":630},
  {"correct":false,"verdict":"retry","markMS":520,"endMS":740},
  {"correct":true,"verdict":"unsure","endMS":820}
]
```

- [x] מריצים `boundedSwift run -j 2 ReadingReport < Examples/demo.json`. צפוי כשל כי המוצר עדיין אינו קיים.
- [x] מוסיפים ב־`Package.swift` בתחילת products את `.executable(name: "ReadingReport", targets: ["ReadingReport"]),` ובתחילת targets של החבילה את `.executableTarget(name: "ReadingReport", dependencies: ["ReadingCore"]),`. יוצרים את הקובץ הבא.

```swift
// Sources/ReadingReport/main.swift
import Foundation
import ReadingCore
import Darwin

do {
    let rows = try JSONDecoder().decode([Sample].self,
        from: FileHandle.standardInput.readDataToEndOfFile())
    guard rows.allSatisfy({ $0.endMS >= 0 && ($0.markMS ?? 0) >= 0 })
    else { throw CocoaError(.fileReadCorruptFile) }
    print(report(rows))
} catch {
    FileHandle.standardError.write(Data("Invalid input\n".utf8))
    exit(1)
}
```

- [x] מריצים `boundedSwift run -j 2 ReadingReport < Examples/demo.json`. מצפים לשורה המדויקת הבאה.

```text
n=3 falsePass=0/1 falseRetry=0/2 auto=1/2 unsure=1/3 missing=1 mark95=520 end95=820
```

- [x] מריצים `printf '[]' | .build/debug/ReadingReport` ומצפים ל־no data. מריצים `printf '{}' | .build/debug/ReadingReport` ומצפים ל־Invalid input וקוד יציאה 1.
- [x] מריצים `boundedSwift test -j 2` ומצפים לחמש בדיקות XCTest ללא כשל. בודקים את הסכמות דרך `xcodebuild -list -json -jobs 2` ומריצים `xcodebuild test -scheme LearnRead-Package -destination "platform=macOS,arch=arm64" -parallel-testing-enabled NO -jobs 2` עם אותה מגבלת זמן. להרצה עם קלט משתמשים במסוף, כי הכלי ממתין לסיום הקלט התקני.
- [x] שומרים `git add Package.swift Sources/ReadingReport/main.swift Examples/demo.json && git commit -m "Run the reading report offline from JSON"`.

## פרוטוקול לשלב ב · ניסוי במק לפני השקעה בעולמות

הפרוטוקול מגדיר מה למדוד בתוכנית הבאה. אין להציג את תוצאות demo.json כמדידת מודל. היעדים המספריים להלן הם הצעה לניסוי, ויש לקבע אותם לפני הצצה בקבוצת הבדיקה.

1. יוצרים ב־Xcode יעד macOS בשם ReadingLab המקשר את ReadingCore. מגדירים הרשאת קלט שמע והסבר בעברית. בודקים בנפרד שלילת הרשאה, ניתוק, שתיקה ורעש. לא שולחים תקלות ל־Review. עוצרים קליטה בהשמעה, מרוקנים את מאגר השמע ומבטלים תוצאות ישנות לפי מזהה ניסיון, יחידה ופרופיל.
2. מציגים מימין לשמאל דוגמאות כגון בָּ, דָּג, הַדָּג שָׂחָה בַּיָּם ומקטע בן שני משפטים. בודקים שכל המקפים, הניקוד וגבולות המילים נשמרים. מקליטים לזיכרון זמני עם AVAudioEngine וממירים לקלט הנדרש לפי גרסת המודל. אין לשמור הקלטות, תמלילים או שמות בקובצי המדידה.
3. משווים על אותו קול בזיכרון מעקב Zipformer בלבד למעקב עם בדיקה נוספת ב־Whisper אחרי שני ניסיונות מסופקים. מקבעים בדוח גרסאות, קבצים, רישיון, חומרה והגדרות. משווים רצף מילים מלא תוך התרת תיקון עצמי וחזרה. תוצאות ביניים משמשות להדגשה בלבד. הטקסט הצפוי אינו מוזן כתמליל מוכתב.
4. בוחנים בנפרד מעריך צלילים מקומי שמשווה הגיית יעד לחלופות שגויות על אותו שמע. למשל סֵפֶר לעומת סָפַר. אם אין ראיה שמבחינה ביניהן, מסמנים unknown. גם שני תמלולים זהים אינם מסירים ספק בהגייה. אם אין מעריך מתאים, מדווחים שהניסוי אינו מאפשר מעבר אוטומטי אמין ובוחנים חלופה לפני שלב ג.
5. מתחילים בבדיקת מבוגר. בבדיקה עם ילדים נדרשת הסכמת הורים. מבוגר מסמן את נכונות הקריאה לפני חשיפת החלטת המערכת. מפרידים דוברים בין כיול לבדיקה. מכסים קריאה שוטפת, היסוס, תיקון עצמי, השמטה, החלפה, תוספת, סדר שגוי והגייה שגויה. כאשר התיוג האנושי לא ברור פוסלים את הדוגמה ומדווחים כמה נפסלו.
6. לכל שילוב של רמה, סביבה שקטה או רועשת, ותצורת זיהוי, יוצרים קובץ JSON נפרד מחוץ למאגר לפי מבנה הדוגמה. markMS נמדד מסיום המילה הראשונה לפי סימון הבודק עד סימונה במסך, עם אפס אם כבר הודגשה נכון. endMS נמדד מסוף הדיבור עד ההחלטה, לרבות בדיקה נוספת כשהופעלה. דגימה ללא הדגשה אינה מקבלת זמן אפס. מריצים את ReadingReport על כל קובץ בנפרד.
7. מדווחים על גודל המדגם בכל קבוצה. לצורך סינון ראשוני מציעים לפחות 20 קריאות נכונות ו־20 שגויות בכל קבוצה, אפס אישורי שווא במקרי החובה, לפחות 90% אישור אוטומטי לקריאות נכונות וזמן הדגשה באחוזון 95 עד שנייה עם לפחות 95% כיסוי הדגשה. מתעדים בנפרד דחיות שווא, ספק וזמן החלטה. קבוצה חסרה או כושלת מחייבת בדיקה חוזרת לפני הרחבה. זהו ניסוי היתכנות מוגבל.
8. שומרים רק דוח מסכם ב־`docs/experiments/reading-feasibility.md`. כוללים החלטה מנומקת אם להמשיך, לשנות מודל או לצמצם את סוגי היחידות שניתן להעריך אוטומטית. אין פתיחת משפט על סמך ספק.

## בדיקת קבלה לשלב ג

מפעילים ללא רשת שני פרופילים ושני סיפורים. מתחילים במסע בעקבות האוצר. בלי תיבה פתוחה נשארים במשימה 1 גם אחרי קריאה נכונה. מסיימים אותה, מסדרים את הקרונות וקוראים במשימה 2, סוגרים את היישום וחוזרים לבלשי התמונות. משאירים התאמה אחת שגויה ומוודאים שהסיפור הבא נעול גם בכניסה ישירה. מתקנים ושומרים. רק אז נפתחים הסיפור הבא ופרס אחד. משחזרים כשל שמירה, אישור הורה לקריאה בלבד, אירוע כפול והחלפת פרופיל. מאמתים שאין מעבר, דליפת תוצאה או פרס כפול. חוזרים על הבדיקה בגבול בין עולמות.
