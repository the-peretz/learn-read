import SwiftUI
import ReadingCore

private enum EnglishPage: Equatable {
    case map, games, arcade, dictionary, letters, sentences, world, play, collection, shop
}

struct EnglishMap: View {
    @EnvironmentObject private var library: Library
    let child: Child
    let progress: EnglishProgress
    @ObservedObject var audio: EnglishAudio
    let back: () -> Void
    let resumeSample: () -> Void
    @State private var page = EnglishPage.map
    @State private var location = 3
    @State private var search = ""
    @State private var preview: EnglishWord?
    @State private var letterIndex = 3
    @State private var variant = 0
    @State private var failure = ""

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let stages = ["צעדים ראשונים","העולם שלי","יום יום","יוצאים לגלות","מה עושים?","אנגלית בחיים"]
    private var world: String { EnglishCatalog.worldIDs[location] }
    private var words: [EnglishWord] { EnglishCatalog.words.filter { $0.world == world } }
    private var suggestion: EnglishPlan {
        progress.recommendation(day: EnglishProgress.localDay(Date()) ?? 0)
    }

    var body: some View {
        if page == .shop {
            Shop { navigate(.map) }
        } else { content }
    }

    private var content: some View {
        VStack(spacing:14) {
            HStack {
                Button(page == .map ? "→  חזרה לעברית" : "→  מפת האנגלית") {
                    audio.stop()
                    if page == .map { back() } else { navigate(.map) }
                }.keyboardShortcut(.cancelAction)
                Spacer()
                Text("English Adventure").labelTitle(27).environment(\.layoutDirection,.leftToRight)
                Spacer()
                if page != .play { GameScoreButton(table:.english(.listen),overview:true) }
                Button("🐠 האוסף") { navigate(.collection) }.buttonStyle(.bordered)
                Button("🛍️ ⭐ \(child.points)") { navigate(.shop) }.buttonStyle(.bordered)
                Text(child.avatar + "  " + child.name).labelTitle(20)
            }
            if page == .play, let session = progress.checkpoint.session {
                EnglishPlay(child: child, progress: progress, step: progress.checkpoint, session: session,
                            exercise: session.exercise, audio: audio, start: start, leave: { navigate(.map) })
                    .id(progress.checkpoint.round).modifier(EnglishPracticeTime())
            } else {
                HStack(spacing:12) {
                    tab(.map,"🗺️ עולמות")
                    tab(.letters,"🔤 אותיות")
                    tab(.games,"🎲 משחקים")
                    tab(.arcade,"🕹️ ארקייד")
                    tab(.dictionary,"📖 מילון")
                    tab(.sentences,"💬 משפטים")
                }
                if !failure.isEmpty { Text(failure).font(.headline) }
                ScrollView {
                    VStack(spacing:18) {
                        switch page {
                        case .map: map
                        case .games: picker(EnglishGame.main)
                        case .arcade: picker(EnglishGame.arcade)
                        case .letters: letters
                        case .dictionary, .world: dictionary
                        case .sentences: sentences
                        case .play, .shop: EmptyView()
                        case .collection: EnglishCollectionView(child:child,progress:progress,speak:speak)
                        }
                    }.padding(12)
                }.id(page)
            }
        }.padding(23).frame(maxWidth:1180)
    }

    private func navigate(_ to: EnglishPage) {
        audio.stop()
        failure = ""
        preview = nil
        search = ""
        page = to
    }

    private func tab(_ destination: EnglishPage, _ title: String) -> some View {
        Button(title) { navigate(destination) }.buttonStyle(Pill(tint:page == destination ? honey : paper,dark:true))
    }

    private func open(_ action: EnglishAction) {
        if library.updateEnglish(child.id,action,at:progress.checkpoint) { navigate(.play) }
    }

    private func start(_ plan: EnglishPlan) {
        open(plan.game == .daily ? .daily : .start(plan))
    }

    private func launch(_ game: EnglishGame, _ id: String? = nil) {
        start(progress.plan(game,world:world,focus:id,seed:Int.random(in:0..<100000)))
    }

    private func speak(_ clips: [EnglishAudio.Clip]) {
        failure = ""
        audio.play(clips) { ok in
            if !ok { failure = "לא ניתן להשמיע כרגע. להורים — בדקו את הקולות במחשב ואת קובצי האנגלית." }
        }
    }

    private var map: some View {
        let plan = suggestion
        return VStack(spacing:16) {
            HStack(spacing:18) {
                Buddy(icon:child.animal,size:58,hat:child.worn)
                VStack(alignment:.leading) {
                    Text("לאן נטייל היום?").labelTitle(25)
                    Text(plan.game.rawValue).font(.title3.bold())
                }
                Spacer()
                if progress.checkpoint.session == nil && !progress.checkpoint.complete {
                    Button("המשך 👂") { audio.stop(); resumeSample() }
                }
                if let session = progress.checkpoint.session,
                   !progress.checkpoint.complete || progress.checkpoint.remaining?.isEmpty == false {
                    Button("המשך  " + session.plan.game.icon) { navigate(.play) }
                }
                Button("ננסה יחד  " + plan.game.icon) { start(plan) }.buttonStyle(Pill(tint:honey,dark:true))
                Button("🎯 יומי") { open(.daily) }
            }.card(16)
            ForEach(0..<6,id:\.self) { stage in
                VStack(alignment:.leading,spacing:9) {
                    Text("\(stage + 1)  •  " + stages[stage]).labelTitle(22)
                    HStack(spacing:12) {
                        ForEach((stage * 4)..<(stage * 4 + 4),id:\.self) { i in
                            Button {
                                location = i
                                navigate(.world)
                                if child.englishNarration { speak([EnglishAudio.english(EnglishCatalog.worlds[i])]) }
                            } label: {
                                VStack(spacing:0) {
                                    EnglishWorldScene(index:i).frame(height:106)
                                        .overlay(alignment:.topTrailing) {
                                            if progress.completedWorldIDs.contains(EnglishCatalog.worldIDs[i]) {
                                                Image(systemName:"checkmark.seal.fill").symbolRenderingMode(.palette)
                                                    .foregroundStyle(.white,ocean).font(.title).padding(6)
                                                    .accessibilityLabel("הושלם")
                                            }
                                        }
                                    Text(EnglishCatalog.worlds[i]).labelTitle(18).lineLimit(1).minimumScaleFactor(0.7)
                                        .padding(.vertical,8)
                                }
                                .background(.white).clipShape(RoundedRectangle(cornerRadius:22))
                                .overlay(RoundedRectangle(cornerRadius:22).strokeBorder(.white,lineWidth:3))
                                .shadow(color:ink.opacity(0.11),radius:3,y:3)
                            }.buttonStyle(.plain)
                        }
                    }.environment(\.layoutDirection,.leftToRight)
                }
            }
        }
    }

    private var category: some View {
        HStack {
            EnglishWorldScene(index:location).frame(width:120,height:62).clipShape(RoundedRectangle(cornerRadius:14))
            Text(EnglishCatalog.worlds[location]).labelTitle(24)
            Spacer()
            Picker("עולם",selection:$location) {
                ForEach(EnglishCatalog.worldIDs.indices,id:\.self) { i in
                    Text(EnglishCatalog.worlds[i]).tag(i)
                }
            }.frame(width:270).onChange(of:location) { _,_ in
                preview = nil
                audio.stop()
            }
        }
    }

    private func picker(_ games: [EnglishGame]) -> some View {
        VStack {
            category
            LazyVGrid(columns:[GridItem(.adaptive(minimum:240),spacing:12)],spacing:12) {
                ForEach(games,id:\.self) { game in
                    Button { launch(game) } label: {
                        HStack {
                            EnglishPicture(game.icon,52).accessibilityHidden(true)
                            VStack(alignment:.leading,spacing:6) {
                                Text(game.rawValue).labelTitle(18)
                                Text(game.instruction).font(.system(size:15,weight:.medium)).lineLimit(2)
                            }
                            Spacer()
                        }.frame(height:80).card(12)
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private func show(_ word: EnglishWord) {
        if progress.items[.init(word.id,.meaning)] == nil {
            guard library.updateEnglish(child.id,.discover(word.id),at:progress.checkpoint) else { return }
        }
        withAnimation(reduceMotion ? nil : .spring(duration:0.38,bounce:0.3)) { preview = word }
        speak([EnglishAudio.hebrew(word.hebrew + " באנגלית זה"), EnglishAudio.english(word.id)])
    }

    private var dictionary: some View {
        let filtered = search.isEmpty ? words : EnglishCatalog.words.filter {
            $0.id.localizedCaseInsensitiveContains(search) || $0.hebrew.contains(search)
        }
        return VStack(spacing:15) {
            category
            if page == .world {
                HStack {
                    Button("👂 האזנה") { launch(.listen) }
                    Button("💬 משפטים") { navigate(.sentences) }
                    Button("🎲 משחקים") { navigate(.games) }
                    Button("🃏 זיכרון") { launch(.memory) }
                    Button("💡 דוגמה") { show(words[0]) }
                }
            } else {
                TextField("חיפוש בכל העולמות",text:$search).textFieldStyle(.roundedBorder).font(.title3)
            }
            if world == "family" {
                HStack {
                    Text("המשפחה שלי").labelTitle(22)
                    ForEach(["mother","father","sister","brother"],id:\.self) { id in
                        if let member = EnglishCatalog.word(id) {
                            Button { show(member) } label: {
                                VStack {
                                    EnglishPicture(member.picture,58).accessibilityHidden(true)
                                    Text(member.hebrew + " · " + id).font(.title3.bold())
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                }.frame(maxWidth:.infinity).card(12)
            }
            if let word = preview {
                HStack {
                    Button { speak([EnglishAudio.english(word.id)]) } label: {
                        EnglishPicture(word.picture,88).id(word.id)
                            .transition(reduceMotion ? .identity : .scale.combined(with:.opacity))
                    }.buttonStyle(.plain).accessibilityLabel("השמעה " + word.id)
                    VStack {
                        Text(word.id).labelTitle(min(child.font,42))
                        Text(word.hebrew).labelTitle(21)
                    }
                    Spacer()
                    if let i = EnglishCatalog.letters.firstIndex(where: { $0.id == word.letterIDs.first }) {
                        Button(EnglishCatalog.letters[i].id + " • " + EnglishCatalog.letters[i].lowercase) {
                            letterIndex = i
                            navigate(.letters)
                            playLetter(EnglishCatalog.letters[i],0)
                        }
                    }
                    if word.isPictured {
                        Button("נתרגל") {
                            open(.study(word.id,Int.random(in:0..<10000)))
                        }
                    }
                    Button("🔊") { show(word) }
                }.card(14)
            }
            LazyVGrid(columns:[GridItem(.adaptive(minimum:155))],spacing:12) {
                ForEach(filtered,id:\.id) { word in
                    Button { show(word) } label: {
                        VStack(spacing:5) {
                            EnglishPicture(word.picture,76).accessibilityHidden(true)
                            Text(word.id).labelTitle(20).lineLimit(1).minimumScaleFactor(0.7)
                            Text(word.hebrew).font(.headline)
                            Text(status(word)).font(.subheadline).foregroundStyle(ocean)
                        }.frame(maxWidth:.infinity,minHeight:125).card(9)
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private func status(_ word: EnglishWord) -> String {
        guard let item = progress.items[.init(word.id,.meaning)] else { return "◌ טרם הכרנו" }
        return item.mastered ? "🏆 מוכר היטב" : item.successes > 0 ? "🌿 בתרגול" : "🌱 בלמידה"
    }

    private func playLetter(_ letter: EnglishLetter, _ index: Int) {
        variant = index
        speak([EnglishAudio.english(letter.name),EnglishAudio.sound(letter.id,index),EnglishAudio.english(letter.examples[index])])
    }

    private var letters: some View {
        let letter = EnglishCatalog.letters[letterIndex]
        return VStack(spacing:20) {
            HStack(spacing:22) {
                Text(letter.id + " " + letter.lowercase).labelTitle(child.font * 1.25)
                ForEach(letter.examples.indices,id:\.self) { index in
                    let id = letter.examples[index]
                    Button { playLetter(letter,index) } label: {
                        VStack {
                            EnglishPicture(EnglishCatalog.picture(id),72).accessibilityHidden(true)
                            Text("🔊 " + id).labelTitle(22)
                        }.padding(12).background(variant == index ? honey : .white,in:RoundedRectangle(cornerRadius:16))
                    }.buttonStyle(.plain)
                }
            }.environment(\.layoutDirection,.leftToRight).frame(maxWidth:.infinity).card(15)
            HStack {
                Button("אות גדולה") { launch(.uppercase,letter.id) }
                Button("אות קטנה") { launch(.lowercase,letter.id) }
                Button("שם האות") { launch(.bubbles,letter.id) }
                Button("צליל") { start(progress.plan(.sound,world:"abc",focus:letter.id,seed:variant)) }
            }
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:9),spacing:12) {
                ForEach(EnglishCatalog.letters.indices,id:\.self) { index in
                    let item = EnglishCatalog.letters[index]
                    Button {
                        letterIndex = index
                        playLetter(item,0)
                    } label: {
                        Text(item.id + item.lowercase).labelTitle(min(34,child.font))
                            .frame(maxWidth:.infinity,minHeight:62)
                            .background(letterIndex == index ? honey : paper,in:RoundedRectangle(cornerRadius:15))
                    }.buttonStyle(.plain)
                }
            }.environment(\.layoutDirection,.leftToRight)
        }
    }

    private var sentences: some View {
        VStack(spacing:14) {
            category
            ForEach(EnglishCatalog.patterns.filter { $0.world == world }, id:\.id) { frame in
                HStack {
                    Button("👂") { speak([EnglishAudio.english(frame.english)]) }
                    Button("🕵️") { launch(.detective,frame.id) }
                    Button("🚂") { launch(.train,frame.id) }
                    Spacer()
                    VStack(alignment:.leading) {
                        Text(frame.english).labelTitle(22)
                        if !frame.connectors.isEmpty {
                            HStack {
                                ForEach(Array(Set(frame.connectors)).sorted(),id:\.self) { word in
                                    Button("🔊 " + word) { speak([EnglishAudio.english(word),EnglishAudio.english(frame.english)]) }
                                        .buttonStyle(.bordered)
                                }
                            }
                        }
                    }.environment(\.layoutDirection,.leftToRight)
                }.card(14)
            }
        }
    }
}
