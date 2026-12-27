import XCTest
import AVFoundation
import ReadingCore
@testable import ReadingGame

@MainActor final class EnglishModelTests: XCTestCase {
    let animals = ["dog","cat","rabbit","horse"]

    func testReviewedSlotsAndEventAnswers() throws {
        for game in [EnglishGame.listen,.detective,.stories] {
            let request = try XCTUnwrap(EnglishProposal(game,known:animals,level:3,seed:0))
            for line in request.options {
                let plan = try XCTUnwrap(request.accept(line))
                let round = plan.exercise
                XCTAssertEqual(round.solution,["dog"])
                XCTAssertEqual(round.tiles.filter { $0.key == "dog" }.count,1)
                XCTAssertEqual(Set(round.tiles.map(\.face)).count,round.tiles.count)
                XCTAssertTrue(round.tiles.allSatisfy { animals.contains($0.key) })
                XCTAssertFalse(round.cue.contains("["))
                if game == .stories {
                    XCTAssertTrue(round.cue.contains("Who"))
                    if round.cue.contains("Who hid") { XCTAssertTrue(round.cue.contains("dog hid")) }
                    else { XCTAssertTrue(round.cue.contains("dog found")) }
                }
                let saved = try JSONEncoder().encode(plan)
                if game != .listen { XCTAssertFalse(String(decoding:saved,as:UTF8.self).contains(round.cue)) }
                XCTAssertEqual(try JSONDecoder().decode(EnglishPlan.self,from:saved).exercise.cue,round.cue)
            }
            for bad in ["",request.options[0] + " text",#"["hid","dog","dog"]"#,
                        #"["hid","dog","ball"]"#,#"["flew","dog","cat"]"#,#"["hid","dog","fox"]"#] {
                XCTAssertNil(request.accept(bad))
            }
        }
        XCTAssertNil(EnglishProposal(.stories,known:["dog","dog","unknown"],level:0,seed:0))
        XCTAssertNil(EnglishProposal(.spell,known:animals,level:0,seed:0))
        let beginner = try XCTUnwrap(EnglishProposal(.stories,known:animals,level:0,seed:0))
        XCTAssertNil(beginner.accept(#"["found","dog","cat"]"#))
    }

    func testDisabledMissingDeniedAndCancelled() throws {
        var permissions = 0
        var reply: ((Bool) -> Void)?
        let models = EnglishModels(permission:{ permissions += 1; reply = $0 }, available:{ _ in true })
        var settings = EnglishSettings()
        let request = try XCTUnwrap(EnglishProposal(.listen,known:animals,level:0,seed:0))
        models.generate(request,settings:settings) { _ in XCTFail() }
        models.listen("dog",settings:settings) { XCTFail() }
        XCTAssertFalse(models.busy)
        XCTAssertEqual(permissions,0)
        settings.captureEnabled = true
        models.listen("dog",settings:settings) { XCTFail() }
        XCTAssertEqual(permissions,1)
        models.cancel()
        reply?(true)
        XCTAssertFalse(models.busy)
        models.listen("dog",settings:settings) { XCTFail() }
        reply?(false)
        XCTAssertFalse(models.busy)
        XCTAssertFalse(models.message.isEmpty)
        let missing = EnglishModels(permission:{ _ in XCTFail() },available:{ _ in false })
        missing.listen("dog",settings:settings) { XCTFail() }
        settings.generationEnabled = true
        var fallback = false
        missing.generate(request,settings:settings) { plan in fallback = plan == nil }
        XCTAssertTrue(fallback)
        XCTAssertFalse(missing.busy)
    }

    func testGenerationFailureAndLateResults() throws {
        var settings = EnglishSettings()
        settings.generationEnabled = true
        let request = try XCTUnwrap(EnglishProposal(.stories,known:animals,level:3,seed:0))
        var replies = [(String?) -> Void]()
        let models = EnglishModels(available:{ _ in true },run:{ _,reply in replies.append(reply); return {} })
        models.generate(request,settings:settings) { _ in XCTFail() }
        models.cancel()
        var count = 0
        models.generate(request,settings:settings) { plan in XCTAssertNil(plan); count += 1 }
        replies[0](request.options[0])
        XCTAssertTrue(models.busy)
        replies[1](nil)
        replies[1](request.options[0])
        XCTAssertEqual(count,1)
        XCTAssertFalse(models.busy)
        models.generate(request,settings:settings) { plan in XCTAssertNil(plan); count += 1 }
        replies[2]("unreviewed text")
        XCTAssertEqual(count,2)
    }

    func testNeutralNoiseSilenceAndUncertainSpeech() {
        XCTAssertFalse(EnglishSpeech.usable(Data(count:64000)))
        XCTAssertFalse(EnglishSpeech.usable(Data(repeating:127,count:64000)))
        XCTAssertFalse(EnglishSpeech.hasWords("[music]"))
        XCTAssertFalse(EnglishSpeech.hasWords("(silence)"))
        XCTAssertTrue(EnglishSpeech.hasWords("A cat."))
    }

    private func syntheticDog() throws -> Data {
        let source = try AVAudioFile(forReading:XCTUnwrap(EnglishAudio.english("dog").url))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat:source.processingFormat,frameCapacity:AVAudioFrameCount(source.length)))
        try source.read(into:buffer)
        let signal = try XCTUnwrap(buffer.floatChannelData?[0])
        let ratio = source.processingFormat.sampleRate / 16000
        let samples = (0..<Int(Double(source.length)/ratio)).map {
            Int16(clamping:Int(signal[Int(Double($0)*ratio)] * 32767))
        }
        var pcm = samples.withUnsafeBytes { Data($0) }
        pcm.append(Data(count:32000))
        XCTAssertTrue(EnglishSpeech.usable(pcm))
        return pcm
    }

    func testVoicingIgnoresAccuracyAndStaleRecognition() throws {
        final class FakeInput: EnglishInput {
            var callback: ((Data) -> Void)?
            var starts = 0
            var stops = 0
            func start(_ uid: String, ready: @escaping () -> Void, audio: @escaping (Data) -> Void,
                       failed: @escaping (String) -> Void) {
                starts += 1
                callback = audio
                ready()
            }
            func stop() { stops += 1 }
        }
        let mic = FakeInput()
        var replies = [(String?) -> Void]()
        let models = EnglishModels(permission:{ $0(true) },available:{ _ in true },input:{ mic },
            run:{ _,reply in replies.append(reply); return {} })
        let pcm = try syntheticDog()
        var settings = EnglishSettings()
        settings.captureEnabled = true
        var attempts = 0
        XCTAssertEqual(mic.starts,0)
        models.listen("cat",settings:settings) { attempts += 1 }
        mic.callback?(pcm)
        XCTAssertEqual(mic.stops,1)
        models.cancel()
        replies[0]("dog")
        XCTAssertEqual(attempts,0)
        for result in ["dog","cat","[music]"] {
            models.listen("cat",settings:settings) { attempts += 1 }
            mic.callback?(pcm)
            replies.last?(result)
            replies.last?(result)
        }
        XCTAssertEqual(attempts,2)
        XCTAssertEqual(mic.starts,mic.stops)
    }

    func testDueStoryReturnsWithoutModel() throws {
        var state = EnglishProgress()
        XCTAssertTrue(state.apply(.skipWarmup,at:state.checkpoint))
        for animal in animals { state.apply(.discover(animal),at:state.checkpoint) }
        let request = try XCTUnwrap(EnglishProposal(.stories,known:animals,level:0,seed:0))
        let story = try XCTUnwrap(request.accept(request.options[0]))
        XCTAssertTrue(state.apply(.start(story),at:state.checkpoint))
        let wrong = try XCTUnwrap(story.exercise.tiles.firstIndex { $0.key != "dog" })
        XCTAssertTrue(state.apply(.choose(wrong),at:state.checkpoint))
        XCTAssertTrue(state.apply(.start(EnglishPlan(.listen)),at:state.checkpoint))
        let recommendation = state.recommendation(day:try XCTUnwrap(EnglishProgress.localDay(Date())))
        XCTAssertEqual(recommendation.exercise.target,story.exercise.target)
    }

    func testSpeechDoesNotRequestTranscriptFiles() throws {
        let job = EnglishInference.recognize(try syntheticDog())
        XCTAssertFalse(job.arguments.contains("-otxt"))
        XCTAssertEqual(Array(job.arguments.suffix(4)),["-of","/dev/null","-f","-"])
    }

    func testInstalledModels() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["LEARNREAD_MODEL_TESTS"] == "1")
        XCTAssertTrue(EnglishModel.speech.available)
        XCTAssertTrue(EnglishModel.language.available)
        let pcm = try syntheticDog()
        let speech = expectation(description:"Whisper")
        let stopSpeech = EnglishInference.recognize(pcm).start { output in
            XCTAssertTrue(output?.lowercased().contains("dog") == true)
            speech.fulfill()
        }
        await fulfillment(of:[speech],timeout:7)
        stopSpeech()
        for (game,level,words) in [(EnglishGame.listen,0,["apple","banana"]),(.detective,1,["bed","chair"]),
                                  (.stories,3,["book","pencil"]),(.stories,3,["ball","robot"]),(.stories,3,animals)] {
            let request = try XCTUnwrap(EnglishProposal(game,known:words,level:level,seed:0))
            let generated = expectation(description:game.rawValue)
            let stop = EnglishInference.generate(request).start { result in
                XCTAssertNotNil(result.flatMap(request.accept))
                generated.fulfill()
            }
            await fulfillment(of:[generated],timeout:10)
            stop()
        }
    }

    func testTimeout() async {
        let finished = expectation(description:"timeout")
        let job = EnglishInference(executable:URL(fileURLWithPath:"/bin/sleep"),arguments:["10"],input:nil,timeout:0.1)
        let cancel = job.start { value in
            XCTAssertNil(value)
            finished.fulfill()
        }
        defer { cancel() }
        await fulfillment(of:[finished],timeout:2)
    }
}
