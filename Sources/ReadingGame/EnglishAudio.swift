import AVFoundation
import ReadingCore

/// Each play owns its utterance and fallback player. Old delegate callbacks
/// cannot finish a later play, even if it repeats the same text.
@MainActor final class EnglishAudio: NSObject, ObservableObject, @preconcurrency AVSpeechSynthesizerDelegate, @preconcurrency AVAudioPlayerDelegate {
    struct Clip {
        let text: String
        let language: String
        let url: URL?

        var prefersNarration: Bool {
            if language == "he-IL" { return url?.pathExtension == "m4a" }
            return language == "en-US" && url != nil && EnglishAudio.pacedPhrases[text] != nil
        }
    }

    // The sentence and the comparison buttons share the same recording of "the ball".
    nonisolated private static let pacedPhrases = [
        "Give the dog the ball.": "en-give",
        "the ball": "en-the-ball",
        "the bone": "en-the-bone"
    ]

    private static func recording(_ text: String, hebrew: Bool) -> URL? {
        if !hebrew, let name = pacedPhrases[text] {
            return Bundle.main.url(forResource:name,withExtension:"aiff",subdirectory:"English")
        }
        let prompts = EnglishCatalog.warmup + EnglishCatalog.practice
        guard let prompt = prompts.first(where: { (hebrew ? $0.hint : $0.cue) == text }) else { return nil }
        let name = (hebrew ? "he-" : "en-") + prompt.target.id
        return Bundle.main.url(forResource:name,withExtension:"aiff",subdirectory:"English")
    }

    static func english(_ text: String) -> Clip {
        Clip(text:text,language:"en-US",url:recording(text,hebrew:false))
    }

    static func hebrew(_ text: String) -> Clip {
        Clip(text: text, language: "he-IL", url: GuideClips.url(text) ?? recording(text,hebrew:true))
    }

    static func sound(_ letter: String, _ index: Int) -> Clip {
        let name = "phonics-\(letter)-\(index)"
        return Clip(text: name, language: "",
                    url: Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "English"))
    }

    static func cue(_ prompt: EnglishPrompt) -> Clip { english(prompt.cue) }
    static func hint(_ prompt: EnglishPrompt) -> Clip { hebrew(prompt.hint) }

    static let guide = hebrew("איזה יופי! עכשיו נבחר את התמונה המתאימה.")

    private let synth = AVSpeechSynthesizer()
    private var active: AVSpeechUtterance?
    private var player: AVAudioPlayer?
    private var pending: [Clip] = []
    private var completion: ((Bool) -> Void)?
    private var deadline: DispatchWorkItem?

    func stop() {
        completion = nil
        deadline?.cancel()
        pending.removeAll()
        active = nil
        player?.stop()
        player = nil
        synth.stopSpeaking(at: .immediate)
    }

    func play(_ clips: [Clip], completion: @escaping (Bool) -> Void) {
        stop()
        guard !clips.isEmpty else { completion(false); return }
        pending = clips
        self.completion = completion
        advance()
    }

    private func advance() {
        deadline?.cancel()
        guard let clip = pending.first else { finish(true); return }
        if clip.prefersNarration || clip.language.isEmpty {
            if playRecording() { return }
            if clip.language.isEmpty { played(false); return }
        }
        guard let voice = AVSpeechSynthesisVoice(language: clip.language),
              voice.language.hasPrefix(String(clip.language.prefix(2))) else { fallback(); return }
        let utterance = AVSpeechUtterance(string: clip.text)
        utterance.voice = voice
        let sentence = clip.language == "en-US" && clip.text.split(separator: " ").count >= 3
        utterance.rate = sentence ? 0.35 : 0.40
        active = utterance
        synth.delegate = self
        synth.speak(utterance)
        let timeout = DispatchWorkItem { [weak self] in
            guard let self, self.active === utterance else { return }
            self.active = nil
            self.synth.stopSpeaking(at: .immediate)
            self.fallback()
        }
        deadline = timeout
        let secondsPerCharacter = sentence ? 0.21 : 0.16
        DispatchQueue.main.asyncAfter(deadline: .now() + max(7, Double(clip.text.count) * secondsPerCharacter), execute: timeout)
    }

    private func fallback() {
        // Preferred recordings have already been attempted before synthesis.
        if pending.first?.prefersNarration == true || !playRecording() { played(false) }
    }

    private func playRecording() -> Bool {
        deadline?.cancel()
        guard let url = pending.first?.url, let audio = try? AVAudioPlayer(contentsOf: url) else { return false }
        player = audio
        audio.delegate = self
        guard audio.play() else { player = nil; return false }
        let timeout = DispatchWorkItem { [weak self] in
            guard let self, self.player === audio else { return }
            audio.stop()
            self.played(false)
        }
        deadline = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + audio.duration + 2, execute: timeout)
        return true
    }

    private func played(_ success: Bool) {
        player = nil
        active = nil
        // Only a Hebrew introduction is optional. In a letter demonstration
        // the name, phoneme and example all have to play.
        if !success && (pending.count == 1 || pending.first?.language != "he-IL") {
            finish(false)
            return
        }
        pending.removeFirst()
        advance()
    }

    private func finish(_ success: Bool) {
        deadline?.cancel()
        let done = completion
        completion = nil
        done?(success)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        guard active === utterance else { return }
        played(true)
    }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        guard active === utterance else { return }
        active = nil
        fallback()
    }
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard self.player === player else { return }
        played(flag)
    }
}
