import SwiftData
import XCTest
import SwiftUI
import AVFoundation
import ReadingCore
@testable import ReadingGame

@MainActor final class EnglishTests: XCTestCase {
    func testAppDetectsHostedTestsAtLaunch() {
        XCTAssertTrue(ReadingGameApp.isHostedTest)
    }

    private func profileDirectory() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:false)
        addTeardownBlock { try FileManager.default.removeItem(at:root) }
        return root
    }

    private func writeShelf(_ data: Data, in root: URL) throws -> ModelContainer {
        let config = ModelConfiguration(url:root.appending(path:"Profiles.store"),cloudKitDatabase:.none)
        let db = try ModelContainer(for:Shelf.self,configurations:config)
        db.mainContext.insert(Shelf(data:data))
        try db.mainContext.save()
        return db
    }

    func testImportIncludesLiveWALAndKeepsBothHistoriesIndependent() throws {
        let root = try profileDirectory()
        var first = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey())
        first.points = 42
        first.arrangement = [1,0]
        var second = first
        second.id = UUID()
        second.english = EnglishProgress()
        // A killed launch may have left an incomplete store outside the published directory.
        let interrupted = root.appending(path:".import-\(UUID())")
        try FileManager.default.createDirectory(at:interrupted,withIntermediateDirectories:false)
        try Data().write(to:interrupted.appending(path:"Profiles.store"))
        let snapshot = try JSONEncoder().encode([first,second])
        let old = try writeShelf(snapshot,in:root)
        let wal = root.appending(path:"Profiles.store-wal")
        XCTAssertGreaterThan(try Data(contentsOf:wal).count,32)

        let current = Library(directory:root)
        XCTAssertEqual(current.children.map(\.id),[first.id,second.id])
        let db = try XCTUnwrap(current.db)
        XCTAssertEqual(try db.mainContext.fetch(FetchDescriptor<Shelf>()).first?.data,snapshot)
        XCTAssertTrue(current.openEnglish())
        XCTAssertTrue(current.updateEnglish(first.id,.skipWarmup,at:try XCTUnwrap(current.child.english?.checkpoint)))
        let step = try XCTUnwrap(current.child.english?.checkpoint)
        XCTAssertTrue(current.updateEnglish(first.id,.answer(step.prompt.answer),at:step))
        let checkpoint = try XCTUnwrap(current.child.english?.checkpoint)
        XCTAssertEqual(current.child.points,43)

        // Simulate the old app rewriting the entire shelf without English fields.
        let original = try XCTUnwrap(old.mainContext.fetch(FetchDescriptor<Shelf>()).first)
        XCTAssertEqual(original.data,snapshot)
        first.points = 100
        original.data = try JSONEncoder().encode([first])
        try old.mainContext.save()
        let reopened = Library(directory:root)
        XCTAssertEqual(reopened.children.count,2)
        let saved = try XCTUnwrap(reopened.children.first)
        XCTAssertEqual(saved.english?.checkpoint,checkpoint)
        XCTAssertEqual(saved.points,43)
        XCTAssertEqual(saved.treats,1)
        XCTAssertEqual(saved.arrangement,[1,0])
        // An unencodable edit must leave the last committed bilingual shelf intact.
        XCTAssertTrue(reopened.canSave)
        XCTAssertFalse(reopened.change {
            $0.english = nil
            $0.points = 0
            $0.font = .infinity
        })
        XCTAssertFalse(reopened.error.isEmpty)
        let recovered = Library(directory:root)
        XCTAssertTrue(recovered.canSave)
        XCTAssertEqual(recovered.children.map(\.id),[first.id,second.id])
        let prior = try XCTUnwrap(recovered.children.first)
        XCTAssertEqual(prior.english?.checkpoint,checkpoint)
        XCTAssertEqual(prior.points,43)
        XCTAssertEqual(prior.treats,1)
        XCTAssertEqual(prior.font,first.font)
        XCTAssertTrue(recovered.save([]))
        XCTAssertTrue(Library(directory:root).children.isEmpty)
    }

    func testEmptyFirstLaunchStaysIndependentOfLaterLegacyProfiles() throws {
        let root = try profileDirectory()
        XCTAssertTrue(Library(directory:root).canSave)
        let child = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey())
        _ = try writeShelf(JSONEncoder().encode([child]),in:root)
        let next = Library(directory:root)
        XCTAssertTrue(next.canSave)
        XCTAssertTrue(next.children.isEmpty)
    }

    func testInvalidImportCanRetry() throws {
        let root = try profileDirectory()
        let bad = Data("broken".utf8)
        let source = try writeShelf(bad,in:root)
        let failed = Library(directory:root)
        XCTAssertFalse(failed.canSave)
        XCTAssertFalse(failed.save([]))
        let shelf = try XCTUnwrap(source.mainContext.fetch(FetchDescriptor<Shelf>()).first)
        XCTAssertEqual(shelf.data,bad)
        shelf.data = Data("[]".utf8)
        try source.mainContext.save()
        XCTAssertTrue(Library(directory:root).canSave)
        let target = root.appending(path:"Profiles-v2/Profiles.store")
        XCTAssertTrue(FileManager.default.fileExists(atPath:target.path))
    }

    func testCorruptLegacyDatabaseIsPreserved() throws {
        let root = try profileDirectory()
        let file = root.appending(path:"Profiles.store")
        let bad = Data("broken".utf8)
        try bad.write(to:file)
        let failed = Library(directory:root)
        XCTAssertFalse(failed.canSave)
        XCTAssertFalse(failed.save([]))
        XCTAssertEqual(try Data(contentsOf:file),bad)
        XCTAssertFalse(FileManager.default.fileExists(atPath:root.appending(path:"Profiles-v2").path))
    }

    func testInvalidNewProfilesBlockSavingEvenWithReadableLegacyData() throws {
        let root = try profileDirectory()
        _ = try writeShelf(Data("[]".utf8),in:root)
        let folder = root.appending(path:"Profiles-v2")
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:false)
        let bad = Data("broken".utf8)
        let db = try writeShelf(bad,in:folder)
        let failed = Library(directory:root)
        XCTAssertFalse(failed.canSave)
        XCTAssertFalse(failed.save([]))
        XCTAssertEqual(try ModelContext(db).fetch(FetchDescriptor<Shelf>()).first?.data,bad)
    }

    func testDamagedDestinationBlocksImport() throws {
        let root = try profileDirectory()
        _ = try writeShelf(Data("[]".utf8),in:root)
        let folder = root.appending(path:"Profiles-v2")
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:false)
        let file = folder.appending(path:"Profiles.store")
        let bad = Data()
        try bad.write(to:file)
        let failed = Library(directory:root)
        XCTAssertFalse(failed.canSave)
        XCTAssertFalse(failed.save([]))
        XCTAssertEqual(try Data(contentsOf:file),bad)
    }

    private func playthroughProfile() -> Library {
        let library = Library(memory:true)
        var child = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey(story:3,game:.train))
        child.arrangement = [2,0,1]
        child.automaticGuide = false
        child.sounds = false
        child.music = false
        XCTAssertTrue(library.save([child]))
        XCTAssertTrue(library.openEnglish())
        XCTAssertFalse(library.child.englishNarration)
        return library
    }

    func testLibraryCompletesEveryActivityAndPreservesHebrewJourney() throws {
        let library = playthroughProfile()
        let id = library.child.id
        func act(_ action: EnglishAction) throws {
            let step = try XCTUnwrap(library.child.english?.checkpoint)
            XCTAssertTrue(library.updateEnglish(id,action,at:step))
        }
        try act(.skipWarmup)
        for game in EnglishGame.allCases {
            try act(.start(EnglishPlan(game,level:4,seed:7)))
            for task in 0..<(game == .daily ? 5 : 1) {
                if task > 0 { try act(.next) }
                let initial = try XCTUnwrap(library.child.english?.checkpoint)
                let session = try XCTUnwrap(initial.session)
                let round = session.exercise
                if round.mode == .pairs { try act(.choose(0)) }
                let answer = try XCTUnwrap(library.child.english?.checkpoint.session?.nextTile)
                if let wrong = round.tiles.firstIndex(where:{ $0.key != round.tiles[answer].key }) {
                    try act(.choose(wrong))
                    XCTAssertEqual(library.child.english?.checkpoint.session?.mistakes,1)
                }
                if library.child.english?.checkpoint.helped == false { try act(.help) }
                XCTAssertTrue(library.openEnglish())
                XCTAssertEqual(library.child.english?.checkpoint.round,initial.round)
                let points = library.child.points
                for _ in 0..<32 {
                    let step = try XCTUnwrap(library.child.english?.checkpoint)
                    if step.complete { break }
                    let tile = try XCTUnwrap(step.session?.nextTile,game.rawValue)
                    try act(.choose(tile))
                }
                XCTAssertTrue(try XCTUnwrap(library.child.english?.checkpoint.complete),game.rawValue)
                XCTAssertEqual(library.child.points,points)
                XCTAssertEqual(library.child.score(.english(game)),(task+1)*5)
                XCTAssertFalse(library.updateEnglish(id,.choose(0),at:initial))
                XCTAssertEqual(library.child.score(.english(game)),(task+1)*5)
            }
        }
        XCTAssertEqual(library.child.gameScores?.values.reduce(0,+),(EnglishGame.allCases.count+4)*5)
        let report = try XCTUnwrap(library.child.english?.report())
        XCTAssertGreaterThan(report.attempts,0)
        XCTAssertEqual(report.correct,0)
        XCTAssertTrue(report.days.allSatisfy { $0.voiced == 0 })
        XCTAssertEqual(library.child.journey.story,3)
        XCTAssertEqual(library.child.journey.game,.train)
        XCTAssertEqual(library.child.arrangement,[2,0,1])
    }

    func testPointerRetryAndReplay() throws {
        let library = playthroughProfile()
        let id = library.child.id
        let placement = try XCTUnwrap(library.child.english?.checkpoint)
        XCTAssertTrue(library.updateEnglish(id,.skipWarmup,at:placement))
        let boundary = try XCTUnwrap(library.child.english?.checkpoint)
        let plan = EnglishPlan(.lowercase,focus:"H",level:0,seed:7)
        XCTAssertTrue(library.updateEnglish(id,.start(plan),at:boundary))
        let round = try XCTUnwrap(library.child.english?.checkpoint)
        let correct = try XCTUnwrap(round.session?.nextTile)
        try render(EnglishAdventure {},library,"retry",interact: { click in
            try click(390,210) // Resume from the map
            try click(correct == 0 ? 580 : 370,420)
            XCTAssertEqual(library.child.english?.checkpoint.session?.mistakes,1)
            try click(470,645) // Hebrew help
            try click(620,645) // Replay
            try click(correct == 0 ? 370 : 580,455)
            XCTAssertEqual(library.child.english?.checkpoint.complete,true)
            XCTAssertEqual(library.child.points,0)
            XCTAssertEqual(library.child.score(.english(.lowercase)),5)
            try click(65,105)
        })
    }

    func testExtraClueAndFailedGameSave() throws {
        let library = playthroughProfile()
        let id = library.child.id
        func apply(_ action: EnglishAction) -> Bool {
            library.updateEnglish(id,action,at:library.child.english!.checkpoint)
        }
        XCTAssertTrue(apply(.skipWarmup))
        XCTAssertTrue(apply(.start(.init(.mystery))))
        XCTAssertTrue(apply(.extraClue))
        XCTAssertFalse(apply(.extraClue))
        XCTAssertFalse(library.child.english!.checkpoint.helped)
        let answer = try XCTUnwrap(library.child.english?.checkpoint.session?.nextTile)
        library.children[0].font = .infinity
        XCTAssertFalse(apply(.choose(answer)))
        XCTAssertEqual(library.child.score(.english(.mystery)),0)
        library.children[0].font = 54
        XCTAssertTrue(apply(.choose(answer)))
        XCTAssertFalse(apply(.choose(answer)))
        XCTAssertEqual(library.child.score(.english(.mystery)),5)
        XCTAssertEqual(library.child.totalPoints,0)
    }

    func testGameTables() throws {
        let library = playthroughProfile()
        var a = library.child
        var b = Child(name:"גל",girl:false,avatar:"🐼",animal:"🦁",color:0,start:0,journey:Journey())
        var c = Child(name:"רוני",girl:false,avatar:"🐸",animal:"🦁",color:0,start:0,journey:Journey())
        a.points = 90
        b.points = 10
        let tables = GameTable.hebrew(.names).options + GameTable.english(.listen).options
        XCTAssertEqual(Set(tables.map(\.key)).count,49)
        XCTAssertNil(try JSONDecoder().decode(Child.self,from:JSONEncoder().encode(a)).gameScores)
        for (i,table) in tables.enumerated() {
            a.credit(table,10)
            a.credit(table,i*5)
            b.credit(table,300)
            c.credit(table,300)
        }
        let profiles = try JSONDecoder().decode([Child].self,from:JSONEncoder().encode([a,b,c]))
        XCTAssertTrue(library.save(profiles))
        for (i,table) in tables.enumerated() {
            let rows = Standing.table(profiles,game:table)
            XCTAssertEqual(rows.map(\.rank),[1,1,3])
            XCTAssertEqual(rows.map(\.score),[300,300,10+i*5])
            XCTAssertEqual(rows.last?.id,a.id)
        }
        XCTAssertEqual(Standing.table(profiles).map(\.score),[90,10,0])
        try render(GameScores(initial:.hebrew(.names)),library,"scores-hebrew")
        try render(GameScores(initial:.english(.daily)),library,"scores-daily")
        try render(HebrewArcade {},library,"scores-menu")
        try render(HebrewArcade(initial:.names) {},library,"scores-bubbles")
    }

    func testHebrewArcadeRewardAndNavigation() throws {
        let library = playthroughProfile()
        let original = library.child
        try render(Home(initial: .map),library,"hebrew-navigation",interact: { click in
            try click(694,237) // Hebrew arcade on the map
            try click(770,250) // Letter bubbles
            for round in 1...5 {
                for x: CGFloat in [303,475,647] { try click(x,415) }
                XCTAssertEqual(library.child.points,original.points)
                XCTAssertTrue((5*round...10*round).contains(library.child.score(.hebrew(.names))))
                if round < 5 { try click(404,584) }
            }
            try click(863,49)
            try click(863,49)
        })
        XCTAssertEqual(library.child.points,original.points)
        XCTAssertEqual(library.child.journey.story, original.journey.story)
        XCTAssertEqual(library.child.journey.game, original.journey.game)
        XCTAssertEqual(library.child.journey.unit, original.journey.unit)
        XCTAssertEqual(library.child.english?.checkpoint,original.english?.checkpoint)
        XCTAssertEqual(library.child.arrangement,original.arrangement)
        XCTAssertEqual(library.child.log.count,original.log.count)
    }

    func testHebrewArcadeScreens() throws {
        let library = playthroughProfile()
        let before = library.child.journey
        let points = library.child.points
        try render(Home(initial:.map),library,"hebrew-map")
        try render(HebrewArcade {},library,"hebrew-menu")
        for game in HebrewMiniGame.allCases {
            try render(HebrewArcade(initial:game) {},library,"hebrew-\(game)")
            try render(HebrewArcade(initial:game,advanced:true) {},library,"advanced-\(game)")
            for index in 0..<game.count {
                let board = HebrewBoard(game,index:index,hard:true)
                for text in board.narration {
                    XCTAssertNotNil(GuideClips.url(text),text)
                }
                if game == .rhyme || game == .pairs || game == .listen || game == .sentence {
                    for tile in board.tiles { XCTAssertNotNil(GuideClips.url(tile.spoken),tile.spoken) }
                }
            }
        }
        XCTAssertEqual(library.child.journey.story, before.story)
        XCTAssertEqual(library.child.arrangement,[2,0,1])
        XCTAssertEqual(library.child.points,points)
    }

    func testEnglishScreensAtMinimumAndDefaultWindowSizes() throws {
        let library = playthroughProfile()
        let child = library.child
        let placement = try XCTUnwrap(library.child.english?.checkpoint)
        XCTAssertTrue(placement.placement)
        try render(EnglishAdventure {}, library, "placement")
        XCTAssertTrue(library.updateEnglish(child.id, .skipWarmup, at: placement))
        XCTAssertEqual(library.child.english?.checkpoint.placement, false)
        try render(EnglishAdventure {}, library, "map")

        var rewards = try XCTUnwrap(library.child.english)
        let letters = EnglishCatalog.letters.flatMap { item in
            [EnglishSkill.uppercase,.lowercase,.name].map { EnglishTarget(item.id,$0) }
        }
        rewards.collection.unlock(Set(letters + EnglishCatalog.words.map { EnglishTarget($0.id,.meaning) }),worlds:[])
        for gift in EnglishGift.allCases where gift.decoration {
            XCTAssertTrue(rewards.collection.place(gift))
        }
        let collection = EnglishCollectionView(child:library.child,progress:rewards,speak:{ _ in })
        try render(ScrollView { collection.padding(23) },library,"tank")

        for (index, game) in EnglishGame.allCases.enumerated() {
            let step = try XCTUnwrap(library.child.english?.checkpoint)
            let plan = EnglishPlan(game, level: 4, seed: 7)
            XCTAssertTrue(library.updateEnglish(child.id, .start(plan), at: step))
            let started = try XCTUnwrap(library.child.english?.checkpoint)
            if game == .daily {
                XCTAssertEqual(started.remaining?.count,4)
            } else {
                XCTAssertEqual(started.session?.plan.game, game)
            }
            var exits = 0
            try render(EnglishAdventure { exits += 1 }, library, String(format:"%02d",index), resume:true)
            XCTAssertEqual(exits,2,game.rawValue)
            XCTAssertEqual(library.child.english?.checkpoint,started,game.rawValue)
        }
        try render(ScrollView { EnglishParents(child:library.child).padding(23) },library,"report")
    }

    private typealias Click = (CGFloat, CGFloat) throws -> Void

    private func render<V: View>(_ screen: V, _ library: Library, _ name: String,
                                 resume: Bool = false, interact: ((Click) throws -> Void)? = nil) throws {
        for size in [NSSize(width: 950, height: 690), NSSize(width: 1160, height: 810)] {
            if interact != nil && size.width != 950 { continue }
            let host = NSHostingView(rootView: ZStack { Scenery(world:0); screen }
                .foregroundStyle(ink).buttonStyle(Pill()).environmentObject(library)
                .environment(\.layoutDirection, .rightToLeft).preferredColorScheme(.light))
            // Let scroll views grow beyond the viewport while respecting minimum content sizes.
            host.sizingOptions = [.minSize]
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless,
                                  backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            defer { window.close() }
            window.contentView = host
            window.alphaValue = 0
            window.orderFront(nil)
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
            func click(_ x: CGFloat, _ y: CGFloat) throws {
                for type in [NSEvent.EventType.leftMouseDown,.leftMouseUp] {
                    let event = try XCTUnwrap(NSEvent.mouseEvent(with:type, location:NSPoint(x:x,y:size.height-y),
                        modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:window.windowNumber,
                        context:nil,eventNumber:0,clickCount:1,pressure:1))
                    window.sendEvent(event)
                }
                RunLoop.main.run(until:Date().addingTimeInterval(0.1))
            }
            if resume { try click(390,210) }
            XCTAssertEqual(host.bounds.size, size, name)
            XCTAssertLessThanOrEqual(host.fittingSize.width, size.width, name)
            let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            host.cacheDisplay(in: host.bounds, to: bitmap)
            let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            if let path = ProcessInfo.processInfo.environment["LEARNREAD_CAPTURE_DIR"] {
                let directory = URL(fileURLWithPath:path,isDirectory:true)
                try png.write(to:directory.appending(path:"\(Int(size.width))-\(name).png"))
            }
            try interact?(click)
            XCTAssertGreaterThan(png.count, 4000, name)
            if resume {
                try click(65,105) // Skip
                try click(size.width-110,45) // Return to Hebrew
            }
        }
    }

    func testLegacyAndIndependentChildren() throws {
        var child = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey())
        child.points = 42
        child.arrangement = [1,0]
        let data = try JSONEncoder().encode(child)
        XCTAssertFalse(String(decoding:data,as:UTF8.self).contains("\"english\""))
        let legacy = try JSONDecoder().decode(Child.self,from:data)
        XCTAssertNil(legacy.english)
        let library = Library(memory:true)
        child.id = UUID()
        XCTAssertTrue(library.save([legacy, child]))
        XCTAssertTrue(library.openEnglish())
        let start = try XCTUnwrap(library.child.english)
        XCTAssertTrue(library.updateEnglish(legacy.id, .skipWarmup, at: start.checkpoint))
        let boundary = try XCTUnwrap(library.child.english?.checkpoint)
        XCTAssertFalse(boundary.placement)
        XCTAssertEqual(library.child.points,42)
        XCTAssertEqual(library.child.arrangement,[1,0])
        library.selected = 1
        XCTAssertFalse(library.updateEnglish(legacy.id, .help, at: boundary))
        XCTAssertNil(library.child.english)
        library.selected = 0
        XCTAssertEqual(library.child.english?.checkpoint, boundary)
        // Force an encoding failure without changing the persisted shelf.
        library.children[0].font = .infinity
        XCTAssertFalse(library.updateEnglish(legacy.id, .help, at: boundary))
        XCTAssertEqual(library.child.english?.checkpoint, boundary)
        library.children[0].font = legacy.font
        XCTAssertTrue(library.updateEnglish(legacy.id, .help, at: boundary))
        XCTAssertFalse(library.updateEnglish(legacy.id, .answer(boundary.prompt.answer), at: boundary))
        XCTAssertEqual(library.child.english?.checkpoint.helped, true)
    }
    func testOfflineIllustrations() throws {
        let words = EnglishCatalog.words
        let illustrated = words.filter { EnglishArt.hasArt($0.picture) }
        XCTAssertGreaterThan(illustrated.count, words.count * 95 / 100)
        for animal in words where animal.world == "animals" {
            XCTAssertTrue(EnglishArt.hasArt(animal.picture), animal.id)
        }
        XCTAssertEqual(EnglishArt.worlds.count, EnglishCatalog.worlds.count)
        XCTAssertEqual(Set(EnglishArt.worlds.map(\.props)).count, 24)
        for world in EnglishArt.worlds {
            XCTAssertEqual(world.props.count, 3)
            XCTAssertTrue(EnglishArt.hasArt(world.props), world.props)
        }
        for game in EnglishGame.main + EnglishGame.arcade {
            XCTAssertTrue(EnglishArt.hasArt(game.icon), game.icon)
        }
        XCTAssertFalse(EnglishArt.hasArt("d"))
        XCTAssertNotNil(Bundle.main.url(forResource:"LICENSE",withExtension:"txt",subdirectory:"English/Art"))
    }

    private func sentenceWarmup() throws -> Library {
        let library = playthroughProfile()
        let id = library.child.id
        for _ in 0..<2 {
            let step = try XCTUnwrap(library.child.english?.checkpoint)
            XCTAssertTrue(library.updateEnglish(id, .answer(step.prompt.answer), at: step))
            let done = try XCTUnwrap(library.child.english?.checkpoint)
            XCTAssertTrue(library.updateEnglish(id, .next, at: done))
        }
        return library
    }

    func testSentenceWarmupLayoutAndPlayback() throws {
        let library = try sentenceWarmup()
        let step = try XCTUnwrap(library.child.english?.checkpoint)
        XCTAssertEqual(step.prompt.target, EnglishTarget("give", .sentence))
        try render(EnglishAdventure {}, library, "sentence-comparison")
        try render(EnglishAdventure {}, library, "sentence-buttons", interact: { click in
            try click(555, 630) // Listen to the whole sentence first.
            RunLoop.main.run(until: Date().addingTimeInterval(3.4))
            try click(378, 502) // the ball
            try click(565, 502) // the bone
            XCTAssertEqual(library.child.english?.checkpoint, step)
            let choices = step.prompt.choices
            let offset = Int(step.round.uuid.0) % choices.count
            let index = try XCTUnwrap(Array(choices.dropFirst(offset) + choices.prefix(offset)).firstIndex(of: step.prompt.answer))
            try click(CGFloat(265 + 210 * index), 396)
            XCTAssertTrue(library.child.english?.checkpoint.complete == true)
        })
        try render(EnglishAdventure {}, library, "sentence-complete")
    }

    func testWarmupHelpFitsWithComparisonButtons() throws {
        let library = try sentenceWarmup()
        let step = try XCTUnwrap(library.child.english?.checkpoint)
        XCTAssertTrue(library.updateEnglish(library.child.id, .help, at: step))
        try render(EnglishAdventure {}, library, "sentence-hint")
    }

    func testWarmupUsesSlowSentenceAndSeparateListeningExamples() throws {
        let prompt = try XCTUnwrap(EnglishCatalog.warmup.last)
        let sentence = EnglishAudio.cue(prompt)
        XCTAssertEqual(sentence.text, "Give the dog the ball.")
        XCTAssertTrue(sentence.prefersNarration)
        let player = try AVAudioPlayer(contentsOf: XCTUnwrap(sentence.url))
        XCTAssertTrue((2.3...3.5).contains(player.duration), "Duration \(player.duration)")
        for phrase in ["the ball", "the bone"] {
            let clip = EnglishAudio.english(phrase)
            XCTAssertTrue(clip.prefersNarration)
            let sample = try AVAudioPlayer(contentsOf: XCTUnwrap(clip.url))
            XCTAssertTrue((0.9...1.6).contains(sample.duration))
        }
        XCTAssertNotEqual(EnglishAudio.english("the ball").url, EnglishAudio.english("the bone").url)
        XCTAssertNil(EnglishAudio.english("Give the dog the bone.").url)
    }

    func testHebrewGuidanceUsesNoaBeforeSystemSpeech() throws {
        let warmup = EnglishCatalog.warmup + EnglishCatalog.practice
        let instructions = EnglishGame.allCases.map(\.instruction)
        let letterHints = EnglishGame.allCases.filter {
            [.name, .lowercase, .uppercase, .sound].contains($0.skill)
        }.map { EnglishPlan($0, focus: "D").exercise.hint }
        for text in Set(warmup.map(\.hint) + instructions + letterHints + ["איפה"]) {
            let clip = EnglishAudio.hebrew(text)
            XCTAssertTrue(clip.prefersNarration, text)
            XCTAssertEqual(clip.url, GuideClips.url(text), text)
        }
        XCTAssertEqual(EnglishAudio.hint(EnglishCatalog.warmup[0]).text, "חפשו את האות דִי הקטנה")
        XCTAssertNil(EnglishAudio.hebrew("טקסט משתנה בלי הקלטה").url)
        XCTAssertFalse(EnglishAudio.english("D").prefersNarration)
        XCTAssertEqual(EnglishAudio.cue(EnglishCatalog.warmup[0]).language, "en-US")
    }

    func testBundledAudio() throws {
        for letter in EnglishCatalog.letters {
            for index in letter.sounds.indices {
                let clip = EnglishAudio.sound(letter.id,index)
                let player = try AVAudioPlayer(contentsOf: XCTUnwrap(clip.url))
                XCTAssertGreaterThan(player.duration,0.04)
            }
        }
        for prompt in EnglishCatalog.warmup + EnglishCatalog.practice {
            for clip in [EnglishAudio.cue(prompt), EnglishAudio.hint(prompt)] {
                let player = try AVAudioPlayer(contentsOf: XCTUnwrap(clip.url))
                XCTAssertGreaterThan(player.duration,0.1)
            }
        }
    }
}

extension EnglishTests {
    func testOfflinePlaybackAndMissingFinalCue() async throws {
        let audio = EnglishAudio()
        defer { audio.stop() }
        func play(_ clips: [EnglishAudio.Clip]) async -> Bool {
            await withCheckedContinuation { continuation in
                audio.play(clips) { continuation.resume(returning:$0) }
            }
        }
        let prompts = EnglishCatalog.warmup
        let clips = prompts.flatMap { [EnglishAudio.hint($0), EnglishAudio.cue($0)] }
        XCTAssertEqual(clips.map(\.language),Array(repeating:["he-IL","en-US"],count:3).flatMap { $0 })
        for pair in prompts {
            let success = await play([EnglishAudio.hint(pair),EnglishAudio.cue(pair)])
            XCTAssertTrue(success, pair.cue)
        }
        let empty = await play([])
        XCTAssertFalse(empty)
        let missing = EnglishAudio.sound("A",99)
        let missingPhone = await play([EnglishAudio.english("A"),missing,EnglishAudio.english("apple")])
        XCTAssertFalse(missingPhone)
        let success = await play([EnglishAudio.sound("B",0),missing])
        XCTAssertFalse(success)
        var progress = EnglishProgress()
        XCTAssertTrue(progress.apply(.skipWarmup,at:progress.checkpoint))
        XCTAssertTrue(progress.apply(.start(EnglishPlan(.sound,focus:"A")),at:progress.checkpoint))
        if !success { XCTAssertTrue(progress.apply(.visual,at:progress.checkpoint)) }
        let answer = try XCTUnwrap(progress.checkpoint.session?.nextTile)
        XCTAssertTrue(progress.apply(.choose(answer),at:progress.checkpoint))
        XCTAssertEqual(progress.checkpoint.first,.visual)
        XCTAssertTrue(progress.daily.isEmpty)
        XCTAssertNil(progress.lastCompletion)
    }

    func testOnlyMatchingFallbackTextCanPlay() {
        let prompt = EnglishPrompt(target:.init("give",.meaning),world:"shopping",cue:"give",hint:"לתת",
                                   answer:"give",choices:["give","take"])
        XCTAssertNil(EnglishAudio.cue(prompt).url)
        XCTAssertNil(EnglishAudio.hint(prompt).url)
        XCTAssertNil(EnglishAudio.english("give").url)
    }

    func testPhonicsSignalAndExample() throws {
        for letter in EnglishCatalog.letters {
            for index in letter.sounds.indices {
                let clip = EnglishAudio.sound(letter.id,index)
                let file = try AVAudioFile(forReading:XCTUnwrap(clip.url))
                let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat:file.processingFormat,
                                                           frameCapacity:AVAudioFrameCount(file.length)))
                try file.read(into:buffer)
                let channel = try XCTUnwrap(buffer.floatChannelData?[0])
                let samples = UnsafeBufferPointer(start:channel,count:Int(buffer.frameLength))
                let peak = samples.map { abs($0) }.max() ?? 0
                XCTAssertLessThan(peak,0.98,clip.text)
                XCTAssertGreaterThan(samples.filter { abs($0) > 0.01 }.count,100,clip.text)
                // Sound Match only asks about examples that have a picture.
                if EnglishCatalog.word(letter.examples[index])?.isPictured == true {
                    let round = EnglishPlan(.sound,focus:letter.id,seed:index).exercise
                    XCTAssertEqual(round.soundIndex,index)
                    XCTAssertEqual(round.cue,letter.sounds[index])
                    XCTAssertEqual(round.solution,[letter.examples[index]])
                }
            }
        }
    }
}
