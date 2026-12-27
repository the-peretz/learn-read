import SwiftUI
import AVFoundation
import UniformTypeIdentifiers
import ReadingCore

private struct ReadingSummary {
    var seconds = 0.0
    var successful = 0
    var evaluated = 0
    var parent = 0
    var unsure = 0
    var sentenceTime = 0.0
    var sentenceWords = 0

    init(_ entries: [LogEntry]) {
        for entry in entries {
            switch entry.status {
            case "parent": parent += 1
            case "unsure": unsure += 1
            case "pass", "retry":
                if entry.first {
                    evaluated += 1
                    if entry.status == "pass" { successful += 1 }
                }
                if entry.status == "pass", entry.seconds > 0, entry.words > 1,
                   ReadingCore.Alignment.words(entry.target).count == entry.words {
                    sentenceTime += entry.seconds
                    sentenceWords += entry.words
                }
            default: continue
            }
            seconds += max(0, entry.seconds)
        }
    }

    var minutes: String {
        seconds > 0 ? String(format: "%.1f", seconds / 60) : "אין נתונים"
    }
    var accuracy: String {
        evaluated > 0 ? "\(Int((100 * Double(successful) / Double(evaluated)).rounded()))%" : "אין נתונים"
    }
    var speed: String {
        sentenceTime > 0 ? String(format: "%.0f", Double(sentenceWords) * 60 / sentenceTime) : "אין נתונים"
    }
}

struct Parents: View {
    @EnvironmentObject var library: Library
    @Environment(\.dismiss) private var dismiss
    @StateObject private var voice = Voice()
    @State private var tab = 0
    @State private var title = ""
    @State private var draft = ""
    @State private var approved = false
    @State private var source: NSImage?
    @State private var job: LocalJob?
    @State private var notice = ""
    @State private var previewed = false
    private var child: Child { library.child }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("\(child.avatar)  אזור ההורים של \(child.name)").labelTitle(26)
                Spacer()
                Button("חזרה למשחק") { dismiss() }.buttonStyle(Pill())
            }
            Picker("אזור", selection: $tab) {
                Text("דוח קריאה").tag(0)
                Text("מילים לתרגול").tag(1)
                Text("קטעים אישיים").tag(2)
                Text("הגדרות").tag(3)
                Text("אנגלית").tag(4)
            }.labelsHidden().pickerStyle(.segmented).controlSize(.large)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch tab {
                    case 0: report
                    case 1: practice
                    case 2: editor
                    case 4: EnglishParents(child:child)
                    default: settings
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
            }.scrollClipDisabled(false)
        }
        .padding(24).frame(width: 820, height: 620)
        .background(Scenery(world: 0)).foregroundStyle(ink).tint(ocean)
        .environment(\.layoutDirection, .rightToLeft).preferredColorScheme(.light)
        .onChange(of: tab) {
            if voice.playing { previewed = false; approved = false }
            voice.stop()
        }
        .onChange(of: draft) {
            approved = false
            previewed = false
            voice.stop()
        }
        .onDisappear { voice.stop(); job?.cancel(); job = nil; source = nil }
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(spacing: 5) {
            Text(value).font(.title2.bold()).foregroundStyle(ocean)
            Text(label).font(.callout)
        }.frame(maxWidth: .infinity)
    }

    private var report: some View {
        let summary = ReadingSummary(child.log)
        let index = child.journey.story
        let world = Book.all[min(index, Book.all.count - 1)].world
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let days = (-6...0).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let times = days.map { day in
            ReadingSummary(child.log.filter { calendar.isDate($0.date, inSameDayAs: day) }).seconds
        }
        let goal = Double(child.goal) * 60
        let week = calendar.date(byAdding:.day,value:-6,to:today) ?? today
        let previous = calendar.date(byAdding:.day,value:-7,to:week) ?? today
        let priorMinutes = child.log.filter { $0.date >= previous && $0.date < week }.reduce(0.0) { $0 + $1.seconds } / 60
        let currentMinutes = times.reduce(0,+)/60
        let scale = max(goal, times.max() ?? 0, 1)
        return VStack(spacing: 18) {
            HStack {
                Text(symbols[world]).font(.largeTitle)
                Text(index < Book.all.count ? worlds[world] : "המסע הושלם").labelTitle(24)
                Spacer()
                Text("קטעים שהושלמו במסע  ·  \(max(0, index - child.start))").font(.headline)
            }
            HStack {
                metric("דקות קריאה", summary.minutes)
                metric("דיוק בניסיון ראשון", summary.accuracy)
                metric("מילים בדקה במשפטים", summary.speed)
            }
            Divider()
            HStack {
                Text("דקות קריאה בשבעת הימים האחרונים").labelTitle(19)
                Spacer()
                Text("יעד יומי  ·  \(child.goal) דקות")
            }
            HStack(alignment: .bottom) {
                ForEach(days.indices, id: \.self) { i in
                    VStack(spacing: 6) {
                        Text(times[i] == 0 ? "–" : String(format: "%.1f", times[i] / 60))
                        Capsule().fill(times[i] >= goal ? honey : ocean)
                            .frame(width: 32, height: max(2, 86 * times[i] / scale))
                        Text(i == days.count - 1 ? "היום" : days[i].formatted(.dateTime.day().month(.twoDigits)))
                    }.frame(maxWidth: .infinity)
                }
            }
            Divider()
            HStack {
                metric("אישורי הורה", String(summary.parent))
                metric("ניסיונות ללא הכרעה", String(summary.unsure))
            }
            if let checks = child.inputChecks, !checks.isEmpty {
                VStack(alignment:.leading,spacing:7) {
                    Text("איכות ההקלטה ב־\(checks.count) הניסיונות האחרונים").labelTitle(19)
                    Text(InputCheck.allCases.compactMap { check -> String? in
                        let count = checks.filter { $0 == check }.count
                        return count == 0 ? nil : "\(check.label)  \(count)"
                    }.joined(separator:"   •   ")).font(.body.bold())
                    Text("האיכות נבדקת לפני הערכת הקריאה. נשמרות רק קטגוריות, בלי הקול או התמלול.").font(.callout)
                }
            }
            Text(String(format:"השבוע %.1f דקות קריאה לעומת %.1f בשבוע הקודם",currentMinutes,priorMinutes)).font(.callout.bold())
            Text("הדיוק מבוסס על \(summary.evaluated) ניסיונות ראשונים שניתן להעריך. הקצב מחושב רק בקריאות מוצלחות של משפטים שלמים.")
                .font(.callout)
        }.card()
    }

    private var practice: some View {
        let words = child.mistakes.filter { $0.value > 0 }.keys.sorted {
            let a = child.mistakes[$0, default: 0], b = child.mistakes[$1, default: 0]
            return a == b ? $0 < $1 : a > b
        }
        return LazyVStack(alignment: .leading, spacing: 14) {
            Text("מילים שכדאי לקרוא שוב").labelTitle(22)
            if words.isEmpty { Text("עדיין אין מילים לתרגול חוזר.") }
            ForEach(words, id: \.self) { word in
                HStack {
                    Text(word).labelTitle(28)
                    Spacer()
                    Text("טעויות שזוהו  ·  \(child.mistakes[word, default: 0])")
                    Button("השמעה") { voice.speak([word]) }.buttonStyle(Pill())
                }
                Divider()
            }
        }.card()
    }

    private func setting<T>(_ path: WritableKeyPath<Child, T>) -> Binding<T> {
        Binding(get: { child[keyPath: path] }, set: { value in
            library.change { $0[keyPath: path] = value }
        })
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 24) {
            Stepper("יעד יומי  ·  \(child.goal) דקות", value: setting(\.goal), in: 1...60)
            Stepper("גודל הכתב  ·  \(Int(child.font))", value: setting(\.font), in: 32...80, step: 2)
            Text("אֲנִי בַּמַּסָּע").labelTitle(child.font).frame(maxWidth: .infinity)
            Divider()
            Toggle("הוראות קוליות אוטומטיות בעברית", isOn: Binding(
                get: { child.guidesEnabled },
                set: { enabled in library.change { $0.automaticGuide = enabled } }
            ))
            Toggle("אפקטים קוליים", isOn: setting(\.sounds))
            Toggle("מוזיקת רקע", isOn: setting(\.music))
            Divider()
            Text("התאמת זיהוי אותיות").labelTitle(20)
            Text("סימון הניסיון כנכון להתאמה אישית בשני אישורי הורה מאפשר לקבל את אותו דפוס זיהוי גבולי בפרופיל הזה. נשמרים מונים בלבד, ללא קול או תמלול.").font(.callout)
            let counts = (child.letterFeedback ?? [:]).filter { $0.key.hasPrefix("v2:") }
            Text("דפוסים שנלמדו: \(counts.values.filter { $0 >= 2 }.count)   •   בהמתנה לאישור נוסף: \(counts.values.filter { $0 == 1 }.count)").font(.callout)
            Button("איפוס התאמות האותיות") { library.change { $0.letterFeedback = nil } }.disabled(counts.isEmpty)
        }.toggleStyle(.switch).font(.title3).card()
    }

    private var sentences: [String] {
        var result = [String]()
        var buffer = ""
        func flush() {
            let line = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
            if !line.isEmpty { result.append(line) }
            buffer = ""
        }
        for c in draft {
            if c.isNewline { flush(); continue }
            if let previous = buffer.last, ".?!…".contains(previous), !c.isPunctuation { flush() }
            buffer.append(c)
        }
        flush()
        return result
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("שם הקטע", text: $title).textFieldStyle(.roundedBorder).font(.title3)
                .onChange(of: title) { approved = false }
            HStack {
                Button("ייבוא תמונה") { chooseImage() }.disabled(!draft.isEmpty || job != nil)
                Button("השלמת ניקוד מקומית") { run(["point": draft]) }
                    .disabled(sentences.isEmpty || job != nil)
                if job != nil {
                    ProgressView().controlSize(.small)
                    Button("ביטול עיבוד") { job?.cancel(); job = nil }
                }
                Spacer()
                Button("טיוטה חדשה") { clear(); notice = "" }.disabled(job != nil)
            }
            if !notice.isEmpty { Text(notice).font(.headline).foregroundStyle(ocean) }
            Text("אפשר להקליד או להדביק טקסט. שורה חדשה מסמנת סוף משפט. אחרי ייבוא יש לבדוק את סדר השורות ואת הניקוד מול המקור.")
                .font(.callout)
            HStack {
                if let source {
                    ScrollView {
                        Image(nsImage: source).resizable().scaledToFit().accessibilityLabel("תמונת המקור")
                    }.frame(width: 330)
                }
                TextEditor(text: $draft).font(.system(size: 23)).disabled(job != nil)
                    .padding(6).background(.white, in: RoundedRectangle(cornerRadius: 12))
            }.frame(height: 152)
            if !sentences.isEmpty { review }
            if !child.personal.isEmpty {
                Divider()
                Text("קטעים שפורסמו").labelTitle(19)
                ForEach(child.personal.indices.reversed(), id: \.self) { i in
                    HStack {
                        Text("\(i + 1)  ·  \(child.personal[i].name)")
                        Spacer()
                        Button("העתקה לגרסה חדשה") {
                            let tale = child.personal[i]
                            title = tale.name
                            draft = tale.units.map(\.text).joined(separator: "\n")
                            source = nil
                            notice = "הגרסה המקורית נשארת בספרייה."
                        }.disabled(job != nil || !draft.isEmpty)
                    }
                }
            }
        }.card(18)
    }

    private var review: some View {
        let lines = sentences
        let ready = lines.allSatisfy { $0.unicodeScalars.contains(where: Self.isLetter) }
            && AVSpeechSynthesisVoice(language: "he-IL") != nil
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return VStack(alignment: .leading, spacing: 12) {
            Text("בדיקה לפני פרסום").labelTitle(19)
            ForEach(lines.indices, id: \.self) { i in
                Text("\(i + 1)  ·  \(lines[i])").font(.title3)
            }
            if !ready { Text("נדרשים קול עברי מותקן וטקסט עברי בכל משפט. אפשר להמשיך לערוך את הטיוטה.") }
            Toggle("בדקתי את חלוקת המשפטים, הניקוד והגיית ההברות בהשמעה", isOn: $approved)
                .disabled(!ready || !previewed || voice.playing || job != nil)
            HStack {
                Button(voice.playing ? "עצירה" : "השמעת הקטע") {
                    if voice.playing { voice.stop(); previewed = false; approved = false }
                    else { voice.speak(lines); previewed = true }
                }.buttonStyle(Pill(tint: honey, dark: true)).disabled(!ready || job != nil)
                Button("אישור ופרסום") {
                    let tale = Tale(name, 3, lines.map { ReadingCore.Unit($0, "📖") })
                    if library.change({ $0.personal.append(tale) }) {
                        clear()
                        notice = "הקטע נוסף לספרייה האישית."
                    } else { notice = "השמירה נכשלה. הטיוטה נשארה פתוחה." }
                }.buttonStyle(Pill())
                    .disabled(!ready || !approved || !previewed || voice.playing || job != nil || name.isEmpty)
            }
        }
    }

    private func clear() {
        voice.stop()
        title = ""
        source = nil
        draft = ""
        approved = false
        previewed = false
    }

    private func chooseImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .tiff]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let image = NSImage(contentsOf: url) else {
            notice = "לא ניתן לפתוח את התמונה. אפשר להקליד את הקטע."
            return
        }
        source = image
        run(["ocr": url.path])
    }

    private func run(_ request: [String: String]) {
        voice.stop()
        approved = false
        previewed = false
        notice = ""
        do {
            let worker = try LocalJob()
            job = worker
            worker.receive = { result in
                job = nil
                guard let text = result["text"], !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    notice = result["error"] ?? "לא זוהה טקסט. אפשר להקליד ידנית."
                    return
                }
                if let original = request["point"] {
                    guard let merged = Self.merge(original, text) else {
                        notice = "לא ניתן להתאים את הניקוד למקור. הטקסט נשמר ללא שינוי."
                        return
                    }
                    draft = merged
                } else { draft = text }
            }
            worker.send(request, end: true)
        } catch { notice = "המנוע המקומי אינו זמין. אפשר לערוך ידנית." }
    }

    private static func isLetter(_ scalar: Unicode.Scalar) -> Bool {
        (0x05D0...0x05EA).contains(scalar.value)
    }

    // Match by Hebrew letter so the model cannot change punctuation or line breaks.
    private static func merge(_ original: String, _ suggestion: String) -> String? {
        let letters = suggestion.filter { $0.unicodeScalars.contains(where: isLetter) }
        var proposed = letters.makeIterator()
        var result = ""
        for c in original {
            guard let base = c.unicodeScalars.first, isLetter(base) else { result.append(c); continue }
            guard let candidate = proposed.next(), candidate.unicodeScalars.first == base else { return nil }
            result.append(c.unicodeScalars.count > 1 ? c : candidate)
        }
        return proposed.next() == nil ? result : nil
    }
}
