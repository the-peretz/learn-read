import XCTest
@testable import ReadingCore

final class EnglishCatalogTests: XCTestCase {
    func testFoundation() {
        XCTAssertEqual(Set(EnglishCatalog.worlds).count, 24)
        XCTAssertEqual(EnglishCatalog.warmup.map(\.answer), ["d","dog","dog-ball"])
        XCTAssertTrue(Set(["dog","cat","sun","ball","mother","father"]).isSubset(of: EnglishCatalog.words.map(\.id)))
        for word in EnglishCatalog.words {
            XCTAssertFalse(word.hebrew.isEmpty)
            XCTAssertFalse(word.picture.isEmpty)
        }
        for prompt in EnglishCatalog.warmup + EnglishCatalog.practice {
            XCTAssertEqual(Set(prompt.choices).count, prompt.choices.count)
            XCTAssertTrue(prompt.choices.contains(prompt.answer))
            XCTAssertTrue(prompt.choices.allSatisfy { !EnglishCatalog.picture($0).isEmpty })
        }
    }

    func testWorldsAndDictionary() {
        let words = EnglishCatalog.words
        XCTAssertEqual(EnglishCatalog.worldIDs.count, 24)
        XCTAssertEqual(Set(EnglishCatalog.worldIDs), Set(words.map(\.world)))
        XCTAssertGreaterThanOrEqual(words.count, 1000)
        XCTAssertEqual(Set(words.map(\.id)).count, words.count)
        XCTAssertTrue(EnglishCatalog.word("dog")?.patternIDs.contains("hear-animal") == true)
        let alphabet = Set(EnglishCatalog.letters.map(\.id))
        for word in words {
            XCTAssertTrue((1...6).contains(word.difficulty))
            XCTAssertTrue(Set(word.letterIDs).isSubset(of: alphabet))
            XCTAssertFalse(word.pronunciation.isEmpty)
            XCTAssertEqual(word.id, word.id.lowercased())
            XCTAssertTrue(word.hebrew.contains { ("א"..."ת").contains($0) }, word.id)
            XCTAssertEqual(EnglishCatalog.word(word.id)?.picture, word.picture)
        }
        XCTAssertEqual(EnglishCatalog.practice.map(\.answer), ["dog","cat","sun","ball"])
    }

    func testAlphabet() {
        let letters = EnglishCatalog.letters
        XCTAssertEqual(letters.map(\.id).joined(), "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        XCTAssertEqual(Set(letters.map(\.name)).count, 26)
        for letter in letters {
            XCTAssertEqual(letter.lowercase, letter.id.lowercased())
            XCTAssertFalse(letter.name.isEmpty)
            XCTAssertFalse(letter.examples.isEmpty)
            XCTAssertEqual(Set(letter.sounds).count, letter.examples.count)
            XCTAssertEqual(letter.sounds.count, letter.examples.count)
            for example in letter.examples {
                XCTAssertTrue(example.contains(letter.lowercase))
                XCTAssertNotNil(EnglishCatalog.word(example), example)
            }
        }
        XCTAssertEqual(letters[0].name,"A") // "ay" can be spoken like "eye".
        XCTAssertEqual(letters[2].examples, ["cat","city"])
    }

    func testSentenceChoices() {
        let patterns = EnglishCatalog.patterns
        XCTAssertGreaterThanOrEqual(patterns.count, 150)
        XCTAssertEqual(Set(patterns.map(\.world)), Set(EnglishCatalog.worldIDs))
        XCTAssertEqual(Set(patterns.map(\.id)).count, patterns.count)
        XCTAssertEqual(Set(patterns.map(\.structure)).count, patterns.count)
        for frame in patterns {
            XCTAssertFalse(frame.english.isEmpty, frame.id)
            XCTAssertFalse(frame.english.contains("_"), frame.id)
            XCTAssertTrue(frame.choices.allSatisfy { EnglishCatalog.word($0) != nil }, frame.id)
            XCTAssertFalse(frame.hebrew.isEmpty, frame.id)
            XCTAssertTrue(frame.choices.contains(frame.answer), frame.id)
            XCTAssertEqual(frame.choices.count, 3, frame.id)
            XCTAssertEqual(Set(frame.choices).count, 3, frame.id)
            let pictures = frame.choices.map(EnglishCatalog.picture)
            XCTAssertFalse(pictures.contains(""), frame.id)
            XCTAssertEqual(Set(pictures).count, 3, frame.id)
            XCTAssertEqual(frame.prompt.target, EnglishTarget(frame.id, .sentence))
        }
    }
}

extension EnglishCatalogTests {
    func testMeaningAlternativesExcludeEquivalentCues() throws {
        for (id, other) in [("home","house"),("start","begin"),("ball","soccer"),("child","boy"),
                            ("hat","cap"),("bird","eagle"),("sun","son"),("see","sea"),
                            ("right","write"),("flower","flour"),("red","read"),
                            ("fruit","apple"),("food","bread"),("animal","dog"),
                            ("chef","apron"),("chef","bake"),("teacher","class"),("wizard","witch"),("doctor","nurse"),
                            ("confused","frown"),("hand","skin"),("hand","touch"),("month","year"),("month","week"),
                            ("month","calendar"),("person","father"),("newspaper","news"),("mechanic","engineer"),
                            ("computer","screen"),("tree","forest"),("fish","aquarium"),("ball","bounce"),
                            ("planet","earth"),("medal","winner"),("car","drive"),("book","lesson"),("money","cash"),
                            ("money","coin"),("face","cheek"),("night","midnight"),("golf","practice"),("ship","ferry"),
                            ("luggage","suitcase"),("building","house"),("season","summer"),("dessert","cake"),
                            ("woman","queen"),("man","king"),("adult","grandmother"),("tool","hammer")] {
            let word = try XCTUnwrap(EnglishCatalog.word(id))
            let round = EnglishPlan(.listen,world:word.world,focus:id,familiar:[other]).exercise
            XCTAssertFalse(round.tiles.contains { $0.key == other }, "\(id) and \(other)")
            XCTAssertEqual(round.solution,[id])
            XCTAssertTrue(EnglishCatalog.confusable[other]?.contains(id) == true,"\(other) and \(id)")
        }
        // Two rounds that used to offer a second right answer.
        for (world,focus,level,seed,rival) in [("school","teacher",3,4,"class"),("city","doctor",0,11,"nurse")] {
            let round = EnglishPlan(.listen,world:world,focus:focus,level:level,seed:seed).exercise
            XCTAssertEqual(round.solution,[focus])
            XCTAssertFalse(round.tiles.contains { $0.key == rival },"\(focus) and \(rival)")
        }
    }

    func testPictureBoardsFillAtEveryLevel() {
        for word in EnglishCatalog.words where word.isPictured {
            for seed in [0,4,11] {
                for level in 0...4 {
                    let round = EnglishPlan(.listen,world:word.world,focus:word.id,level:level,seed:seed).exercise
                    XCTAssertEqual(round.tiles.count,min(2 + level,5),word.id)
                }
                XCTAssertEqual(EnglishPlan(.hidden,world:word.world,focus:word.id,seed:seed).exercise.tiles.count,12,word.id)
            }
        }
    }

    func testStoryPicturesAndDirections() {
        for seed in 0..<3 {
            let story = EnglishPlan(.stories,seed:seed).exercise
            XCTAssertEqual(Set(story.tiles.map(\.face)).count,3)
        }
        for (seed, hint) in ["על הכיסא","מתחת לכיסא","ליד הכיסא"].enumerated() {
            XCTAssertEqual(EnglishPlan(.place,seed:seed).exercise.hint,"הניחו את הכדור " + hint)
        }
    }

    func testFoodArticlesAndSpelling() {
        for (id,phrase) in [("egg","an egg"),("apple","an apple"),("pear","a pear"),("milk","some milk")] {
            XCTAssertEqual(EnglishPlan(.monster,focus:id).exercise.cue,"Feed me! I want \(phrase).")
        }
        for game in [EnglishGame.spell,.missing] {
            let round = EnglishPlan(game,world:"toys",focus:"yo-yo",seed:2).exercise
            XCTAssertFalse(round.tiles.contains { $0.key == "-" })
        }
    }
}

extension EnglishCatalogTests {
    func testReviewedSensesAndPictures() {
        XCTAssertEqual(EnglishCatalog.word("child")?.hebrew,"ילד או ילדה")
        XCTAssertEqual(EnglishCatalog.word("silver")?.hebrew,"כסף (מתכת)")
        XCTAssertEqual(EnglishCatalog.word("borrow")?.hebrew,"לקחת בהשאלה")
        XCTAssertEqual(EnglishCatalog.word("below")?.hebrew,"מתחת ל־")
        XCTAssertNotEqual(EnglishCatalog.picture("swing"),EnglishCatalog.picture("slide"))
        XCTAssertNotEqual(EnglishCatalog.picture("shovel"),EnglishCatalog.picture("bucket"))
        XCTAssertEqual(EnglishCatalog.patterns.first { $0.id == "in-tree" }?.hebrew,"סנאי גר על העץ הזה.")
        XCTAssertEqual(EnglishCatalog.patterns.first { $0.id == "need-for" }?.hebrew,"מה צריך לשיעור אומנות? צבע שעווה.")
    }

    func testReplacedPicturesAreUniqueAndExcludeTheirParts() throws {
        for (id,picture) in [("driver","🧑🚗"),("captain","🧑‍✈️🚢"),("starfish","🌊⭐"),("waiter","🤵🍽️")] {
            let word = try XCTUnwrap(EnglishCatalog.word(id))
            XCTAssertEqual(word.picture,picture)
            XCTAssertEqual(EnglishCatalog.words.filter { $0.pictureKey == word.pictureKey }.map(\.id),[id])
        }
        for (id,part) in [("driver","car"),("captain","ship"),("captain","pilot"),("starfish","star"),
                          ("starfish","sea"),("waiter","suit"),("waiter","plate"),
                          ("garage","car"),("garage","house"),("seahorse","sea"),("seahorse","horse")] {
            XCTAssertTrue(EnglishCatalog.confusable[id]?.contains(part) == true,"\(id) and \(part)")
        }
    }

    func testWordsWithoutAFittingPictureStayOutOfPictureGames() {
        let hidden = EnglishCatalog.unpictured
        XCTAssertTrue(hidden.allSatisfy { EnglishCatalog.word($0) != nil })
        XCTAssertTrue(EnglishCatalog.patterns.allSatisfy { hidden.isDisjoint(with:$0.choices) })
        for id in hidden {
            let word = EnglishCatalog.word(id)!
            for game in [EnglishGame.listen,.hidden,.memory,.spell,.missing,.suitcase,.repeatAfterMe] {
                for seed in 0..<12 {
                    let round = EnglishPlan(game,world:word.world,focus:id,level:4,seed:seed,familiar:Array(hidden)).exercise
                    XCTAssertTrue(hidden.isDisjoint(with:round.tiles.map(\.key) + [round.target.id]),"\(game) \(id)")
                }
            }
        }
        var progress = EnglishProgress()
        XCTAssertTrue(progress.apply(.skipWarmup,at:progress.checkpoint))
        XCTAssertFalse(progress.apply(.study("back",1),at:progress.checkpoint))
    }

    func testAllVocabularyBoardsHaveDistinctChoicesAndOneAnswer() {
        for word in EnglishCatalog.words where word.isPictured {
            let round = EnglishPlan(.hidden,world:word.world,focus:word.id,level:4,seed:9).exercise
            XCTAssertEqual(round.tiles.count,12,word.id)
            XCTAssertEqual(round.tiles.filter { $0.key == word.id }.count,1,word.id)
            XCTAssertEqual(Set(round.tiles.compactMap { EnglishCatalog.word($0.key)?.hebrew }).count,12,word.id)
        }
    }
}

extension EnglishCatalogTests {
    func testStaleSelectionsDoNotBlockResume() throws {
        func resume(_ plan: EnglishPlan, _ indices: [Int]) throws -> EnglishSession {
            var saved = try XCTUnwrap(JSONSerialization.jsonObject(with:JSONEncoder().encode(EnglishSession(plan))) as? [String:Any])
            saved["selected"] = indices
            saved["mistakes"] = 2
            return try JSONDecoder().decode(EnglishSession.self,from:JSONSerialization.data(withJSONObject:saved))
        }
        let plan = EnglishPlan(.suitcase,world:"family",focus:"child")
        let round = plan.exercise
        let second = try XCTUnwrap(round.tiles.firstIndex { $0.key == round.solution[1] })
        let session = try resume(plan,[second])
        XCTAssertTrue(session.selected.isEmpty)
        XCTAssertEqual(session.mistakes,2)
        XCTAssertNotNil(session.nextTile)
        let pairs = EnglishPlan(.memory,world:"family",focus:"child")
        let tiles = pairs.exercise.tiles
        let unrelated = try XCTUnwrap(tiles.firstIndex { $0.key != tiles[0].key })
        XCTAssertTrue(try resume(pairs,[0,unrelated]).selected.isEmpty)
        XCTAssertEqual(try resume(pairs,[0]).selected,[0])
    }
}
