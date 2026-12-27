import SwiftUI
import ReadingCore

extension HebrewMiniGame {
    var card: (title: String, icon: String, sky: Color) {
        switch self {
        case .names: ("בּוּעוֹת הָאוֹתִיּוֹת", "🫧", .cyan)
        case .initial: ("אוֹת פּוֹתַחַת", "🦁", .orange)
        case .finals: ("אוֹתִיּוֹת סוֹפִיּוֹת", "🦊", .pink)
        case .listen: ("מָה שָׁמַעְנוּ?", "🎧", .purple)
        case .missing: ("הָאוֹת הַחֲסֵרָה", "🔍", .teal)
        case .spell: ("בּוֹנִים מִלִּים", "🧩", .indigo)
        case .pairs: ("מִשְׂחַק הַזִּכָּרוֹן", "🃏", .blue)
        case .rhyme: ("זוּגוֹת שֶׁל חֲרוּזִים", "🎈", .red)
        case .sentence: ("רַכֶּבֶת הַמִּשְׁפָּטִים", "🚂", .green)
        }
    }
}

struct HebrewArcade: View {
    @EnvironmentObject private var library: Library
    @State private var hard: Bool
    @State private var game: HebrewMiniGame?
    @StateObject private var guide = Voice()
    let back: () -> Void

    init(initial: HebrewMiniGame? = nil, advanced: Bool = false, back: @escaping () -> Void) {
        _game = State(initialValue: initial)
        _hard = State(initialValue: advanced)
        self.back = back
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button(game == nil ? "חֲזָרָה לַמַּפָּה" : "כָּל הַמִּשְׂחָקִים") {
                    guide.stop()
                    if game == nil { back() } else { game = nil }
                }.keyboardShortcut(.cancelAction)
                Spacer()
                Text(game?.card.title ?? "מִשְׂחָקוֹנִים בְּעִבְרִית").labelTitle(35)
                Spacer()
                GameScoreButton(table:.hebrew(game ?? .names), overview:game == nil)
            }
            if let game {
                HebrewChallenge(game: game, hard: hard) { self.game = nil }
            } else {
                HStack {
                    Buddy(icon:library.child.animal,size:54,hat:library.child.worn)
                    Text("חֲמִשָּׁה סִיבוּבִים • עַד 50 נְקֻדּוֹת").labelTitle(21)
                    Spacer()
                    ForEach([false,true],id:\.self) { level in
                        Button(level ? "מִתְקַדְּמִים" : "מַתְחִילִים") { hard = level }
                            .buttonStyle(Pill(tint:hard == level ? ocean : paper,dark:hard != level))
                            .accessibilityAddTraits(hard == level ? .isSelected : [])
                    }
                }
                LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:16), count:3),spacing:16) {
                    ForEach(HebrewMiniGame.allCases,id:\.self) { activity in
                        let style = activity.card
                        Button {
                            guide.stop()
                            game = activity
                        } label: {
                            VStack(spacing:4) {
                                ZStack {
                                    LinearGradient(colors:[style.sky.opacity(0.45),style.sky.opacity(0.08)],
                                                   startPoint:.topLeading,endPoint:.bottomTrailing)
                                    HStack {
                                        Image(systemName:"sparkles").offset(y:-16)
                                        EnglishPicture(style.icon,64).frame(width:104)
                                        Image(systemName:"sparkle").offset(y:16)
                                    }.font(.title2).foregroundStyle(.white)
                                }.frame(height:84)
                                Text(style.title).labelTitle(23).lineLimit(1).minimumScaleFactor(0.73).padding(.bottom,9)
                            }.background(paper).clipShape(RoundedRectangle(cornerRadius:23))
                                .overlay(RoundedRectangle(cornerRadius:23).stroke(.white,lineWidth:3))
                                .shadow(color:ink.opacity(0.11),radius:5,y:4)
                        }.buttonStyle(.plain)
                    }
                }
                Spacer(minLength:0)
            }
        }.padding(27)
        .onAppear {
            if game == nil && library.child.guidesEnabled { guide.guide(["בואו נבחר משחק בעברית!"]) }
        }
        .onDisappear { guide.stop() }
    }
}

private struct HebrewChallenge: View {
    @EnvironmentObject private var library: Library
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var voice = Voice()
    @State private var board: HebrewBoard
    @State private var deck: [Int]
    @State private var solved = 0
    @State private var assisted = false
    @State private var earned = 0
    @State private var hint = false
    @State private var audition = false
    let game: HebrewMiniGame
    let hard: Bool
    let close: () -> Void

    init(game: HebrewMiniGame, hard: Bool, close: @escaping () -> Void) {
        self.game = game
        self.hard = hard
        self.close = close
        var ids = Array(0..<game.count).shuffled()
        _board = State(initialValue: HebrewBoard(game,index:ids.removeLast(),hard:hard))
        _deck = State(initialValue:ids)
    }

    private var sequence: Bool { game == .spell || game == .sentence }
    private var canPreview: Bool { game == .rhyme || game == .listen || game == .sentence }

    var body: some View {
        VStack(spacing:14) {
            HStack(spacing:14) {
                ForEach(0..<5,id:\.self) { n in
                    Image(systemName:n < solved ? "star.fill" : "star")
                        .foregroundStyle(n < solved ? honey : ocean).font(.title2)
                }
                Text("\(solved) / 5").font(.headline).environment(\.layoutDirection,.leftToRight)
            }
            Spacer(minLength:0)
            if solved == 5 {
                VStack(spacing:20) {
                    EnglishPicture("🏆",122)
                    Text("כָּל הַכָּבוֹד! צְבַרְתֶּם \(earned) נְקֻדּוֹת!").labelTitle(34)
                    Text(board.solution).labelTitle(28)
                    HStack {
                        Button("עוֹד מִשְׂחָק") { solved = 0; earned = 0; deck = []; advance() }
                            .buttonStyle(Pill(tint:honey,dark:true))
                        Button("בְּחִירַת מִשְׂחָק") { close() }
                    }
                }.frame(maxWidth:700).card()
            } else {
                VStack(spacing:15) {
                    Text(game.instruction).labelTitle(29)
                    prompt
                    let columns = game == .pairs ? board.tiles.count / 2 : board.tiles.count
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:12),count:columns),spacing:12) {
                        ForEach(board.tiles.indices,id:\.self) { i in tile(i) }
                    }.frame(maxWidth:CGFloat(columns) * (game == .sentence ? 195 : 168))
                    feedback.frame(height:40)
                }.card(20)
                controls
            }
            Spacer(minLength:0)
        }
        .onAppear { explain() }
        .onDisappear { voice.stop() }
    }

    @ViewBuilder private var prompt: some View {
        if game != .pairs {
            HStack(spacing:18) {
                if game == .finals {
                    Text(board.picture).labelTitle(67)
                } else if !board.picture.isEmpty {
                    EnglishPicture(board.picture,sequence ? 65 : 84)
                } else if game == .rhyme {
                    Text(board.cue).labelTitle(52)
                } else if game == .listen || game == .names {
                    Image(systemName:"waveform").font(.system(size:45)).foregroundStyle(ocean)
                    Text(board.complete || hint ? board.cue : "לַחֲצוּ וְהַקְשִׁיבוּ").labelTitle(31)
                }
                if sequence || game == .missing {
                    let pieces = game == .missing ? board.solution.map(String.init) : board.answer
                    HStack(spacing:6) {
                        ForEach(pieces.indices,id:\.self) { i in
                            let visible = game == .missing ? (i != board.gap || board.complete) : i < board.selected.count
                            Text(visible ? pieces[i] : "·").labelTitle(game == .sentence ? 26 : 35)
                                .lineLimit(1).minimumScaleFactor(0.65)
                                .frame(width:game == .sentence ? 120 : 54,height:56)
                                .background(visible ? Color.mint.opacity(0.23) : honey.opacity(0.32),
                                            in:RoundedRectangle(cornerRadius:12))
                        }
                    }.environment(\.layoutDirection,.rightToLeft)
                }
            }.frame(height:90)
        }
    }

    private func tile(_ i: Int) -> some View {
        let card = board.tiles[i]
        let chosen = board.selected.contains(i)
        let missed = board.mismatch.contains(i)
        let hidden = game == .pairs && !chosen && !missed && !(hint && suggested(i))
        let correct = chosen || (hint && suggested(i))
        let color: Color = hidden ? ocean : correct ? .mint.opacity(0.35) : missed ? .orange.opacity(0.25) : .white
        return Button {
            if audition { voice.stop(); voice.guide([card.spoken]); return }
            pick(i)
        } label: {
            ZStack {
                if game == .names {
                    Circle().fill(color).overlay(Circle().stroke(.cyan.opacity(0.52),lineWidth:4))
                } else {
                    RoundedRectangle(cornerRadius:20).fill(color)
                        .overlay(RoundedRectangle(cornerRadius:20).stroke(correct ? ocean : ink.opacity(0.09),lineWidth:3))
                }
                if hidden {
                    Image(systemName:"questionmark").font(.largeTitle.bold()).foregroundStyle(.white)
                } else if !card.picture.isEmpty {
                    EnglishPicture(card.picture,game == .pairs ? 67 : 88)
                } else {
                    Text(card.text).labelTitle(card.text.count > 1 ? 34 : 56)
                        .lineLimit(1).minimumScaleFactor(0.55).padding(.horizontal,6)
                }
            }
            .frame(height:game == .pairs ? 99 : 119)
            .contentShape(Rectangle())
            .opacity(sequence && chosen ? 0.40 : 1)
        }.buttonStyle(.plain)
        .disabled(board.complete || chosen)
        .accessibilityLabel(hidden ? "קלף סגור" : (card.text.isEmpty ? card.picture : card.text))
        .animation(reduceMotion ? nil : .easeInOut(duration:0.18),value:chosen)
    }

    private func suggested(_ index: Int) -> Bool {
        if game == .pairs && board.selected.count.isMultiple(of:2) {
            return index == board.tiles.indices.first(where:board.fits)
        }
        return board.fits(index)
    }

    @ViewBuilder private var feedback: some View {
        if board.complete {
            Text("כָּל הַכָּבוֹד!  +\(GameTable.award(assisted:assisted))   " + board.solution).labelTitle(26)
        } else if audition {
            Text("לַחֲצוּ עַל כַּרְטִיס כְּדֵי לִשְׁמֹעַ אוֹתוֹ").labelTitle(22)
        } else if hint {
            Text("נַסּוּ אֶת הַכַּרְטִיס הַיָּרֹק").labelTitle(22)
        } else if !board.mismatch.isEmpty {
            Text("כִּמְעַט! נְנַסֶּה שׁוּב").labelTitle(24)
        } else if game == .pairs {
            Text("\(board.selected.count / 2) / \(board.tiles.count / 2)").labelTitle(22).environment(\.layoutDirection,.leftToRight)
        } else {
            Text(sequence ? "בַּחֲרוּ לְפִי הַסֵּדֶר" : "בַּחֲרוּ בִּלְחִיצָה").labelTitle(20)
        }
    }

    private var controls: some View {
        HStack(spacing:14) {
            Button { voice.stop(); voice.guide(board.narration) } label: {
                Label("הַאֲזָנָה",systemImage:"speaker.wave.2.fill")
            }.buttonStyle(Pill(tint:honey,dark:true))
            if board.complete {
                Button("הַבָּא ←") { advance() }.keyboardShortcut(.defaultAction)
            } else {
                if canPreview {
                    Button(audition ? "חֲזָרָה לִבְחִירָה" : "שׁוֹמְעִים כַּרְטִיסִים") { audition.toggle(); voice.stop() }
                }
                Button("רֶמֶז") { audition = false; assisted = true; hint = true; voice.guide(board.narration) }
                Button("דִּלּוּג") { advance() }.buttonStyle(Pill(tint:paper,dark:true))
            }
        }
    }

    private func explain() {
        if library.child.guidesEnabled { voice.guide(board.narration) }
    }

    private func advance() {
        voice.stop()
        hint = false
        assisted = false
        audition = false
        if deck.isEmpty { deck = Array(0..<game.count).shuffled() }
        board = HebrewBoard(game,index:deck.removeLast(),hard:hard)
        explain()
    }

    private func pick(_ index: Int) {
        guard !board.complete else { return }
        var next = board
        let accepted = next.pick(index)
        let finished = next.complete && solved == 4
        if !accepted { assisted = true }
        if next.complete {
            let award = GameTable.award(assisted:assisted)
            guard library.change({ $0.credit(.hebrew(game),award) }) else { return }
            earned += award
            solved += 1
        }
        hint = false
        board = next
        guard library.child.guidesEnabled else { return }
        if finished { voice.guide(["כל הכבוד! סיימנו. בואו נחזור למפה."]) }
        else if game == .pairs { voice.guide([next.tiles[index].spoken]) }
        else if !accepted { voice.guide(["ננסה שוב ביחד"]) }
        else if next.complete { voice.guide([game == .rhyme ? next.solution : next.cue]) }
    }
}
