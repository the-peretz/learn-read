import XCTest
import SwiftUI
import AVFoundation
import SwiftData
import ReadingCore
@testable import ReadingGame

@MainActor final class AppTests: XCTestCase {
    func testLocalStandingsAndPermanentPurchases() throws {
        var a = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey())
        var b = Child(name:"טל",girl:false,avatar:"🐶",animal:"🦊",color:0,start:0,journey:Journey())
        var c = Child(name:"גל",girl:true,avatar:"🐱",animal:"🐨",color:0,start:0,journey:Journey())
        XCTAssertTrue(Standing.table([]).isEmpty)
        XCTAssertEqual(Standing.table([a]).first?.rank,1)
        a.points = 25
        b.points = 25
        c.points = 15
        a.points -= Child.itemCost
        a.rewards = [Child.shopItems[0],symbols[0]]
        let saved = try JSONEncoder().encode([c,a,b])
        let rows = Standing.table(try JSONDecoder().decode([Child].self,from:saved))
        XCTAssertEqual(rows.map(\.score),[25,25,15])
        XCTAssertEqual(rows.map(\.rank),[1,1,3])
        XCTAssertEqual(rows.map(\.id),[a.id,b.id,c.id])
        c.points += 15
        XCTAssertEqual(Standing.table([a,b,c]).map(\.rank),[1,2,2])
        XCTAssertEqual(Standing.table([a,b,c]).first?.id,c.id)
    }

    func testMicrophonePermissionAcrossLaunchReadingAndDiagnostics() {
        var status: AVAuthorizationStatus = .notDetermined
        var requests = 0
        var reply: ((Bool) -> Void)?
        let access = MicrophonePermission(status:{ status },request:{ requests += 1; reply = $0 })
        var results: [Bool] = []
        access.ensure()
        access.ensure { results.append($0) }
        access.ensure { results.append($0) }
        XCTAssertEqual(requests,1)
        XCTAssertTrue(results.isEmpty)
        status = .authorized
        reply?(true)
        access.ensure { results.append($0) }
        XCTAssertEqual(results,[true,true,true])
        status = .denied
        access.ensure { results.append($0) }
        status = .restricted
        access.ensure { results.append($0) }
        status = .authorized
        access.ensure { results.append($0) }
        XCTAssertEqual(results,[true,true,true,false,false,true])
        XCTAssertEqual(requests,1)
    }

    func testMicrophonePermissionAlreadyDecidedAtStartup() {
        for status in [AVAuthorizationStatus.authorized,.denied,.restricted] {
            let access = MicrophonePermission(status:{ status },request:{ _ in XCTFail("Unexpected system prompt") })
            access.ensure()
            access.ensure { XCTAssertEqual($0,status == .authorized) }
        }
    }

    func testBundledGuideClips() throws {
        XCTAssertTrue(GuideClips.files.count >= 297)
        for i in Book.all.indices {
            XCTAssertNotNil(GuideClips.url(Book.all[i].name))
            for unit in Book.mission(i,.train).units {
                XCTAssertNotNil(GuideClips.url(unit.text),unit.text)
            }
        }
        var phrases = 0
        for tale in Book.all where tale.world == 0 {
            for unit in tale.units {
                let phrase = try XCTUnwrap(LetterEval.phrase(unit.text))
                XCTAssertNotNil(GuideClips.url(phrase),phrase)
                phrases += 1
            }
        }
        XCTAssertEqual(phrases,22)
        for check in InputCheck.allCases where !check.instruction.isEmpty {
            XCTAssertNotNil(GuideClips.url(check.instruction),check.instruction)
        }
        for number in ["אחת","שתיים","שלוש","ארבע","חמש","שש","שבע","שמונה"] {
            let line = "בואו נגלה מה מסתתר בתחנה מספר " + number + "."
            XCTAssertNotNil(GuideClips.url(line),line)
        }
        for cue in [
            "בואו נקשיב שוב לסדר המילים.",
            "שמענו קול, אבל לא זיהינו מילים. ננסה שוב יחד.",
            "כל הכבוד! סיימנו. בואו נחזור למפה.",
            "איזה יופי! עכשיו נבחר את התמונה המתאימה.",
            "הצלחתם! לחצו על המפתח ונפתח את התיבה.",
            "כל הכבוד! נמשיך עם החץ למטה.",
            "איזו מילה חסרה? בואו נקשיב.",
            "לחצו על הרמקולים, ואז בחרו את המילה החסרה.",
            "בואו נבנה רכבת! הקשיבו.",
            "עכשיו נבחר את הקרונות לפי הסדר.",
            "אפשר גם לנסות במשפט. למשל,",
            "כדי לנסות, נלחץ על קריאת המשפט.",
            "ננסה יחד? נשמע דוגמה, ואז נלחץ על המיקרופון ונקרא.",
            "איך קוראים לאות הזאת? לחצו על המיקרופון. אפשר גם להגיד איזה צליל היא עושה.",
            "רוצים לשמוע דוגמה? לחצו על הרמקול. כדי לקרוא, לחצו על המיקרופון.",
            "כמעט! איזו מילה שמעתם?",
            "כמעט! בואו ננסה תמונה אחרת.",
            "מוכנים? לחצו על הכפתור הצבעוני עם החץ.",
            "רוצים לשחק שוב? בואו נבחר משחק!",
            "שלום! בואו נבחר דמות יחד עם ההורים.",
            "איזה כיף שבאתם! לחצו על הדמות שלכם."
        ] {
            XCTAssertNotNil(GuideClips.url(cue),cue)
        }
        for text in GuideClips.files.keys {
            let url = try XCTUnwrap(GuideClips.url(text))
            let clip = try AVAudioPlayer(contentsOf:url)
            XCTAssertGreaterThan(clip.duration,0.3,text)
        }
        XCTAssertNil(GuideClips.url("טקסט פרטי"))
    }

    func testMapGuideHasSilentLeadInAndBothCompleteClips() throws {
        let words = [Book.all[0].name, "מוכנים? לחצו על הכפתור הצבעוני עם החץ."]
        let urls = try words.map { try XCTUnwrap(GuideClips.url($0)) }
        let frames = try urls.map { try AVAudioFile(forReading:$0).length }.reduce(0,+)
        let data = try GuideClips.audio(words)
        let player = try AVAudioPlayer(data:data)
        let lead = 22050 / 3
        XCTAssertEqual(player.duration,Double(frames + Int64(lead))/22050,accuracy:0.001)
        XCTAssertTrue(data.dropFirst(44).prefix(lead*2).allSatisfy { $0 == 0 })
        XCTAssertThrowsError(try GuideClips.audio(["טקסט פרטי"]))
    }

    func testRepeatedGuideDoesNotRestart() throws {
        let voice = Voice()
        defer { voice.stop() }
        let words = [Book.all[0].name]
        voice.guide(words)
        let original = try XCTUnwrap(voice.clip)
        voice.guide(words)
        XCTAssertTrue(voice.clip === original)
        voice.stop()
        XCTAssertFalse(voice.playing)
        XCTAssertNil(voice.clip)
    }

    func testGuideCannotInterruptReading() {
        let voice = Voice()
        voice.listening = true
        voice.guide(["אסור להשמיע כעת"])
        XCTAssertFalse(voice.playing)
        XCTAssertTrue(voice.listening)
        voice.listening = false
        voice.waiting = true
        voice.guide(["אסור להשמיע כעת"])
        XCTAssertFalse(voice.playing)
        XCTAssertTrue(voice.waiting)
        voice.stop()
    }

    func testGuidanceSettingOnOldAndNewProfiles() throws {
        var child = Child(name:"טל",girl:false,avatar:"👦",animal:"🐲",color:0,start:0,journey:Journey())
        func roundTrip(_ child:Child) throws -> Child {
            try JSONDecoder().decode(Child.self,from:JSONEncoder().encode(child))
        }
        XCTAssertTrue(try roundTrip(child).guidesEnabled)
        child.automaticGuide = false
        XCTAssertFalse(try roundTrip(child).guidesEnabled)
    }

    func testIdleAndResumedReading() {
        var idle = ReadingEndpoint()
        XCTAssertFalse(idle.append(Data(count:640*499),pauseFrames:175))
        XCTAssertTrue(idle.append(Data(count:640),pauseFrames:175))
        var detector = ReadingEndpoint()
        let speech = (0..<3200).map { Int16(3000*sin(Double($0)*0.1)) }.withUnsafeBytes { Data($0) }
        XCTAssertFalse(detector.append(speech+Data(count:640*182)+speech,pauseFrames:225))
        XCTAssertEqual(detector.longestPause,182)
        XCTAssertTrue(detector.append(Data(count:640*225),pauseFrames:225))
        XCTAssertEqual(detector.longestPause,182)
    }

    func testIdleCutoffFollowsWorkerQuietLimit() {
        var seed:UInt64 = 1
        func noise() -> Data {
            (0..<320).map { _ -> Int16 in
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Int16(Int((seed >> 33) % 681) - 340)
            }.withUnsafeBytes { Data($0) }
        }
        let faint = (0..<320).map { Int16(100*sin(Double($0)*0.1)) }.withUnsafeBytes { Data($0) }
        func submits(_ detector:inout ReadingEndpoint, _ count:Int, _ frame:() -> Data) -> [Int] {
            (1...count).filter { _ in
                let done = detector.append(frame(),pauseFrames:175)
                XCTAssertEqual(detector.phase,.quiet)
                return done
            }
        }
        var detector = ReadingEndpoint()
        XCTAssertEqual(submits(&detector,600,noise),[])
        XCTAssertFalse(detector.append(Data(count:640*499),pauseFrames:175))
        XCTAssertTrue(detector.append(Data(count:640),pauseFrames:175))
        var steady = ReadingEndpoint()
        XCTAssertEqual(submits(&steady,1500,noise),[1500])
        var idle = ReadingEndpoint()
        XCTAssertEqual(submits(&idle,500) { faint },[500])
    }

    func testOnlyLastTwentySignalsAreStored() throws {
        var c = Child(name:"טל",girl:true,avatar:"🐯",animal:"🦁",color:0,start:0,journey:Journey())
        c.rememberInput(.noise)
        for _ in 0..<20 { c.rememberInput(.ok) }
        let saved = try JSONDecoder().decode(Child.self,from:JSONEncoder().encode(c))
        XCTAssertEqual(saved.inputChecks,Array(repeating:.ok,count:20))
        XCTAssertTrue(saved.log.isEmpty)
        XCTAssertTrue(saved.perfect)
        XCTAssertFalse(saved.read)
    }

    func testReadingEndpoint() {
        let frame = (0..<320).map { Int16(3000*sin(Double($0)*0.1)) }.withUnsafeBytes { Data($0) }
        func quiet(_ n:Int) -> Data { Data(count:640*n) }
        var detector = ReadingEndpoint()
        XCTAssertFalse(detector.append(quiet(100)+frame+quiet(40),pauseFrames:32))
        XCTAssertEqual(detector.phase,.quiet)
        for _ in 0..<8 {
            XCTAssertFalse(detector.append(frame.prefix(123),pauseFrames:32))
            XCTAssertFalse(detector.append(frame.dropFirst(123),pauseFrames:32))
        }
        XCTAssertEqual(detector.phase,.speaking)
        XCTAssertFalse(detector.append(quiet(31),pauseFrames:32))
        XCTAssertTrue(detector.append(quiet(1),pauseFrames:32))
        XCTAssertFalse(detector.append(frame+quiet(80),pauseFrames:175))
        XCTAssertFalse(detector.append(frame+quiet(174),pauseFrames:175))
        XCTAssertTrue(detector.append(quiet(1),pauseFrames:175))
    }

    func testAutomaticAleph() async throws {
        for (word,expected) in [("אָלֶף",true),("אַ",true),("בֵּית",false)] {
            try await checkRecording(target:"אַ",word:word,expected:expected)
        }
    }

    func testAutomaticGimelSentence() async throws {
        let phrase = try XCTUnwrap(LetterEval.phrase("גֶּ"))
        try await checkRecording(target:phrase,word:phrase,expected:true)
        try await checkRecording(target:phrase,word:"זֹאת הָאוֹת",expected:false)
    }

    private func checkRecording(target:String,word:String,expected:Bool) async throws {
        let synth = AVSpeechSynthesizer()
        let utterance = AVSpeechUtterance(string:word)
        utterance.voice = AVSpeechSynthesisVoice(language:"he-IL")
        utterance.rate = 0.45
        let format = try XCTUnwrap(AVAudioFormat(commonFormat:.pcmFormatInt16,sampleRate:16000,channels:1,interleaved:false))
        var clip = Data(count:32000)
        var converter: AVAudioConverter?
        var complete = false
        let rendered = expectation(description:"speech")
        synth.write(utterance) { audio in
            guard let b = audio as? AVAudioPCMBuffer else { return }
            guard !complete else { return }
            if b.frameLength == 0 {
                guard clip.count > 32000 else { return }
                complete = true
                rendered.fulfill()
                return
            }
            if converter == nil { converter = AVAudioConverter(from:b.format,to:format) }
            if let converter, let data = Voice.convert(b,using:converter) { clip.append(data) }
        }
        await fulfillment(of:[rendered],timeout:8)
        clip.append(Data(count:128000))
        let voice = Voice()
        defer { voice.stop() }
        let done = expectation(description:"auto decision")
        try voice.prepare(target,second:true) { m in
            print("clip result",word,m)
            XCTAssertEqual(m["voice"],"yes")
            let a = m["final"] ?? "", b = m["second"] ?? "", sound = m["sound"] ?? ""
            let pass = target == "אַ"
                ? LetterEval(target,first:a,second:b,sound:sound,nameSound:m["nameSound"] ?? "").passes([:])
                : LetterEval.phrasePasses("גֶּ",first:a,second:b,sound:sound)
            XCTAssertEqual(pass,expected,"\(word) \(m)")
            done.fulfill()
        }
        voice.listening = true
        for i in stride(from:0,to:clip.count,by:1280) {
            voice.consume(clip.subdata(in:i..<min(i+1280,clip.count)))
        }
        XCTAssertFalse(voice.listening)
        XCTAssertTrue(voice.waiting)
        await fulfillment(of:[done],timeout:25)
    }

    func testMicrophoneSelectionAndEnvironment() throws {
        let devices = [MicOption(id:"mac",name:"Mac"), MicOption(id:"buds",name:"Headset")]
        XCTAssertEqual(MicOption.resolve("",devices,"mac")?.id,"mac")
        XCTAssertEqual(MicOption.resolve("buds",devices,"mac")?.id,"buds")
        XCTAssertNil(MicOption.resolve("unplugged",devices,"mac"))
        XCTAssertNil(MicOption.resolve("",[],nil))
        func check(_ noise: Int16, _ voice: Int16) -> MicCheck.Result? {
            var check = MicCheck()
            for n in 0..<70 {
                let samples = [Int16](repeating:n < 20 ? noise : voice,count:1600)
                check.append(samples.withUnsafeBytes { Data($0) })
            }
            return check.result
        }
        XCTAssertEqual(check(30,3500),.good)
        XCTAssertEqual(check(0,0),.quiet)
        XCTAssertEqual(check(1800,2200),.noisy)
        XCTAssertEqual(check(10,32767),.clipped)
        try render(MicrophonePanel(),Library(memory:true),"microphone")
    }

    func testPINMigrationAndReset() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:directory) }
        var reads = 0
        let gate = Gate(directory:directory) { reads += 1; return Data("0123".utf8) }
        XCTAssertFalse(try gate.verify("0000"))
        XCTAssertTrue(try gate.verify("0123"))
        XCTAssertEqual(try Data(contentsOf:gate.file).count,48)
        XCTAssertThrowsError(try gate.store("1234"))
        do {
            try await gate.reset("9876") { false }
            XCTFail("Authentication required")
        } catch Gate.Failure.authentication {}
        XCTAssertTrue(try gate.verify("0123"))
        try await gate.reset("9876") { true }
        XCTAssertFalse(try gate.verify("0123"))
        XCTAssertTrue(try gate.verify("9876"))
        try FileManager.default.removeItem(at:gate.file)
        XCTAssertThrowsError(try gate.verify("0123"))
        XCTAssertEqual(reads,1)
    }

    func testUnavailablePINRequiresRecovery() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:directory) }
        let gate = Gate(directory:directory) { nil }
        XCTAssertThrowsError(try gate.verify("1234"))
        XCTAssertThrowsError(try gate.store("123x"))
        try await gate.reset("1234") { true }
        XCTAssertTrue(try gate.verify("1234"))
        try Data([0]).write(to:gate.file)
        XCTAssertThrowsError(try gate.verify("1234"))
    }

    func testParentPrompt() throws {
        let first = try XCTUnwrap(ParentPrompt.route(adding:true,empty:true,status:errSecItemNotFound))
        XCTAssertEqual(first,.create)
        XCTAssertEqual(ParentPrompt.route(adding:true,empty:true,status:errSecSuccess),.addProfile)
        XCTAssertEqual(ParentPrompt.route(adding:true,empty:false,status:errSecSuccess),.addProfile)
        XCTAssertEqual(ParentPrompt.route(adding:false,empty:false,status:errSecSuccess),.settings)
        XCTAssertNil(ParentPrompt.route(adding:true,empty:false,status:errSecItemNotFound))
        XCTAssertNil(ParentPrompt.route(adding:true,empty:true,status:errSecAuthFailed))
        try render(GateView(create:first == .create,approved:{ _ in }),Library(memory:true),"first-pin")
    }

    func testProfilesAndScreens() throws {
        let shelf = Library(memory:true)
        var kid = Child(name:"נוֹעָה",girl:true,avatar:"👧🏽",animal:"🦊",color:0,start:0,journey:Journey())
        kid.automaticGuide = false
        XCTAssertTrue(shelf.save([kid,Child(name:"דן",girl:false,avatar:"👦🏻",animal:"🐯",color:1,start:0,journey:Journey())]))
        XCTAssertTrue(shelf.change { c in
            for game in [Game.chest,.train] {
                for _ in Book.all[0].units {
                    XCTAssertTrue(c.journey.complete(0,game,read:true,solved:true,count:Book.all[0].units.count))
                }
            }
        })
        let stored = try XCTUnwrap(shelf.db?.mainContext.fetch(FetchDescriptor<Shelf>()).first)
        let loaded = try JSONDecoder().decode([Child].self,from:stored.data)
        XCTAssertEqual(loaded[0].journey.game,.pictures)
        XCTAssertEqual(loaded[1].journey.game,.chest)
        XCTAssertEqual(loaded[0].journey.story,0)
        try render(Home(),shelf,"home")
        try render(Home(initial:.map),shelf,"map")
        try render(Setup(done:{_ in},back:{}),shelf,"setup")
        try render(Mission(index:0,replayGame:.pictures,back:{}),shelf,"pictures")
        try render(Parents(),shelf,"parents")
    }
    func render<V:View>(_ view: V,_ library: Library,_ name:String) throws {
        let v = NSHostingView(rootView:view.environmentObject(library)
            .environment(\.layoutDirection,.rightToLeft).frame(width:1100,height:760))
        let window = NSWindow(contentRect:NSRect(x:0,y:0,width:1100,height:760),styleMask:[.borderless],backing:.buffered,defer:false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = v
        v.layoutSubtreeIfNeeded()
        RunLoop.main.run(until:Date().addingTimeInterval(0.12))
        let rep = try XCTUnwrap(v.bitmapImageRepForCachingDisplay(in:v.bounds))
        v.cacheDisplay(in:v.bounds,to:rep)
        let png = try XCTUnwrap(rep.representation(using:.png,properties:[:]))
        XCTAssertGreaterThan(png.count,4000)
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("ReadingGameTests")
        try FileManager.default.createDirectory(at:path,withIntermediateDirectories:true)
        try png.write(to:path.appendingPathComponent(name+".png"))
    }
    func testRuntimeDoesNotRequireCheckout() throws {
        XCTAssertNil(Bundle.main.url(forResource:"ProjectRoot", withExtension:"txt"))
        for name in ["worker","acoustic"] {
            XCTAssertNotNil(Bundle.main.url(forResource:name, withExtension:"py"))
        }
        let runtime = LocalJob.runtime.resolvingSymlinksInPath()
        XCTAssertTrue(runtime.path.hasPrefix(URL.applicationSupportDirectory.resolvingSymlinksInPath().path + "/"))
        XCTAssertTrue(FileManager.default.isExecutableFile(atPath:runtime.appendingPathComponent("bin/python").path))
    }

    func testLocalPointing() async throws {
        let worker = try LocalJob()
        let e = expectation(description:"offline answer")
        worker.receive = { msg in
            XCTAssertTrue(msg["text"]?.unicodeScalars.contains(where:{(0x5b0...0x5c7).contains($0.value)}) == true)
            e.fulfill()
        }
        worker.send(["point":"שלום עולם"],end:true)
        await fulfillment(of:[e],timeout:30)
        worker.cancel()
    }

    func testStreamingVoicePipeline() async throws {
        let worker = try LocalJob()
        let done = expectation(description:"recognizers")
        let synth = AVSpeechSynthesizer()
        let utterance = AVSpeechUtterance(string:"שָׁלוֹם עוֹלָם הַיֶּלֶד קוֹרֵא סֵפֶר")
        utterance.voice = AVSpeechSynthesisVoice(language:"he-IL")
        utterance.rate = 0.41
        let format = try XCTUnwrap(AVAudioFormat(commonFormat:.pcmFormatInt16,sampleRate:16000,channels:1,interleaved:false))
        var reference = Data()
        worker.receive = { msg in
            if msg["partial"] != nil { return }
            XCTAssertEqual(msg["voice"],"yes")
            XCTAssertFalse((msg["final"] ?? "").isEmpty)
            XCTAssertFalse((msg["second"] ?? "").isEmpty)
            XCTAssertEqual(msg["sound"],"match")
            done.fulfill()
        }
        synth.write(utterance) { buffer in
            guard let b = buffer as? AVAudioPCMBuffer else { return }
            if b.frameLength == 0 {
                worker.send(["end":true,"second":true,"reference":reference.base64EncodedString()],end:true)
            } else if let conv = AVAudioConverter(from:b.format,to:format), let pcm = Voice.convert(b,using:conv) {
                reference.append(pcm)
                worker.send(["pcm":pcm.base64EncodedString()])
            }
        }
        await fulfillment(of:[done],timeout:50)
        worker.cancel()
        synth.stopSpeaking(at:.immediate)
    }

    func testLetterFeedbackIsPrivateAndResettable() throws {
        let sample = LetterEval("אַ",first:"",second:"אה",sound:"near",nameSound:"unknown")
        let key = try XCTUnwrap(sample.candidate)
        let child = Child(name:"דנה",girl:true,avatar:"🌟",animal:"🐨",color:0,start:0,journey:Journey())
        let old = try JSONEncoder().encode(child)
        var updated = try JSONDecoder().decode(Child.self,from:old)
        XCTAssertNil(updated.letterFeedback)
        updated.teachLetter(key)
        XCTAssertFalse(sample.passes(updated.letterFeedback ?? [:]))
        updated.teachLetter(key)
        updated = try JSONDecoder().decode(Child.self,from:JSONEncoder().encode(updated))
        XCTAssertTrue(sample.passes(updated.letterFeedback ?? [:]))
        XCTAssertFalse(sample.passes(child.letterFeedback ?? [:]))
        updated.letterFeedback = nil
        XCTAssertFalse(sample.passes(updated.letterFeedback ?? [:]))
    }

    func testLegacyTrainCheckpointKeepsLocationAndRewards() throws {
        var child = Child(name:"טל",girl:false,avatar:"👦",animal:"🦁",color:0,start:0,journey:Journey(story:1,game:.train))
        child.distinctMissions = nil
        child.arrangement = [2,1]
        child.solved = true
        child.read = true
        child.points = 35
        var loaded = try JSONDecoder().decode(Child.self,from:JSONEncoder().encode(child))
        loaded.migrateMission()
        XCTAssertEqual(loaded.points,35)
        XCTAssertEqual(loaded.journey.story,1)
        XCTAssertEqual(loaded.journey.game,.train)
        XCTAssertTrue(loaded.arrangement.isEmpty)
        XCTAssertFalse(loaded.advanceMission(story:1,game:.train,unit:0))
        loaded.arrangement = [1]
        loaded.migrateMission()
        XCTAssertEqual(loaded.arrangement,[1])
    }

    func testEveryStoryAndReward() throws {
        var kid = Child(name:"בדיקה",girl:true,avatar:"👧🏽",animal:"🦊",color:0,start:0,journey:Journey())
        for (i, story) in Book.all.enumerated() {
            for g in [Game.chest,.train,.pictures] {
                for unit in story.units.indices {
                    XCTAssertEqual(kid.journey.story,i)
                    XCTAssertEqual(kid.stickers.count,i)
                    XCTAssertFalse(kid.advanceMission(story:i,game:g,unit:unit))
                    kid.read = true
                    XCTAssertFalse(kid.advanceMission(story:i,game:g,unit:unit))
                    kid.solved = true
                    XCTAssertFalse(kid.advanceMission(story:i+1,game:g,unit:unit))
                    XCTAssertTrue(kid.advanceMission(story:i,game:g,unit:unit))
                    XCTAssertFalse(kid.advanceMission(story:i,game:g,unit:unit))
                }
                kid = try JSONDecoder().decode(Child.self,from:JSONEncoder().encode(kid))
            }
        }
        XCTAssertEqual(kid.journey.story,50)
        XCTAssertEqual(kid.stickers.count,50)
        XCTAssertEqual(kid.points,1450)
        XCTAssertEqual(kid.rewards,symbols)
    }
}
