import XCTest
@testable import ReadingCore

final class EnglishGameTests: XCTestCase {
    func testInvalidStoredPlanFailsBeforeGeneratingAnExercise() throws {
        let plan = EnglishPlan(.listen,focus:"dog",level:4,seed:999_999,familiar:["dog"])
        let encoded = try JSONEncoder().encode(plan)
        XCTAssertEqual(try JSONDecoder().decode(EnglishPlan.self,from:encoded),plan)
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with:encoded) as? [String:Any])
        let invalid: [(String,Any)] = [
            ("world","unknown"), ("seed",-1), ("seed",1_000_000), ("level",-1), ("level",5)
        ]
        for (key,value) in invalid {
            var changed = fields
            changed[key] = value
            let data = try JSONSerialization.data(withJSONObject:changed)
            XCTAssertThrowsError(try JSONDecoder().decode(EnglishPlan.self,from:data),key) { error in
                guard case DecodingError.dataCorrupted = error else { return XCTFail("\(error)") }
            }
        }
    }

    private func start(_ game: EnglishGame, focus: String? = nil, level: Int = 1) -> EnglishProgress {
        var p = EnglishProgress()
        XCTAssertTrue(p.apply(.skipWarmup, at: p.checkpoint))
        XCTAssertTrue(p.apply(.start(EnglishPlan(game, focus: focus, level: level, seed: 29)), at: p.checkpoint))
        return p
    }

    func testEveryGameHasAPlayableOfflineRound() throws {
        XCTAssertEqual(EnglishGame.main.count, 15)
        XCTAssertEqual(EnglishGame.arcade.count, 22)
        for game in EnglishGame.allCases {
            var p = start(game)
            let initial = p.checkpoint
            var taps = 0
            while !p.checkpoint.complete && taps < 32 {
                let state = try XCTUnwrap(p.checkpoint.session)
                let round = state.exercise
                XCTAssertFalse(round.cue.isEmpty)
                XCTAssertFalse(round.hint.isEmpty)
                XCTAssertFalse(round.tiles.contains { $0.face.isEmpty || $0.voice.isEmpty }, game.rawValue)
                let answer = try XCTUnwrap(state.nextTile, game.rawValue)
                XCTAssertTrue(p.apply(.choose(answer), at: p.checkpoint), game.rawValue)
                taps += 1
            }
            XCTAssertTrue(p.checkpoint.complete, game.rawValue)
            XCTAssertFalse(p.apply(.choose(0), at: initial))
            XCTAssertFalse(p.apply(.choose(0), at: p.checkpoint))
            if game == .repeatAfterMe {
                XCTAssertNil(p.lastCompletion)
            } else {
                XCTAssertEqual(p.lastCompletion?.round, initial.round)
                XCTAssertTrue(p.completedWorldIDs.contains(try XCTUnwrap(p.lastCompletion?.world)))
            }
        }
    }

    func testMissingLetterReturnsToItsSlotAfterSuccess() throws {
        var progress = start(.missing, focus: "mouse")
        let session = try XCTUnwrap(progress.checkpoint.session)
        XCTAssertTrue(session.letterScene(preview:false).contains("＿"))
        let tile = try XCTUnwrap(session.nextTile)
        XCTAssertTrue(progress.apply(.choose(tile), at: progress.checkpoint))
        XCTAssertTrue(progress.checkpoint.complete)
        let finished = try XCTUnwrap(progress.checkpoint.session)
        XCTAssertTrue(finished.letterScene(preview:false).hasSuffix("MOUSE"))
    }

    func testDisappearingLetterReappearsAfterSuccess() throws {
        var progress = start(.disappearing)
        let session = try XCTUnwrap(progress.checkpoint.session)
        let preview = session.letterScene(preview:true)
        XCTAssertFalse(preview.contains("＿"))
        XCTAssertTrue(session.letterScene(preview:false).contains("＿"))
        let tile = try XCTUnwrap(session.nextTile)
        XCTAssertTrue(progress.apply(.choose(tile), at: progress.checkpoint))
        XCTAssertEqual(progress.checkpoint.session?.letterScene(preview:false), preview)
    }

    func testLetterGamesPrintTheLetterAndSpeakItsName() {
        for letter in EnglishCatalog.letters {
            for game in [EnglishGame.bubbles,.crocodile] {
                let session = EnglishSession(EnglishPlan(game,focus:letter.id))
                XCTAssertEqual(session.printedCue,letter.id)
                XCTAssertTrue(session.exercise.cue.contains(letter.name))
            }
        }
        let listen = EnglishSession(EnglishPlan(.listen,focus:"dog"))
        XCTAssertEqual(listen.printedCue,listen.exercise.cue)
    }

    func testRocketSceneProvidesOnlyTheAnchorBeforeTheLiveSequence() {
        for (focus, anchor) in [("A","🚀"), ("H","G"), ("Z","U")] {
            let round = EnglishPlan(.rocket, focus: focus, level: 4).exercise
            XCTAssertEqual(round.scene, anchor)
            XCTAssertTrue(round.solution.contains(focus))
        }
    }

    func testEveryActivityCanRecoverFromAMissAndResumeWithHelp() throws {
        for game in EnglishGame.allCases {
            var progress = start(game, level: 4)
            let initial = try XCTUnwrap(progress.checkpoint.session)
            let round = initial.exercise
            if round.mode == .pairs {
                XCTAssertTrue(progress.apply(.choose(0), at: progress.checkpoint))
            }
            let answer = try XCTUnwrap(progress.checkpoint.session?.nextTile)
            if let wrong = round.tiles.firstIndex(where: { $0.key != round.tiles[answer].key }) {
                XCTAssertTrue(progress.apply(.choose(wrong), at: progress.checkpoint), game.rawValue)
                XCTAssertEqual(progress.checkpoint.session?.mistakes, 1, game.rawValue)
                XCTAssertFalse(progress.checkpoint.complete, game.rawValue)
            }
            if !progress.checkpoint.helped {
                XCTAssertTrue(progress.apply(.help, at: progress.checkpoint))
            }
            let snapshot = try JSONEncoder().encode(progress)
            let resumed = try JSONDecoder().decode(EnglishProgress.self, from: snapshot)
            XCTAssertEqual(progress.checkpoint, resumed.checkpoint, game.rawValue)
            progress = resumed
            for _ in 0..<32 where !progress.checkpoint.complete {
                let tile = try XCTUnwrap(progress.checkpoint.session?.nextTile, game.rawValue)
                XCTAssertTrue(progress.apply(.choose(tile), at: progress.checkpoint))
            }
            XCTAssertTrue(progress.checkpoint.complete, game.rawValue)
            XCTAssertEqual(progress.checkpoint.first, resumed.checkpoint.first, game.rawValue)
            XCTAssertFalse(progress.apply(.choose(answer), at: resumed.checkpoint))
        }
    }

    func testCatalogIsReachableAndUnambiguous() {
        for word in EnglishCatalog.words where word.isPictured {
            let round = EnglishPlan(.listen, world: word.world, focus: word.id).exercise
            XCTAssertEqual(round.target, EnglishTarget(word.id,.meaning))
            XCTAssertEqual(Set(round.tiles.map(\.face)).count, round.tiles.count)
            XCTAssertGreaterThanOrEqual(round.tiles.count, 2)
        }
        for pattern in EnglishCatalog.patterns {
            let round = EnglishPlan(.detective, world: pattern.world, focus: pattern.id).exercise
            XCTAssertEqual(round.target, EnglishTarget(pattern.id,.sentence))
            XCTAssertEqual(Set(round.tiles.map(\.face)).count, round.tiles.count)
        }
        for letter in EnglishCatalog.letters {
            for (game,skill) in [(EnglishGame.bubbles,EnglishSkill.name),(.sound,.sound),(.uppercase,.uppercase),(.lowercase,.lowercase)] {
                let round = EnglishPlan(game, focus: letter.id).exercise
                XCTAssertEqual(round.target, EnglishTarget(letter.id,skill))
                XCTAssertGreaterThanOrEqual(round.tiles.count, 2)
            }
        }
    }

    func testMemoryMistakesSurviveResumeWithoutLanguagePenalty() throws {
        var p = start(.twins)
        let initial = p.items
        XCTAssertTrue(p.apply(.choose(0), at: p.checkpoint))
        p = try JSONDecoder().decode(EnglishProgress.self, from: JSONEncoder().encode(p))
        let state = try XCTUnwrap(p.checkpoint.session)
        XCTAssertFalse(p.apply(.choose(0), at: p.checkpoint))
        let wrong = try XCTUnwrap(state.exercise.tiles.indices.first { $0 != 0 && $0 != state.nextTile })
        XCTAssertTrue(p.apply(.choose(wrong), at: p.checkpoint))
        XCTAssertEqual(p.checkpoint.session?.mistakes, 1)
        XCTAssertEqual(p.items, initial)
        XCTAssertTrue(p.daily.isEmpty)
    }

    func testContrastThenReviewAndFirstResponse() throws {
        var p = start(.lowercase, focus: "D")
        let round = try XCTUnwrap(p.checkpoint.session?.exercise)
        let b = try XCTUnwrap(round.tiles.firstIndex { $0.face == "b" })
        XCTAssertTrue(p.apply(.choose(b), at: p.checkpoint))
        XCTAssertTrue(p.apply(.choose(try XCTUnwrap(p.checkpoint.session?.nextTile)), at: p.checkpoint))
        XCTAssertEqual(p.items[round.target]?.confusions["b"], 1)
        XCTAssertEqual(p.items[round.target]?.successes, 0)
        let easy = p.recommendation(day: 9999999)
        XCTAssertNotEqual(easy.exercise.target, round.target)
        XCTAssertTrue(p.apply(.start(easy), at: p.checkpoint))
        XCTAssertTrue(p.apply(.choose(try XCTUnwrap(p.checkpoint.session?.nextTile)), at: p.checkpoint))
        XCTAssertEqual(p.recommendation(day: 9999999).exercise.target, round.target)
    }

    func testDiscoveryAndSpacedPracticeAcrossRelaunch() throws {
        var p = EnglishProgress()
        XCTAssertTrue(p.apply(.skipWarmup,at:p.checkpoint))
        let target = EnglishTarget("mother",.meaning)
        XCTAssertTrue(p.apply(.discover("mother"),at:p.checkpoint))
        XCTAssertEqual(p.items[target]?.successes,0)
        XCTAssertNil(p.lastCompletion)
        XCTAssertTrue(p.apply(.study("mother",73),at:p.checkpoint))
        XCTAssertNotEqual(p.checkpoint.target,target)
        XCTAssertTrue(p.apply(.choose(try XCTUnwrap(p.checkpoint.session?.nextTile)),at:p.checkpoint))
        p = try JSONDecoder().decode(EnglishProgress.self,from:JSONEncoder().encode(p))
        XCTAssertTrue(p.apply(.next,at:p.checkpoint))
        XCTAssertEqual(p.checkpoint.target,target)
        XCTAssertFalse(p.checkpoint.helped)
        XCTAssertTrue(p.apply(.help,at:p.checkpoint))
        XCTAssertTrue(p.apply(.choose(try XCTUnwrap(p.checkpoint.session?.nextTile)),at:p.checkpoint))
        XCTAssertEqual(p.items[target]?.assisted,1)
        XCTAssertEqual(p.items[target]?.successes,0)
    }

    func testDailyChallengeAndVisualFallback() throws {
        var p = EnglishProgress()
        XCTAssertTrue(p.apply(.skipWarmup,at:p.checkpoint))
        XCTAssertTrue(p.apply(.daily,at:p.checkpoint))
        var skills = Set<EnglishSkill>()
        for i in 0..<5 {
            if i > 0 { XCTAssertTrue(p.apply(.next,at:p.checkpoint)) }
            skills.insert(p.checkpoint.target.skill)
            if i == 0 { XCTAssertTrue(p.apply(.visual,at:p.checkpoint)) }
            XCTAssertTrue(p.apply(.choose(try XCTUnwrap(p.checkpoint.session?.nextTile)),at:p.checkpoint))
            if i == 0 { XCTAssertNil(p.lastCompletion) }
        }
        XCTAssertGreaterThan(skills.count,1)
        XCTAssertEqual(p.history?.count,4)
        XCTAssertFalse(p.apply(.next,at:p.checkpoint))
    }

    func testAdaptiveActivitiesRemainSolvable() throws {
        for game in EnglishGame.allCases {
            for level in 0...4 {
                for seed in [0,1,7,23,35] {
                    var session = EnglishSession(EnglishPlan(game,world:EnglishCatalog.worldIDs[seed % 24],level:level,seed:seed))
                    let round = session.exercise
                    XCTAssertFalse(round.tiles.contains { $0.face.isEmpty },game.rawValue)
                    for _ in 0..<32 {
                        let index = try XCTUnwrap(session.nextTile,game.rawValue)
                        if session.choose(index,in:round) == .finished { break }
                    }
                    XCTAssertNil(session.nextTile)
                }
            }
        }
    }

    func testRiddleOpeningAlreadyIdentifiesTheAnswer() {
        let openings = ["dog":"I bark","cat":"I say meow","banana":"I am long, curved and yellow",
                        "carrot":"I am an orange root","plane":"I have wings","sun":"I give Earth heat and light"]
        for game in [EnglishGame.wheel,.frozen,.mystery] {
            for (id,opening) in openings {
                let round = EnglishPlan(game,level:4,familiar:[id]).exercise
                XCTAssertEqual(round.cue.components(separatedBy:". ").first,opening)
                XCTAssertEqual(round.solution,[id])
            }
        }
    }

    func testPictureDetectiveTestsPositionWithTheSameProps() throws {
        let expected = ["location":"under","put-on":"on","beside":"beside","there-are":"on",
                        "behind":"behind","put-in":"inside","under-boat":"under","between":"between",
                        "next-to":"beside","inside":"inside","in-tree":"inside"]
        for (id,position) in expected {
            let frame = try XCTUnwrap(EnglishCatalog.patterns.first { $0.id == id })
            let round = EnglishPlan(.detective,world:frame.world,focus:id).exercise
            XCTAssertEqual(round.solution,[position],id)
            XCTAssertEqual(round.tiles.count,3)
            XCTAssertEqual(Set(round.tiles.map(\.key)).count,3)
            let scenes = try round.tiles.map { try XCTUnwrap($0.arrangement) }
            XCTAssertEqual(Set(scenes.map(\.object)).count,1,id)
            XCTAssertEqual(Set(scenes.map(\.landmark)).count,1,id)
            XCTAssertEqual(scenes.map { $0.position.rawValue },round.tiles.map(\.key))
            if id == "location" {
                XCTAssertEqual(scenes[0].object,"⚽️")
                XCTAssertEqual(scenes[0].landmark,"🪑")
            }
            XCTAssertEqual(Set(round.tiles.map(\.voice)).count,3)
        }
    }

    func testDisappearingLetterDoesNotRevealAnswerByPosition() throws {
        for level in 0...3 {
            var offsets = Set<Int>()
            for seed in 0..<60 {
                let plan = EnglishPlan(.disappearing,focus:"D",level:level,seed:seed)
                let round = plan.exercise
                let before = round.scene.split(separator:" ").map(String.init)
                let slot = try XCTUnwrap(before.firstIndex(of:"D"))
                let answer = try XCTUnwrap(round.tiles.firstIndex { $0.key == "D" })
                XCTAssertEqual(round.tiles,plan.exercise.tiles)
                offsets.insert((answer - slot + before.count) % before.count)
            }
            XCTAssertEqual(offsets.count,level + 2)
        }
    }

    func testSoundMatchRejectsEmbeddedPhonemes() {
        let k = EnglishPlan(.sound,focus:"K",level:4,seed:6).exercise
        XCTAssertEqual(k.solution,["key"])
        XCTAssertFalse(k.tiles.contains { ["queen","cat","fox","insect","octopus"].contains($0.key) })
        let s = EnglishPlan(.sound,focus:"C",level:4,seed:145).exercise
        XCTAssertEqual(s.solution,["city"])
        XCTAssertFalse(s.tiles.contains { ["fox","juice","insect","octopus","sun"].contains($0.key) })
    }

    func testSoundMatchUsesOnlyReviewedDistractorsForAllVariants() {
        let reviewed = Dictionary(uniqueKeysWithValues: EnglishPlan.soundDistractors.map { ($0.word,$0.sounds) })
        for letter in EnglishCatalog.letters {
            for variant in letter.sounds.indices {
                for n in 0..<12 {
                    let seed = n * letter.examples.count + variant
                    let round = EnglishPlan(.sound,focus:letter.id,level:4,seed:seed).exercise
                    let expected = letter.id == "X" ? "fox" : letter.examples[variant]
                    XCTAssertEqual(round.solution,[expected])
                    XCTAssertEqual(Set(round.tiles.map(\.face)).count,5)
                    for tile in round.tiles where tile.key != expected {
                        XCTAssertFalse(tile.face.isEmpty)
                        XCTAssertEqual(reviewed[tile.key]?.contains(letter.sounds[round.soundIndex!]),false)
                    }
                }
            }
        }
    }

    func testSoundMatchAnswersAreAlwaysPictured() {
        var answers: [String:Set<String>] = [:]
        for letter in ["A","X"] {
            for seed in 0..<20 {
                answers[letter,default:[]].formUnion(EnglishPlan(.sound,focus:letter,seed:seed).exercise.solution)
            }
        }
        XCTAssertEqual(answers["A"],["apple","cake"])
        XCTAssertEqual(answers["X"],["fox"])
    }

    func testAdvancedGeneratedReviewSurvivesSupportDrop() throws {
        for (game,frame) in [(EnglishGame.stories,"found"),(.detective,"beside")] {
            var p = EnglishProgress()
            XCTAssertTrue(p.apply(.skipWarmup,at:p.checkpoint))
            let known = ["dog","cat"]
            for word in known { p.apply(.discover(word),at:p.checkpoint) }
            for id in ["point-to","this-is"] {
                let plan = EnglishPlan(.detective,world:"abc",focus:id)
                XCTAssertTrue(p.apply(.start(plan),at:p.checkpoint))
                XCTAssertTrue(p.apply(.choose(try XCTUnwrap(p.checkpoint.session?.nextTile)),at:p.checkpoint))
            }
            XCTAssertEqual(p.plan(game,seed:0).level,2)
            let proposal = try XCTUnwrap(EnglishProposal(game,known:known,level:2,seed:0))
            let plan = try XCTUnwrap(proposal.accept(#"["\#(frame)","dog","cat"]"#))
            XCTAssertTrue(p.apply(.start(plan),at:p.checkpoint))
            let wrong = try XCTUnwrap(plan.exercise.tiles.firstIndex { $0.key == "cat" })
            XCTAssertTrue(p.apply(.choose(wrong),at:p.checkpoint))
            XCTAssertEqual(p.plan(game,seed:0).level,1)
            XCTAssertTrue(p.apply(.start(EnglishPlan(.listen)),at:p.checkpoint))
            let day = try XCTUnwrap(p.items[plan.exercise.target]?.dueDay)
            let review = p.recommendation(day:day)
            XCTAssertEqual(review.exercise.target,plan.exercise.target)
            XCTAssertEqual(review.level,2)
            XCTAssertEqual(p.plan(game,seed:0).level,1)
        }
    }

    func testPersonalizedThemeRoundsAndDueReviews() throws {
        for (world,words) in [("food",["apple","banana"]),("house",["bed","chair"]),
                              ("school",["book","pencil"]),("toys",["ball","robot"])] {
            for game in [EnglishGame.listen,.detective,.stories] {
                let proposal = try XCTUnwrap(EnglishProposal(game,known:words,level:3,seed:0))
                let plans = try proposal.options.map { try XCTUnwrap(proposal.accept($0)) }
                XCTAssertGreaterThanOrEqual(Set(plans.map { $0.exercise.cue }).count,2)
                XCTAssertGreaterThanOrEqual(Set(plans.map { $0.exercise.scene }).count,2)
                for plan in plans {
                    let round = plan.exercise
                    XCTAssertEqual(round.world,world)
                    XCTAssertEqual(Set(round.tiles.map(\.key)),Set(words))
                    XCTAssertEqual(round.solution,[try XCTUnwrap(plan.focus)])
                    XCTAssertTrue(round.cue.contains(round.solution[0]))
                    XCTAssertFalse(round.hint.isEmpty)
                    if game == .listen {
                        XCTAssertEqual(round.target.id,round.solution[0])
                        continue
                    }
                    XCTAssertTrue(round.cue.hasSuffix("?"))
                    var state = EnglishProgress()
                    state.apply(.skipWarmup,at:state.checkpoint)
                    for word in words + ["dog","cat"] { state.apply(.discover(word),at:state.checkpoint) }
                    state.apply(.start(plan),at:state.checkpoint)
                    let index = try XCTUnwrap(round.tiles.firstIndex { $0.key != plan.focus })
                    state.apply(.choose(index),at:state.checkpoint)
                    state = try JSONDecoder().decode(EnglishProgress.self,from:JSONEncoder().encode(state))
                    XCTAssertEqual(state.checkpoint.prompt.cue,round.cue)
                    state.apply(.start(EnglishPlan(.listen)),at:state.checkpoint)
                    let review = state.recommendation(day:try XCTUnwrap(state.items[round.target]?.dueDay))
                    XCTAssertEqual(review.exercise.target,round.target)
                    XCTAssertEqual(review.game,game)
                    XCTAssertEqual(review.world,world)
                }
            }
        }
    }

    func testReviewedHebrewDefiniteFormsAndGiftAgreement() throws {
        for (noun,other,definite) in [("block","doll","קוביית הבנייה"),("crayon","book","צבע השעווה"),
                                     ("strawberry","pear","תות השדה"),("yo-yo","ball","היו־יו")] {
            for seed in 0...1 {
                let request = try XCTUnwrap(EnglishProposal(.detective,known:[noun,other],level:2,seed:seed))
                let near = try XCTUnwrap(request.options.first { $0.hasPrefix(#"["near","#) })
                XCTAssertTrue(try XCTUnwrap(request.accept(near)).exercise.hint.contains(definite))
                let listen = try XCTUnwrap(EnglishProposal(.listen,known:[noun,other],level:0,seed:seed))
                let point = try XCTUnwrap(listen.options.first { $0.hasPrefix(#"["point","#) })
                let round = try XCTUnwrap(listen.accept(point)).exercise
                if round.solution == [noun] { XCTAssertEqual(round.hint,"איפה \(definite)?") }
            }
        }
        let gifts = try XCTUnwrap(EnglishProposal(.stories,known:["ball","doll"],level:0,seed:0))
        let gift = try XCTUnwrap(gifts.accept(#"["gift","ball","doll"]"#))
        XCTAssertTrue(gift.exercise.hint.contains("את הבובה כבר קיבלתי קודם."))
    }

    func testRejectsIncompatiblePersonalizedRounds() throws {
        XCTAssertNil(EnglishProposal(.listen,known:["ball","book","dog","apple","apple"],level:3,seed:0))
        let food = try XCTUnwrap(EnglishProposal(.stories,known:["apple","banana"],level:3,seed:0))
        for bad in [#"["hid","apple","banana"]"#,#"["packed","apple","book"]"#,
                    #"["packed","apple","pear"]"#,food.options[0] + " extra"] {
            XCTAssertNil(food.accept(bad))
        }
        var mixed = EnglishPlan(.stories,world:"food",focus:"apple",level:3,familiar:["apple","book"])
        let fallback = mixed.exercise.cue
        mixed.variation = "packed"
        XCTAssertEqual(mixed.exercise.cue,fallback)
        let beginner = try XCTUnwrap(EnglishProposal(.stories,known:["apple","banana"],level:0,seed:0))
        XCTAssertLessThan(beginner.options.count,food.options.count)
    }
}
