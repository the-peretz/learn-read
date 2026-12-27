import SwiftUI
import AVFoundation
import ReadingCore

struct Mission: View {
    let index: Int
    var personal = false
    var practice = false
    var replayGame: Game = .chest
    var back: () -> Void
    @EnvironmentObject var library: Library
    @StateObject var voice = Voice()
    @State var review = Review()
    @State var gate = false
    @State private var micOpen = false
    @State var solved = false
    @State var read = false
    @State var missing: MissingWord?
    @State var pieces: [Int] = []
    @State var choices: [String] = []
    @State var order: [Int] = []
    @State var feedback = ""
    @State var attempts = 0
    @State var phraseMode = false
    var prompt: String {
        if phraseMode, letterName != nil, let text = LetterEval.phrase(sentence) { return text }
        return sentence
    }
    @State var learningKey: String?
    var letterName: String? {
        !free && tale.world == 0 ? LetterEval.name(sentence) : nil
    }
    @State var focus: Int?
    @State var started = Date()
    @State var duration = 0.0
    @State var delayedHint: Int?
    @State var position = 0
    @State var game = Game.chest
    @State var normal = false
    @State var done = false
    @State var earned = 0
    @State var drill: [ReadingCore.Unit] = []
    @State var clean = 0
    @State var usedHelp = false
    @State var reported = false
    var child: Child { library.child }
    var tale: Tale {
        if practice { return Tale("מִלִּים לְתִרְגּוּל",2,drill.isEmpty ? [ReadingCore.Unit("","⭐")] : drill) }
        if personal { return child.personal[index] }
        return Book.mission(index,game)
    }
    var current: ReadingCore.Unit { tale.units[position] }
    var sentence: String { current.text }
    var words: [String] { sentence.split(separator:" ").map(String.init) }
    var tiles: [String] {
        if words.count > 1 { return words }
        if sentence.count > 1 { return sentence.map(String.init) }
        return tale.units.map(\.text)
    }
    var gameIndex: Int { games.firstIndex(of:game) ?? 0 }
    var free: Bool { practice || personal }
    var active: Bool { voice.listening || voice.waiting || voice.playing }
    var progress: Int { voice.progress }
    var body: some View {
        VStack(spacing:12) {
            HStack {
                Button("→  לַמַּפָּה") { voice.stop(); back() }.buttonStyle(Pill(tint:paper,dark:true))
                Spacer()
                Text(free ? tale.name : Book.all[index].name).labelTitle(24).lineLimit(1)
                Spacer()
                GuideButton(voice:voice) { voice.guide(directions) }
                MicButton(open:$micOpen).disabled(voice.starting || voice.listening || voice.waiting)
                if free { ScoreButton().disabled(voice.listening || voice.waiting) }
                else { GameScoreButton(table:.reading(game)).disabled(voice.listening || voice.waiting) }
            }
            if done { summary }
            else {
                ScrollView {
                    VStack(spacing:15) {
                        Text(free ? "קְרִיאָה בְּקוֹל" : badges[gameIndex]+"  "+tale.name).labelTitle(23)
                        HStack(spacing:10) {
                            ForEach(tale.units.indices,id:\.self) { i in
                                Capsule().fill(i < position ? ocean : i == position ? honey : .white).frame(width: min(65,600/CGFloat(tale.units.count)),height:9)
                            }
                        }
                        if !free { puzzle }
                        if game != .train || solved || free { reading }
                        if !feedback.isEmpty || !voice.error.isEmpty {
                            Text(voice.error.isEmpty ? feedback : voice.error).font(.title3.bold()).multilineTextAlignment(.center)
                        }
                        actions
                    }.frame(maxWidth:.infinity).padding(.vertical,12)
                }
            }
        }.padding(26)
        .onAppear { initialize() }
        .onDisappear { voice.stop() }
        .onChange(of: solved) { _, value in
            if value && !done { explain() }
        }
        .onChange(of: read) { _, value in
            if value && !done { explain() }
        }
        .onChange(of: voice.listening) { _, recording in
            delayedHint = nil
            if recording { started = Date() }
            else if duration == 0 { duration = Date().timeIntervalSince(started) }
        }
        .task(id:voice.spoken) {
            delayedHint = nil
            guard voice.listening, (letterName == nil || phraseMode), tale.world < 5,
                  progress < prompt.split(separator:" ").count, ReadingCore.Alignment.words(voice.spoken).count > progress else { return }
            let target = progress
            try? await Task.sleep(for:.milliseconds(tale.world < 2 ? 400 : 1100))
            if !Task.isCancelled && voice.listening && progress == target { delayedHint = target }
        }
        .onChange(of:micOpen) { _, open in if open { voice.stop() } }
        .sheet(isPresented:$micOpen) { MicrophonePanel() }
        .sheet(isPresented:$gate) {
            GateView(witness:prompt,teachable:learningKey != nil) { teach in
                guard review.state == .parent else { return }
                if record("parent",seconds:0,teach:teach) { review.confirm() }
            }.buttonStyle(.bordered)
        }
    }

    var summary: some View {
        VStack(spacing:20) {
            Spacer()
            Buddy(icon:child.animal,size:112,hat:child.worn)
            Text("כָּל הַכָּבוֹד, "+child.name+"!").labelTitle(42)
            Text(normal && game != .pictures ? "הַמְּשִׂימָה הַבָּאָה נִפְתְּחָה!" : "סִיַּמְנוּ בְּהַצְלָחָה!").font(.title)
            if earned > 0 { Text("⭐  +\(earned)   •   \(current.icon)").labelTitle(34) }
            Text("קָרָאנוּ \(tale.units.reduce(0){ $0 + ReadingCore.Alignment.words($1.text).count }) מִלִּים").font(.title2)
            HStack {
                Button("לִקְרֹא שׁוּב") { normal = false; clean = 0; position = 0; done = false; reset() }
                Button("לַמַּפָּה  ←",action:back).buttonStyle(Pill(tint:honey,dark:true))
            }
            Spacer()
        }.frame(maxWidth:.infinity)
    }
    @ViewBuilder var puzzle: some View {
        switch game {
        case .chest:
            HStack(spacing:24) {
                ForEach(tale.units.indices,id:\.self) { n in
                    Button {
                        if n == position { solved = true; feedback = ""; checkpoint() }
                        else { feedback = "נְחַפֵּשׂ אֶת הַתַּחֲנָה שֶׁל הָרֶמֶז"; explain() }
                    } label: {
                        VStack { Text(n < position ? "🔑" : tale.units[n].icon).font(.system(size:40));Text("\(n+1)") }
                    }.buttonStyle(Pill(tint:n == position && solved ? honey : paper,dark:true)).disabled(n < position || active || solved)
                }
                Text(solved ? "מָצָאנוּ!" : "נִבְחַר  "+current.icon).font(.title2.bold())
            }
        case .train:
            if let missing, !solved {
                missingWordCard(missing)
            } else {
                trainPuzzle
            }
        case .pictures:
            picturePuzzle
        }
    }
    var trainPuzzle: some View {
        VStack(spacing:10) {
            Text(solved ? "הָרַכֶּבֶת מוּכָנָה! עַכְשָׁו נִקְרָא" : sentence.count == 1 ? "אֵיזֶה קָרוֹן מַתְחִיל בַּצְּלִיל \(sentence)?" : "נְסַדֵּר אֶת הַקְּרוֹנוֹת לְפִי הַסֵּדֶר").font(.title3.bold())
            if !solved {
                Button("🔊 לִשְׁמֹעַ אֶת הַסֵּדֶר") { voice.guide([sentence]) }.disabled(active)
                Text("🚂   "+pieces.map {tiles[$0]}.joined(separator:"   •   ")).font(.title2.bold())
                LazyVGrid(columns:[GridItem(.adaptive(minimum:130))]) {
                    ForEach(order,id:\.self) { n in
                        Button(tiles[n]) { pick(n) }
                            .buttonStyle(Pill(tint:paper,dark:true)).disabled(pieces.contains(n) || active)
                    }
                }
            }
        }
    }
    @ViewBuilder var picturePuzzle: some View {
        Text(read ? "אֵיזוֹ תְּמוּנָה מַתְאִימָה?" : "נִקְרָא וְנִבְחַר תְּמוּנָה מַתְאִימָה").font(.title3.bold())
        HStack {
            ForEach(choices,id:\.self) { icon in
                Button {
                    if icon == current.icon { solved = true; feedback = "מְצֻיָּן!"; checkpoint() }
                    else { feedback = "כִּמְעַט! נְנַסֶּה תְּמוּנָה אַחֶרֶת"; explain(["כמעט! בואו ננסה תמונה אחרת."]) }
                } label: { Text(icon).font(.system(size:54)) }
                .buttonStyle(Pill(tint:solved && icon == current.icon ? honey : paper,dark:true))
                .disabled(!read || solved)
            }
        }
    }
    func missingWordCard(_ round: MissingWord) -> some View {
        VStack(spacing:20) {
            Text("אֵיזוֹ מִלָּה חֲסֵרָה?").labelTitle(29)
            Text(round.clue).font(.system(size:max(40,child.font),weight:.medium))
                .multilineTextAlignment(.center).lineSpacing(12).fixedSize(horizontal:false,vertical:true)
            Button("🔊 לִשְׁמֹעַ הַכֹּל") { voice.guide([sentence]) }.disabled(active)
            LazyVGrid(columns:[GridItem(.adaptive(minimum:215),spacing:16)],spacing:16) {
                ForEach(round.options,id:\.self) { word in
                    VStack(spacing:12) {
                        Button { chooseWord(word) } label: {
                            Text(word).font(.system(size:38,weight:.medium))
                                .frame(maxWidth:.infinity).padding(.vertical,14)
                                .background(honey,in:RoundedRectangle(cornerRadius:18))
                        }.buttonStyle(.plain)
                        Button { voice.speak([word]) } label: {
                            Image(systemName:"speaker.wave.2.fill").font(.title2)
                        }.accessibilityLabel("שמיעת המילה " + word)
                    }
                }
            }.disabled(active)
        }.frame(maxWidth:840).card(24)
    }
    var reading: some View {
        VStack(spacing:18) {
            Text(read ? "✓  קְרִיאָה מֻצְלַחַת" : voice.listening ? "●  מַקְשִׁיבִים" : voice.starting ? "מַפְעִילִים מִיקְרוֹפוֹן…" : voice.waiting ? "בּוֹדְקִים…" : voice.playing ? "מַקְשִׁיבִים…" : "לִקְרִיאָה לוֹחֲצִים עַל 🎙").font(.headline).foregroundStyle(ocean)
            if voice.listening {
                ProgressView(value:voice.level).tint(ocean).frame(width:190)
                    .accessibilityLabel("עוצמת המיקרופון")
                Text(voice.phase == .quiet ? "אֶפְשָׁר לְהַתְחִיל לִקְרֹא" :
                     voice.phase == .speaking ? "שׁוֹמְעִים קוֹל!" :
                     "הַבְּדִיקָה תַּתְחִיל לְבַד").font(.headline)
            }
            Text(highlighted).font(.system(size:child.font,weight:.medium)).lineSpacing(14)
                .multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true).padding(.vertical,10)
            if let name = letterName, !read {
                if phraseMode {
                    Text("נִקְרָא אֶת כָּל הַמִּשְׁפָּט").font(.title3.bold())
                } else {
                    LetterHint(name:name, sound:sentence, size:child.font)
                }
                if attempts > 0 && !voice.listening && !voice.waiting {
                    if !phraseMode, let phrase = LetterEval.phrase(sentence) {
                        Text(phrase).font(.system(size:32,weight:.medium))
                        HStack {
                            Button("🔊 לִשְׁמֹעַ אֶת הַמִּשְׁפָּט") { voice.speak([phrase]) }
                            Button("🎙 לִקְרֹא אֶת הַמִּשְׁפָּט") {
                                phraseMode = true
                                listen()
                            }
                        }.buttonStyle(.bordered)
                    } else {
                        Button("חֲזָרָה לָאוֹת") {
                            phraseMode = false
                            feedback = ""
                            learningKey = nil
                            focus = nil
                        }.buttonStyle(.bordered)
                    }
                }
            }
            if delayedHint != nil && voice.listening {
                Text("אֶפְשָׁר לַחֲזֹר עַל הַמִּלָּה הַמֻּדְגֶּשֶׁת").font(.headline)
            }
            if !read {
                if game == .chest && !solved && !free {
                    Text("לִפְנֵי הַקְּרִיאָה לוֹחֲצִים עַל \(current.icon) לְמַעְלָה").font(.title3.bold())
                }
                HStack {
                    Button("🔊 לִשְׁמֹעַ") { if phraseMode { voice.speak([prompt]) } else { help(4) } }.disabled(active)
                    if let name = letterName, !phraseMode {
                        Button("שֵׁם הָאוֹת") { voice.speak([name]) }.disabled(active)
                    } else if attempts > 0 && letterName == nil {
                        Button("הַמִּלָּה") { help(2) }.disabled(active)
                        Button("הֲבָרוֹת") { help(3) }.disabled(active)
                    }
                    if voice.listening { Button("סִיּוּם יָדָנִי") { duration = Date().timeIntervalSince(started); voice.finish() }.buttonStyle(Pill(tint:honey,dark:true)) }
                    else {
                        Button(attempts == 0 ? "🎙  לִקְרֹא" : "🎙  לִקְרֹא שׁוּב",action:listen)
                            .disabled(active || (game == .chest && !solved && !free))
                    }
                    if voice.listening || voice.waiting { Button("בִּטּוּל") { voice.stop() }.buttonStyle(Pill(tint:honey,dark:true)) }
                }
            }
        }.frame(maxWidth:890).card(26).padding(.horizontal,15)
    }
    var highlighted: AttributedString {
        var result = AttributedString("")
        let displayed = prompt.split(separator:" ").map(String.init)
        for (i,s) in displayed.enumerated() {
            var a = AttributedString(s)
            if read || voice.listening && i < progress { a.foregroundColor = ocean; a.underlineStyle = .single }
            else if voice.listening && i == delayedHint { a.backgroundColor = honey; a.underlineStyle = .double }
            else if voice.listening && i == progress { a.backgroundColor = .cyan.opacity(0.22); a.underlineStyle = .double }
            else if attempts > 0 && i == focus && !active { a.backgroundColor = honey; a.underlineStyle = .single }
            result += a
            if i+1 < displayed.count { result += AttributedString(" ") }
        }
        return result
    }
    @ViewBuilder var actions: some View {
        if review.state == .parent && !voice.listening && !voice.waiting && !read {
            Button("🔒  אִשּׁוּר הוֹרֶה") { gate = true }
        }
        if read && solved {
            Button(game == .chest && !free && position == tale.units.count-1 ? "🔑  לִפְתֹּחַ אֶת הַתֵּבָה" : "הַבָּא  ←", action:advance)
                .buttonStyle(Pill(tint:honey,dark:true))
        } else { Text("🔒  הַבָּא").font(.headline) }
    }
}

private struct LetterHint: View {
    let name: String
    let sound: String
    let size: CGFloat

    var body: some View {
        let example = Font.system(size:max(46, size), weight:.medium)
        HStack(spacing:18) {
            HStack(spacing:12) {
                Text("שֵׁם הָאוֹת")
                Text(name).font(example)
            }
            .padding(.horizontal,18).padding(.vertical,8)
            .background(ocean.opacity(0.09),in:RoundedRectangle(cornerRadius:18))
            Text("אוֹ")
            HStack(spacing:12) {
                Text("הַצְּלִיל")
                Text(sound).font(example)
            }
            .padding(.horizontal,18).padding(.vertical,8)
            .background(honey.opacity(0.22),in:RoundedRectangle(cornerRadius:18))
        }
        .font(.system(size:max(28, size * 0.5), weight:.medium))
        .fixedSize(horizontal:false, vertical:true)
    }
}
