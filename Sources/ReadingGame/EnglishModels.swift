import Foundation
import Combine
import ReadingCore

enum EnglishSpeech {
    static func usable(_ pcm: Data) -> Bool {
        guard (16000...160000).contains(pcm.count), pcm.count.isMultiple(of:2) else { return false }
        var endpoint = ReadingEndpoint()
        _ = endpoint.append(pcm,pauseFrames:18)
        guard endpoint.phase == .pause else { return false }
        // Reject clipping and steady noise even when the endpoint fired.
        var levels: [Double] = []
        var clipped = 0
        pcm.withUnsafeBytes { samples in
            for offset in stride(from:0,through:pcm.count-1600,by:1600) {
                var power = 0.0
                for index in stride(from:offset,to:offset+1600,by:2) {
                    let value = Double(samples.loadUnaligned(fromByteOffset:index,as:Int16.self))/32768
                    if abs(value) > 0.99 { clipped += 1 }
                    power += value * value
                }
                levels.append(10 * log10(max(power/800,1e-9)))
            }
        }
        levels.sort()
        let peak = levels[levels.count-2]
        let background = levels[levels.count/10]
        return clipped < 16 && peak > -43 && background < -35 && peak - background >= 10
    }

    static func hasWords(_ text: String) -> Bool {
        !text.contains(where:{ "[]()♪".contains($0) }) && text.contains { $0.isASCII && $0.isLetter }
    }
}

protocol EnglishInput: AnyObject {
    func start(_ uid: String, ready: @escaping () -> Void, audio: @escaping (Data) -> Void, failed: @escaping (String) -> Void)
    func stop()
}

extension MicStream: EnglishInput {}

@MainActor final class EnglishModels: ObservableObject {
    typealias Run = (EnglishInference,@escaping (String?) -> Void) -> () -> Void
    @Published private(set) var busy = false
    @Published private(set) var message = ""
    private let permission: @MainActor (@escaping (Bool) -> Void) -> Void
    private let available: (EnglishModel) -> Bool
    private let run: Run
    private var token: UUID?
    private var stopJob: (() -> Void)?
    private var deadline: DispatchWorkItem?
    private let input: () -> EnglishInput
    private var stream: EnglishInput?
    private var pcm = Data()
    private var endpoint = ReadingEndpoint()
    private let pressure = DispatchSource.makeMemoryPressureSource(eventMask:[.normal,.warning,.critical],queue:.main)
    private var constrained = false
    private var fallback: (() -> Void)?

    init(permission: @escaping @MainActor (@escaping (Bool) -> Void) -> Void = { reply in
            MicrophonePermission.shared.ensure(reply)
         }, available: @escaping (EnglishModel) -> Bool = { $0.available },
         input: @escaping () -> EnglishInput = { MicStream() },
         run: @escaping Run = { $0.start($1) }) {
        self.permission = permission
        self.available = available
        self.run = run
        self.input = input
        pressure.setEventHandler { [weak self] in
            guard let self else { return }
            self.constrained = !self.pressure.data.contains(.normal)
            if self.constrained && self.busy {
                let resume = self.fallback
                self.cancel()
                resume?()
            }
        }
        pressure.resume()
    }

    func cancel() {
        token = nil
        fallback = nil
        stopJob?()
        stopJob = nil
        deadline?.cancel()
        deadline = nil
        stream?.stop()
        stream = nil
        pcm = Data()
        endpoint = ReadingEndpoint()
        busy = false
        message = ""
    }

    func generate(_ proposal: EnglishProposal, settings: EnglishSettings, done: @escaping (EnglishPlan?) -> Void) {
        cancel()
        guard settings.generationEnabled else { return }
        guard !constrained, available(.language) else { done(nil); return }
        let id = UUID()
        token = id
        busy = true
        message = "מכינים משימה אישית…"
        fallback = { done(nil) }
        stopJob = run(.generate(proposal)) { [weak self] result in
            guard let self, self.token == id else { return }
            self.cancel()
            done(result.flatMap(proposal.accept))
        }
    }

    func listen(_ target: String, settings: EnglishSettings, voiced: @escaping () -> Void) {
        cancel()
        guard settings.captureEnabled else { return }
        guard !constrained, available(.speech) else { unavailable(); return }
        let id = UUID()
        token = id
        busy = true
        message = "מכינים את המיקרופון…"
        permission { [weak self] allowed in
            guard let self, self.token == id else { return }
            guard allowed else { self.unavailable(); return }
            self.capture(id,target:target,voiced:voiced)
        }
    }

    private func unavailable() {
        cancel()
        message = "אפשר להקשיב ולחזור בקול בלי מיקרופון"
    }

    private func capture(_ id: UUID, target: String, voiced: @escaping () -> Void) {
        let mic = input()
        stream = mic
        let limit = DispatchWorkItem { [weak self] in
            if self?.token == id && self?.stream != nil { self?.unavailable() }
        }
        deadline = limit
        DispatchQueue.main.asyncAfter(deadline:.now()+8,execute:limit)
        let uid = UserDefaults.standard.string(forKey:MicOption.key) ?? ""
        mic.start(uid,ready:{ [weak self] in
            if self?.token == id { self?.message = "🎙️ עכשיו אפשר לדבר" }
        },audio:{ [weak self] chunk in
            guard let self, self.token == id, self.stream != nil else { return }
            self.pcm.append(chunk)
            let paused = self.endpoint.append(chunk,pauseFrames:18)
            guard paused || self.pcm.count >= 160000 else { return }
            self.stream?.stop()
            self.stream = nil
            self.deadline?.cancel()
            let bytes = self.pcm
            self.pcm = Data()
            guard EnglishSpeech.usable(bytes) else {
                self.cancel()
                self.message = "נקשיב שוב? אפשר לנסות עוד פעם"
                return
            }
            self.message = "מקשיבים לניסיון…"
            self.stopJob = self.run(.recognize(bytes)) { [weak self] result in
                guard let self, self.token == id else { return }
                self.cancel()
                guard let result, EnglishSpeech.hasWords(result) else {
                    self.message = "נקשיב שוב? אפשר לנסות עוד פעם"
                    return
                }
                let words = result.lowercased().split { !$0.isLetter }
                self.message = words.contains(Substring(target)) ? "איזה יופי שניסית!" : "תודה שניסית! אפשר להקשיב שוב"
                voiced()
            }
        },failed:{ [weak self] _ in
            if self?.token == id && self?.stream != nil { self?.unavailable() }
        })
    }
}
