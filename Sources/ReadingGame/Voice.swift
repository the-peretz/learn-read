import AVFoundation
import Foundation
import os
import ReadingCore

final class LocalJob {
    static let embeddedRuntime = Bundle.main.resourceURL.map { $0.appending(path:"Runtime",directoryHint:.isDirectory) }
        .flatMap { FileManager.default.isExecutableFile(atPath:$0.appending(path:"bin/python").path) ? $0 : nil }
    static let runtime = embeddedRuntime ?? URL.applicationSupportDirectory
        .appendingPathComponent("local.learnread.game/Runtime", isDirectory:true)
    private let process = Process()
    private let input = Pipe()
    private let serial = DispatchQueue(label: "reading.send")
    private var completed = false
    var receive: ([String:String]) -> Void = { _ in }

    init(isolatedLetter: Bool = false) throws {
        guard let worker = Bundle.main.url(forResource:"worker", withExtension:"py") else {
            throw CocoaError(.fileNoSuchFile)
        }
        // Never launch in the source checkout (which may be in Documents).
        process.currentDirectoryURL = Self.runtime
        process.executableURL = Self.runtime.appendingPathComponent("bin/python")
        process.arguments = ["-I","-B","-u",worker.path,"--app-runtime"] + (isolatedLetter ? ["--letter"] : [])
        process.standardInput = input
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var pending = Data()
            while true {
                let chunk = output.fileHandleForReading.availableData
                if chunk.isEmpty { break }
                pending.append(chunk)
                while let n = pending.firstIndex(of: 10) {
                    let line = pending[..<n]
                    if let obj = try? JSONSerialization.jsonObject(with: line) as? [String:Any] {
                        let fields = obj.compactMapValues { $0 as? String }
                        DispatchQueue.main.async { [weak self] in self?.deliver(fields) }
                    }
                    pending.removeSubrange(...n)
                }
            }
            DispatchQueue.main.async { [weak self] in self?.deliver(["error":"מנוע הקריאה נסגר. אפשר לנסות שוב."]) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now()+240) { [weak self] in
            self?.deliver(["error":"זמן ההמתנה הסתיים. אפשר לנסות שוב."])
            self?.cancel()
        }
    }
    private func deliver(_ message: [String:String]) {
        if completed { return }
        if message["partial"] == nil { completed = true }
        receive(message)
    }
    func send(_ object: [String:Any], end: Bool = false) {
        serial.async { [weak self] in
            guard let self, let data = try? JSONSerialization.data(withJSONObject: object) else { return }
            try? input.fileHandleForWriting.write(contentsOf: data + Data([10]))
            if end { try? input.fileHandleForWriting.close() }
        }
    }
    func cancel() {
        completed = true
        if process.isRunning { process.terminate() }
    }
    deinit { if process.isRunning { process.terminate() } }
}

private let guideLog = Logger(subsystem:"local.learnread.game",category:"guide")

enum GuideClips {
    static let files: [String:String] = {
        guard let index = Bundle.main.url(forResource:"index",withExtension:"json",subdirectory:"Noa") else {
            guideLog.fault("Noa/index.json is missing from the bundle")
            return [:]
        }
        let data: Data
        do { data = try Data(contentsOf:index) } catch {
            guideLog.fault("Noa/index.json is unreadable: \(error.localizedDescription,privacy:.public)")
            return [:]
        }
        do { return try JSONDecoder().decode([String:String].self,from:data) } catch {
            guideLog.fault("Noa/index.json is undecodable: \(error.localizedDescription,privacy:.public)")
            return [:]
        }
    }()

    static func url(_ text:String) -> URL? {
        guard let file = files[text] else { return nil }
        return Bundle.main.url(forResource:file,withExtension:nil,subdirectory:"Noa")
    }

    // Decode the whole cue before starting output. Keep the device active
    // through a short silent lead-in and across the original sentence pauses.
    static func audio(_ words: [String]) throws -> Data {
        let rate = 22_050
        var samples = Data(count:2 * (rate / 3))
        for text in words {
            guard let source = url(text) else { throw CocoaError(.fileNoSuchFile) }
            let file = try AVAudioFile(forReading:source,commonFormat:.pcmFormatInt16,interleaved:false)
            let format = file.processingFormat
            guard format.sampleRate == Double(rate), format.channelCount == 1,
                  file.length > 0, let frames = AVAudioFrameCount(exactly:file.length),
                  let buffer = AVAudioPCMBuffer(pcmFormat:format,frameCapacity:frames)
            else { throw CocoaError(.fileReadCorruptFile) }
            try file.read(into:buffer)
            guard buffer.frameLength == frames, let channel = buffer.int16ChannelData?[0]
            else { throw CocoaError(.fileReadCorruptFile) }
            samples.append(UnsafeBufferPointer(start:channel,count:Int(frames)))
        }
        // Mono, signed 16-bit PCM WAV.
        let bytes = UInt32(samples.count)
        var data = Data("RIFF".utf8)
        func append<T:FixedWidthInteger>(_ i:T) { withUnsafeBytes(of:i.littleEndian){data.append(contentsOf:$0)} }
        append(bytes+36); data.append(Data("WAVEfmt ".utf8)); append(UInt32(16))
        append(UInt16(1)); append(UInt16(1)); append(UInt32(rate)); append(UInt32(rate*2))
        append(UInt16(2)); append(UInt16(16)); data.append(Data("data".utf8)); append(bytes)
        data.append(samples)
        return data
    }

}

final class Voice: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var listening = false
    @Published var waiting = false
    @Published private(set) var starting = false
    @Published private(set) var phase = ReadingEndpoint.Phase.quiet
    @Published private(set) var level = 0.0
    private var endpoint = ReadingEndpoint()
    private var prompt = ""
    private var pendingSubmit = false
    private var sentencePause = 175
    private(set) var lastPause = 0
    @Published var spoken = ""
    @Published var error = ""
    @Published var playing = false
    private var id = UUID()
    private var microphone: MicStream?
    private var worker: LocalJob?
    private var reference = Data()
    private var nameReference = Data()
    private var completeName = true
    private let nameSynth = AVSpeechSynthesizer()
    private var completeReference = false
    private let synth = AVSpeechSynthesizer()
    private let modelVoice = AVSpeechSynthesisVoice(language: "he-IL")
    private var player: AVSpeechSynthesizer?
    private(set) var clip: AVAudioPlayer?
    private var currentGuide: [String] = []
    private var second = false
    private var monitor: Timer?
    private var captureWatchdog: Timer?

    private func utterance(_ text: String) -> AVSpeechUtterance {
        let u = AVSpeechUtterance(string: text)
        u.voice = modelVoice
        u.rate = 0.41
        u.postUtteranceDelay = 0.16
        return u
    }
    func guide(_ words: [String]) {
        guard !listening, !waiting, !starting, !words.isEmpty else { return }
        guard words != currentGuide else { return }
        stop()
        do {
            let next = try AVAudioPlayer(data:GuideClips.audio(words))
            next.delegate = self
            clip = next
            currentGuide = words
            playing = true
            if next.prepareToPlay() && next.play() { return }
            guideLog.error("Cannot start guide playback")
        } catch {
            guideLog.error("Cannot prepare guide: \(error.localizedDescription,privacy:.private)")
        }
        speak(words)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard clip === player else { return }
        guard flag else {
            guideLog.error("Guide did not finish")
            speak(currentGuide)
            return
        }
        clip = nil
        currentGuide.removeAll()
        playing = false
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        guard clip === player else { return }
        guideLog.error("Guide failed to decode")
        speak(currentGuide)
    }

    func speak(_ words: [String]) {
        stop()
        let p = AVSpeechSynthesizer()
        player = p
        playing = true
        for word in words { p.speak(utterance(word)) }
        monitor = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self, weak p] t in
            if p?.isSpeaking != true {
                self?.playing = false
                t.invalidate()
            }
        }
    }
    private func stopMic() {
        captureWatchdog?.invalidate()
        captureWatchdog = nil
        microphone?.stop()
        microphone = nil
        listening = false
    }
    func stop() {
        id = UUID()
        monitor?.invalidate()
        monitor = nil
        clip?.delegate = nil
        clip?.stop()
        clip = nil
        currentGuide.removeAll()
        player?.stopSpeaking(at: .immediate)
        synth.stopSpeaking(at: .immediate)
        nameSynth.stopSpeaking(at: .immediate)
        playing = false
        stopMic()
        worker?.cancel()
        worker = nil
        reference.removeAll()
        nameReference.removeAll()
        completeName = true
        completeReference = false
        endpoint = ReadingEndpoint()
        phase = .quiet
        level = 0
        pendingSubmit = false
        spoken = ""
        error = ""
        waiting = false
        starting = false
    }
    private static let pcm = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
    static func convert(_ buffer: AVAudioPCMBuffer, using converter: AVAudioConverter) -> Data? {
        let n = AVAudioFrameCount(Double(buffer.frameLength) * 16000 / buffer.format.sampleRate + 256)
        guard let result = AVAudioPCMBuffer(pcmFormat: pcm, frameCapacity: n) else { return nil }
        var given = false
        var failure: NSError?
        let status = converter.convert(to: result, error: &failure) { _, inputStatus in
            inputStatus.pointee = given ? .noDataNow : .haveData
            if given { return nil }
            given = true
            return buffer
        }
        guard status != .error, result.frameLength > 0, let bytes = result.int16ChannelData else { return nil }
        return Data(bytes: bytes[0], count: Int(result.frameLength)*2)
    }
    @MainActor func start(_ text: String, second: Bool, sentencePause: Int = 175, result: @escaping ([String:String])->Void) {
        stop()
        self.sentencePause = ReadingPace.limit(previous:sentencePause,retrying:false)
        starting = true
        waiting = true
        let token = id
        MicrophonePermission.shared.ensure { [weak self] ok in
            guard let self, self.id == token else { return }
            guard ok else {
                self.starting = false
                self.waiting = false
                self.error = "יש לאפשר גישה למיקרופון בהגדרות הפרטיות של המק."
                return
            }
            self.listen(text, second:second, result:result)
        }
    }
    // Both live capture and offline regression clips enter through this path.
    func prepare(_ text:String, second:Bool, result:@escaping ([String:String])->Void) throws {
        let token = id
        self.second = second
        prompt = text
        let job = try LocalJob(isolatedLetter:second && LetterEval.name(text) != nil)
        worker = job
        job.receive = { [weak self] message in
            guard let self, self.id == token else { return }
            if let partial = message["partial"] { self.spoken = partial; return }
            self.stop()
            if let err = message["error"] { self.error = err }
            else if message["final"] != nil { result(message) }
            else { self.error = "לא התקבלה תשובה ממנוע הקריאה." }
        }
        render(text,with:synth,token:token,name:false)
        if let name = LetterEval.name(text) {
            completeName = false
            render(name,with:nameSynth,token:token,name:true)
        }
    }

    var progress: Int {
        if LetterEval.matchesPhrase(prompt,spoken:spoken) { return 3 }
        return Alignment.prefix(prompt,spoken)
    }

    func consume(_ data:Data) {
        guard listening else { return }
        worker?.send(["pcm":data.base64EncodedString()])
        let pause: Int
        if LetterEval.name(prompt) != nil { pause = 32 }
        else if !prompt.contains(" ") || Alignment.full(prompt,spoken) || LetterEval.matchesPhrase(prompt,spoken:spoken) { pause = 55 }
        else { pause = sentencePause }
        let done = endpoint.append(data,pauseFrames:pause)
        if phase != endpoint.phase { phase = endpoint.phase }
        if abs(level-endpoint.level) > 0.025 { level = endpoint.level }
        if done { finish() }
    }

    private func listen(_ text:String, second:Bool, result:@escaping ([String:String])->Void) {
        let token = id
        do {
            try prepare(text,second:second,result:result)
            let mic = MicStream()
            microphone = mic
            let uid = UserDefaults.standard.string(forKey: MicOption.key) ?? ""
            mic.start(uid,ready:{ [weak self] in
                guard let self, self.id == token else { return }
                self.starting = false
                self.listening = true
                self.waiting = false
                self.captureWatchdog = Timer.scheduledTimer(withTimeInterval:1,repeats:true) { [weak self] timer in
                    guard let self, self.id == token, self.listening else { timer.invalidate(); return }
                    if self.microphone?.interrupted == true {
                        self.stop()
                        self.error = "זרם השמע נקטע. נבדוק את המיקרופון וננסה שוב."
                    }
                }
            },audio:{ [weak self] data in
                guard let self, self.id == token else { return }
                self.consume(data)
            },failed:{ [weak self] message in
                guard let self, self.id == token else { return }
                self.stop()
                self.error = message
            })
            DispatchQueue.main.asyncAfter(deadline: .now()+180) { [weak self] in
                if self?.id == token, self?.listening == true { self?.finish() }
            }
        } catch {
            stop()
            self.error = "לא ניתן להפעיל את המיקרופון או את המודל המקומי. כדאי לבדוק את ההתקנה."
        }
    }
    private func render(_ text:String, with speaker:AVSpeechSynthesizer, token:UUID, name:Bool) {
        var converter: AVAudioConverter?
        var rendered = false
        var finished = false
        speaker.write(utterance(text)) { [weak self] audio in
            guard !finished, let b = audio as? AVAudioPCMBuffer else { return }
            if b.frameLength == 0 {
                // Some voices send more than one empty buffer per utterance.
                guard rendered else { return }
                finished = true
                DispatchQueue.main.async {
                    guard let self, self.id == token else { return }
                    if name { self.completeName = true } else { self.completeReference = true }
                    if self.completeReference && self.completeName { self.submit() }
                }
                return
            }
            if converter == nil { converter = AVAudioConverter(from:b.format,to:Voice.pcm) }
            guard let converter,
                  let data = Voice.convert(b,using:converter) else { return }
            rendered = true
            DispatchQueue.main.async {
                guard let self, self.id == token else { return }
                if name { self.nameReference.append(data) } else { self.reference.append(data) }
            }
        }
    }
    func finish() {
        guard listening else { return }
        lastPause = endpoint.longestPause
        stopMic()
        waiting = true
        let token = id
        pendingSubmit = true
        if completeReference && completeName { submit() }
        else {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.75) { [weak self] in
                if self?.id == token { self?.submit() }
            }
        }
    }
    private func submit() {
        guard pendingSubmit else { return }
        pendingSubmit = false
        worker?.send(["end":true,"second":second,"reference":completeReference ? reference.base64EncodedString() : "",
                      "nameReference":completeName ? nameReference.base64EncodedString() : ""],end:true)
    }
}
