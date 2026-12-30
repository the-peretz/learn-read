import SwiftUI
import ReadingCore

struct EnglishAdventure: View {
    @EnvironmentObject private var library: Library
    @StateObject private var audio = EnglishAudio()
    @State private var sample = false
    @State private var heard: UUID?
    let back: () -> Void

    var body: some View {
        if let progress = library.child.english {
            Group {
                if progress.checkpoint.placement || sample {
                    activity(library.child, progress).modifier(EnglishPracticeTime())
                } else {
                    EnglishMap(child: library.child, progress: progress, audio: audio, back: back, resumeSample: { sample = true })
                }
            }.onDisappear { audio.stop() }
        } else {
            Button("חזרה למפה", action: back)
        }
    }

    private func activity(_ child: Child, _ progress: EnglishProgress) -> some View {
        let step = progress.checkpoint
        let prompt = step.prompt
        let letter = prompt.target.skill == .lowercase
        let show = step.visual || step.helped || step.complete
        let enabled = letter || step.visual || heard == step.round
        let day = EnglishProgress.localDay(Date()) ?? 0
        let reviewing = progress.items[progress.suggestion(day: day).target] != nil
        let nextLabel = reviewing ? "חֲזָרָה עַל מִלָּה  ←" : "נְגַלֶּה מִלָּה חֲדָשָׁה  ←"
        let question = letter ? "אֵיזוֹ אוֹת קְטַנָּה מַתְאִימָה?" :
            prompt.target.skill == .sentence ? "מָה נִתֵּן וּלְמִי?" : "אֵיזוֹ תְּמוּנָה מַתְאִימָה?"
        return VStack(spacing: 20) {
            HStack {
                Button("→  חֲזָרָה לַמַּפָּה", action: { if sample { sample = false; audio.stop() } else { back() } }).keyboardShortcut(.cancelAction)
                Spacer()
                Text("English Adventure").labelTitle(29).environment(\.layoutDirection,.leftToRight)
                Spacer()
                if step.placement {
                    Button("דִּלּוּג עַל הַחִמּוּם") {
                        if library.updateEnglish(child.id, .skipWarmup, at: step) { audio.stop() }
                    }.buttonStyle(Pill(tint:paper,dark:true))
                } else {
                    Text(child.avatar + "  " + child.name).labelTitle(22)
                }
            }
            HStack(spacing: 24) {
                Buddy(icon: child.animal, size: 68, hat: child.worn)
                VStack(spacing: 8) {
                    if step.placement {
                        let index = EnglishCatalog.warmup.firstIndex(of: prompt) ?? 0
                        Text("חִמּוּם  •  \(index + 1) מִתּוֹךְ \(EnglishCatalog.warmup.count)").font(.headline)
                    }
                    Text(step.complete ? "כָּל הַכָּבוֹד!" : question).labelTitle(32)
                }
            }
            VStack(spacing: 18) {
                if letter || show {
                    Text(prompt.cue).labelTitle(child.font)
                        .environment(\.layoutDirection,.leftToRight)
                } else {
                    Image(systemName: "waveform").font(.system(size: child.font)).foregroundStyle(ocean)
                }
                HStack(spacing: 18) {
                    ForEach(choices(step), id: \.self) { id in
                        let highlighted = show && id == prompt.answer
                        Button {
                            if step.complete {
                                replay(child, progress)
                            } else if library.updateEnglish(child.id, .answer(id), at: step) {
                                if id != prompt.answer && child.englishNarration {
                                    audio.play([EnglishAudio.hint(prompt), EnglishAudio.cue(prompt)]) { _ in }
                                } else { audio.stop() }
                            }
                        } label: {
                            EnglishPicture(EnglishCatalog.picture(id),letter ? 82 : prompt.target.skill == .sentence ? 78 : 101)
                                .frame(width: prompt.target.skill == .sentence ? 192 : 143, height: 132)
                                .background(highlighted ? honey : Color.white, in: RoundedRectangle(cornerRadius: 26))
                                .overlay(RoundedRectangle(cornerRadius: 26).stroke(highlighted ? ocean : ocean.opacity(0.2), lineWidth: 4))
                        }.buttonStyle(.plain).modifier(EnglishCelebration(active:highlighted && step.complete)).disabled(!enabled || (step.complete && !highlighted))
                    }
                }.environment(\.layoutDirection,.leftToRight)
                if prompt.target == EnglishTarget("give", .sentence) && !step.visual {
                    HStack(spacing: 16) {
                        listenToExample("the ball", picture: "⚽️")
                        listenToExample("the bone", picture: "🦴")
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .disabled(!enabled)
                }
                if step.visual {
                    Text("נשחק בהתאמה לפי תמונה. להורים — בדקו את השמע ואת הקובץ en-\(prompt.target.id).aiff")
                }
                if show {
                    Text((step.helped && !step.complete ? "נְנַסֶּה יַחַד  •  " : "") + prompt.hint).labelTitle(24)
                } else {
                    Text(enabled ? "בַּחֲרוּ בִּלְחִיצָה" : "לַחֲצוּ עַל הָרַמְקוֹל וְהַקְשִׁיבוּ").font(.title2)
                }
            }.frame(maxWidth: 775).card()
            HStack(spacing: 20) {
                Button {
                    replay(child, progress)
                } label: {
                    Label("הַאֲזָנָה", systemImage: "speaker.wave.2.fill")
                }.buttonStyle(Pill(tint:honey,dark:true))
                if step.complete {
                    Button(step.placement ? "הַבָּא  ←" : nextLabel) {
                        if library.updateEnglish(child.id, .next, at: step) { audio.stop() }
                    }.keyboardShortcut(.defaultAction)
                } else {
                    Button("עֶזְרָה בְּעִבְרִית") {
                        if step.helped || library.updateEnglish(child.id, .help, at: step) {
                            if let current = library.child.english { replay(child, current) }
                        }
                    }.buttonStyle(Pill(tint:paper,dark:true))
                }
            }
        }
        .padding(30)
        .onChange(of: step.round, initial: true) { _, _ in
            audio.stop()
            if child.englishNarration { replay(child, progress) }
        }
    }

    private func listenToExample(_ phrase: String, picture: String) -> some View {
        Button {
            audio.play([EnglishAudio.english(phrase)]) { _ in }
        } label: {
            HStack(spacing: 9) {
                Image(systemName: "speaker.wave.2.fill")
                EnglishPicture(picture, 30)
                Text(phrase).font(.system(size: 21, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(ocean)
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(ocean.opacity(0.10), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Listen to \(phrase)")
        .help("האזנה בלבד, בלי לבחור תשובה")
    }

    private func choices(_ step: EnglishCheckpoint) -> [String] {
        let ids = step.prompt.choices
        let offset = Int(step.round.uuid.0) % ids.count
        return Array(ids.dropFirst(offset) + ids.prefix(offset))
    }

    private func replay(_ child: Child, _ progress: EnglishProgress) {
        let step = progress.checkpoint
        let prompt = step.prompt
        var clips = [EnglishAudio.cue(prompt)]
        if step.helped || step.complete {
            clips.insert(EnglishAudio.hint(prompt), at: 0)
        } else if !step.placement && progress.guidanceLevel(prompt.target.skill) == 0 {
            clips.insert(EnglishAudio.guide, at: 0)
        }
        audio.play(clips) { success in
            guard library.child.id == child.id, library.child.english?.checkpoint == step else { return }
            if success { heard = step.round }
            else if !step.complete { library.updateEnglish(child.id, .visual, at: step) }
        }
    }
}

struct EnglishPracticeTime: ViewModifier {
    @EnvironmentObject private var library: Library
    @Environment(\.scenePhase) private var phase
    func body(content: Content) -> some View {
        content.onChange(of:phase,initial:true) { _, next in library.practiceActive(next == .active) }
            .onDisappear { library.practiceActive(false) }
    }
}
