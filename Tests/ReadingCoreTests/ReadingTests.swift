import Foundation
import ReadingCore
import XCTest

final class ReadingTests: XCTestCase {
    func testWholeUnit() {
        XCTAssertEqual(judge(.match, .match), .pass)
        XCTAssertEqual(judge(.match, .unknown), .unsure)
        XCTAssertEqual(judge(.match, .mismatch), .retry)
        XCTAssertEqual(judge(.mismatch, .match), .retry)
        XCTAssertEqual(judge(.mismatch, .unknown), .retry)
        XCTAssertEqual(judge(.mismatch, .mismatch), .retry)
        XCTAssertEqual(judge(.unknown, .match), .unsure)
        XCTAssertEqual(judge(.unknown, .unknown), .unsure)
        XCTAssertEqual(judge(.unknown, .mismatch), .retry)
    }

    // Only what the points decide: a letter ש without a dot may be read either way.
    func testNarrationPhonemesFollowSinAndShinDots() throws {
        let table = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../tools/noa.tsv").standardized
        let rows = try String(contentsOf: table, encoding: .utf8).split(whereSeparator: \.isNewline)
        XCTAssertFalse(rows.isEmpty)
        for (index, row) in rows.enumerated() {
            let columns = row.split(separator: "\t")
            XCTAssertEqual(columns.count, 2, "row \(index + 1)")
            let words = columns[0].split { $0 == " " || $0 == "\u{05BE}" }
            let sounds = columns[1].split(separator: " ")
            XCTAssertEqual(words.count, sounds.count, "row \(index + 1)")
            for (word, sound) in zip(words, sounds) {
                var shin = 0, sin = 0, bare = 0
                for letter in String(word).decomposedStringWithCanonicalMapping {
                    let marks = letter.unicodeScalars
                    switch marks.first {
                    case "ש":
                        if marks.contains("\u{05C1}") { shin += 1 }
                        else if marks.contains("\u{05C2}") { sin += 1 }
                        else { bare += 1 }
                    case "ס", "צ", "ץ": sin += 1 // also voiced with "s" ("ts" for tsadi)
                    default: break
                    }
                }
                let sh = sound.filter { $0 == "ʃ" }.count, s = sound.filter { $0 == "s" }.count
                XCTAssertTrue((shin...shin + bare).contains(sh) && (sin...sin + bare).contains(s),
                              "row \(index + 1): \(word) is voiced \(sound)")
            }
        }
    }
}
