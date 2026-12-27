import SwiftUI
import ReadingCore
import AVFoundation

@main struct ReadingGameApp: App {
    static let isHostedTest = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil ||
        NSClassFromString("XCTestCase") != nil
    @StateObject private var library = Library(memory: ReadingGameApp.isHostedTest)
    init() { signal(SIGPIPE,SIG_IGN) }
    var body: some Scene {
        Window("הַמַּסָּע לִקְרִיאָה", id:"game") {
            Home().environmentObject(library)
                .environment(\.layoutDirection,.rightToLeft)
                .preferredColorScheme(.light)
                .frame(minWidth:950,minHeight:690)
                .onAppear {
                    // A hosted test must never prompt for device access.
                    guard !Self.isHostedTest else { return }
                    MicrophonePermission.shared.ensure()
                }
        }.defaultSize(width:1160,height:810)
        .commands {
            CommandGroup(after:.appInfo) {
                let version = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "–"
                Button("גרסה \(version) • צפייה בעדכונים ב־GitHub…") {
                    NSWorkspace.shared.open(URL(string:"https://github.com/the-peretz/learn-read/releases/latest")!)
                }
            }
        }
    }
}
enum Page: Equatable {
    case login, setup, map, english, hebrewArcade, play(Int), custom(Int), practice, shop
}
enum ParentPrompt: Identifiable, Equatable {
    case create, addProfile, settings
    var id: Self { self }

    static func route(adding: Bool, empty: Bool, status: OSStatus) -> Self? {
        if status == errSecItemNotFound && empty && adding { return .create }
        guard status == errSecSuccess else { return nil }
        return adding ? .addProfile : .settings
    }
}

struct Home: View {
    init(initial: Page = .login) { _page = SwiftUI.State(initialValue:initial) }
    @EnvironmentObject var library: Library
    @State private var page = Page.login
    @State private var gate: ParentPrompt?
    @State private var parents = false
    @State private var micOpen = false
    @State private var world = 0
    @State private var chosen = 0
    @State private var replayGame = Game.chest
    @State private var music = Music()
    @StateObject private var guide = Voice()
    private func explainMap() {
        guard page == .map, !parents, gate == nil, !library.children.isEmpty else { return }
        let instruction = chosen == child.journey.story
            ? "מוכנים? לחצו על הכפתור הצבעוני עם החץ."
            : "רוצים לשחק שוב? בואו נבחר משחק!"
        guide.guide([Book.all[chosen].name, instruction])
    }
    var child: Child { library.child }
    var showMusic: Bool { page == .map && !guide.playing && !micOpen && !parents && gate == nil && !library.children.isEmpty && child.music }
    var body: some View {
        ZStack {
            Scenery(world:world)
            switch page {
            case .login: login.onDisappear { if page != .map { guide.stop() } }
            case .setup: Setup { index in enter(index) } back: { page = .login }
            case .map: map
            case .english:
                EnglishAdventure { page = .map }.id(child.id)
            case .hebrewArcade:
                HebrewArcade { page = .map }.id(child.id)
            case .shop: Shop { page = .map }
            case .play(let index): Mission(index:index, replayGame:replayGame) { returnToMap() }
            case .custom(let i): Mission(index:i,personal:true) { returnToMap() }
            case .practice: Mission(index:0,practice:true) { returnToMap() }
            }
        }
        .foregroundStyle(ink)
        .buttonStyle(Pill())
        .onChange(of:showMusic) { _, value in music.set(value) }
        .onDisappear { music.set(false); guide.stop() }
        .onChange(of:page) { _, newPage in
            if newPage != .map { guide.stop() }
        }
        .onChange(of:micOpen) { _, open in if open { guide.stop() } }
        .onChange(of:gate) { _, prompt in if prompt != nil { guide.stop() } }
        .sheet(item:$gate) { prompt in
            GateView(create:prompt == .create) { _ in
                if prompt != .settings { page = .setup }
                else { DispatchQueue.main.asyncAfter(deadline:.now()+0.35) { parents = true } }
            }.buttonStyle(.bordered)
        }
        .sheet(isPresented:$micOpen) { MicrophonePanel() }
        .sheet(isPresented:$parents) { Parents().buttonStyle(.bordered) }
        .alert("שמירת התקדמות", isPresented:Binding(get:{ !library.error.isEmpty },set:{ if !$0 { library.error = "" } })) {
            Button("סגירה") { library.error = "" }
        } message: { Text(library.error) }
    }
    func ask(_ add:Bool) {
        let status = add && library.children.isEmpty ? Gate.shared.status() : errSecSuccess
        guard let prompt = ParentPrompt.route(adding:add, empty:library.children.isEmpty, status:status) else {
            gate = .addProfile; return
        }
        gate = prompt
    }
    func enter(_ index:Int) {
        guide.stop()
        library.selected = index
        returnToMap()
    }
    func returnToMap() {
        chosen = min(child.journey.story, Book.all.count-1)
        world = Book.all[chosen].world
        page = .map
    }
    var login: some View {
        VStack(spacing:16) {
            Spacer()
            HStack(spacing:30) {
                Text("✦").font(.system(size:54)).foregroundStyle(honey)
                Buddy(icon:"🦊",size:120,hat:"👑")
                Text("✦").font(.system(size:36)).foregroundStyle(honey)
            }
            Text("הַמַּסָּע לִקְרִיאָה").labelTitle(56)
            Text("קוֹרְאִים בְּקוֹל • פּוֹתְרִים חִידוֹת • מְגַלִּים עוֹלָמוֹת").font(.title2.bold())
            if !library.children.isEmpty {
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack(spacing:20) {
                        ForEach(Array(library.children.enumerated()),id:\.element.id) { i,c in
                            Button { enter(i) } label: {
                                VStack { Text(c.avatar).font(.system(size:54)); Text(c.name).labelTitle(22); Text("⭐ \(c.totalPoints)").labelTitle(20) }
                                    .frame(minWidth:100).card(18)
                            }.buttonStyle(.plain)
                        }
                    }.padding(20).frame(minWidth:540)
                }.frame(maxWidth:580,maxHeight:214)
            }
            HStack(spacing:16) {
                GuideButton(voice:guide) {
                    guide.guide([library.children.isEmpty
                        ? "שלום! בואו נבחר דמות יחד עם ההורים."
                        : "איזה כיף שבאתם! לחצו על הדמות שלכם."])
                }
                MicButton(open:$micOpen)
                Button(library.children.isEmpty ? "יוֹצְאִים לַמַּסָּע   ←" : "＋  פְּרוֹפִיל חָדָשׁ") { ask(true) }.disabled(!library.canSave)
            }
            if library.children.isEmpty { Text("בפעם הראשונה בוחרים קוד הורים ויוצרים פרופיל").font(.callout) }
            Spacer()
        }
    }
    var map: some View {
        VStack(spacing:16) {
            HStack {
                Button { page = .login } label: {
                    Text("\(child.avatar)  \(child.name)  ⇄").lineLimit(1).frame(maxWidth:145)
                }.buttonStyle(Pill(tint:paper,dark:true))
                ScoreButton()
                Button("הָאַלְבּוֹם שֶׁלִּי") { page = .shop }.buttonStyle(Pill(tint:honey,dark:true))
                Spacer()
                if child.mistakes.values.contains(where:{$0 > 0}) { Button("תִּרְגּוּל חוֹזֵר") { page = .practice } }
                if !child.personal.isEmpty {
                    Menu("הַסִּפּוּרִים שֶׁלִּי") {
                        ForEach(child.personal.indices,id:\.self) { i in
                            Button(child.personal[i].name) { page = .custom(i) }
                        }
                    }.frame(width:170)
                }
                Button("🔒 הורים") { ask(false) }.buttonStyle(Pill(tint:paper,dark:true))
            }
            HStack(spacing:12) {
                ForEach(worlds.indices,id:\.self) { n in
                    let indices = Book.all.indices.filter { Book.all[$0].world == n }
                    let accessible = indices.contains { $0 >= child.start && $0 <= child.journey.story }
                    Button {
                        world = n
                        chosen = indices.last { $0 <= child.journey.story } ?? chosen
                    } label: {
                        VStack(spacing:5) {
                            Text(symbols[n]).font(.system(size:32))
                            Text(accessible ? worlds[n] : "🔒  \(n+1)").font(.headline).lineLimit(1).minimumScaleFactor(0.65)
                        }.frame(maxWidth:.infinity).padding(.vertical,10)
                            .background(world == n ? honey : paper.opacity(0.86),in:RoundedRectangle(cornerRadius:18))
                    }.buttonStyle(.plain).disabled(!accessible).opacity(accessible ? 1 : 0.58)
                }
            }
            HStack(spacing:26) {
                VStack(spacing:14) {
                    Button {
                        page = .hebrewArcade
                    } label: {
                        Label("מִשְׂחָקוֹנִים בְּעִבְרִית", systemImage:"gamecontroller.fill")
                            .frame(maxWidth:.infinity)
                    }.buttonStyle(Pill(tint:honey,dark:true))
                    Text(worlds[world]).labelTitle(34)
                    ScrollView {
                        VStack(spacing:9) {
                            ForEach(Book.all.indices.filter { Book.all[$0].world == world },id:\.self) { i in
                                let blocked = i > child.journey.story || i < child.start
                                Button { chosen = i } label: {
                                    HStack {
                                        Text(blocked ? "🔒" : i < child.journey.story ? "✅" : "📍")
                                        Text(Book.all[i].name).font(.system(size:21,weight:.bold))
                                        Spacer()
                                        if i == child.journey.story { Text("\(games.firstIndex(of:child.journey.game) ?? 0) / 3").environment(\.layoutDirection,.leftToRight) }
                                    }.padding(13).background(i == chosen ? honey : Color.white.opacity(0.8),in:RoundedRectangle(cornerRadius:15))
                                }.buttonStyle(.plain).disabled(blocked).opacity(blocked ? 0.65 : 1)
                            }
                        }
                    }
                    Text("כָּל שָׁלוֹשׁ הַמְּשִׂימוֹת פּוֹתְחוֹת אֶת הַסִּפּוּר הַבָּא").font(.headline)
                }.frame(maxWidth:400).card()
                VStack(spacing:9) {
                    HStack(spacing:18) {
                        Buddy(icon:child.animal,size:54,hat:child.worn)
                        GuideButton(voice:guide,play:explainMap).help("הוראות")
                        Button("🌎 English") {
                            if library.openEnglish() { page = .english }
                        }.buttonStyle(Pill(tint: .indigo))
                        MicButton(open:$micOpen)
                    }.labelStyle(.iconOnly)
                    Text(Book.all[chosen].name).labelTitle(34)
                    Text(Book.mission(chosen,.pictures).units[0].text)
                        .font(.system(size:26,weight:.medium)).multilineTextAlignment(.center).lineLimit(2)
                        .fixedSize(horizontal:false,vertical:true)
                    if child.journey.story == Book.all.count { Text("כָּל הַכָּבוֹד! הַמַּסָּע הֻשְׁלַם").font(.title2.bold()) }
                    ForEach(games.indices,id:\.self) { i in
                        let current = chosen == child.journey.story
                        let active = current && games[i] == child.journey.game
                        let done = !current || i < (games.firstIndex(of:child.journey.game) ?? 0)
                        Button {
                            replayGame = games[i]
                            page = .play(chosen)
                        } label: {
                            HStack {
                                Text(badges[i]).font(.largeTitle)
                                VStack(alignment:.leading,spacing:3) {
                                    Text(Book.mission(chosen,games[i]).name).font(.system(size:21,weight:.bold))
                                    Text(names[i]).font(.callout)
                                }
                                Spacer()
                                Text(done ? "✓  שׁוּב" : active ? "מַתְחִילִים  ←" : "🔒")
                            }.frame(maxWidth:485)
                        }.buttonStyle(Pill(tint:active ? colors[child.color] : paper,dark:!active)).disabled(!active && !done)
                    }
                    let minutes = child.log.filter { Calendar.current.isDateInToday($0.date) }.reduce(0.0){$0+$1.seconds}/60
                    ProgressView(value:min(minutes,Double(child.goal)),total:Double(child.goal)).tint(ocean).frame(maxWidth:350).padding(.top,12)
                    Text("הַיּוֹם קָרָאנוּ \(Int(minutes)) מִתּוֹךְ \(child.goal) דַּקּוֹת").font(.headline)
                }.frame(maxWidth:.infinity)
            }.padding(.vertical,8)
        }.padding(26)
        .onAppear { if child.guidesEnabled { explainMap() } }
        .onChange(of:chosen) { _,_ in if child.guidesEnabled { explainMap() } }
        .onDisappear { guide.stop() }
    }
}
final class Music {
    private var player: AVAudioPlayer?
    func set(_ enabled:Bool) {
        player?.stop()
        guard enabled else { return }
        var samples = [Int16]()
        for hz in [262.0,330,392,494,440,392,330,294] {
            for i in 0..<11025 {
                let t = Double(i)/22050
                samples.append(Int16(900*sin(2*Double.pi*hz*t)*sin(2*Double.pi*t)*exp(-4*t)))
            }
        }
        let bytes = UInt32(samples.count*2)
        var data = Data("RIFF".utf8)
        func append<T:FixedWidthInteger>(_ i:T) { withUnsafeBytes(of:i.littleEndian){data.append(contentsOf:$0)} }
        append(bytes+36); data.append(Data("WAVEfmt ".utf8)); append(UInt32(16))
        append(UInt16(1)); append(UInt16(1)); append(UInt32(22050)); append(UInt32(44100))
        append(UInt16(2)); append(UInt16(16)); data.append(Data("data".utf8)); append(bytes)
        samples.withUnsafeBytes { data.append(contentsOf:$0) }
        player = try? AVAudioPlayer(data:data)
        player?.numberOfLoops = -1
        player?.play()
    }
}
