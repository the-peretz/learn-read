import SwiftUI
import ReadingCore

struct Setup: View {
    var done: (Int)->Void
    var back: ()->Void
    @EnvironmentObject var library: Library
    @State private var name = ""
    @State private var girl = true
    @State private var avatar = "👧🏽"
    @State private var animal = "🦊"
    @State private var color = 0
    @State private var level = 0
    @State private var probe = 0
    @State private var message = ""
    @StateObject private var voice = Voice()
    private let prompts = ["דָּג","הַדָּג שָׂחָה בַּיָּם.","הַדָּג עָצַר לְיַד סֶלַע גָּדוֹל וְרָאָה סִירָה."]
    private let colorNames = ["טורקיז","אינדיגו","ורוד","כחול","סגול"] // Same order as colors.
    var body: some View {
        VStack(spacing:18) {
            Text("נָעִים לְהַכִּיר!").labelTitle(34)
            HStack(spacing:32) {
                VStack(spacing:18) {
                    TextField("אֵיךְ קוֹרְאִים לִי?",text:$name).textFieldStyle(.roundedBorder).font(.title2)
                    Picker("פְּנִיָּה",selection:$girl) {
                        Text("בַּת").tag(true); Text("בֵּן").tag(false)
                    }.pickerStyle(.segmented)
                    options(["👧🏽","👦🏻","👩🏿‍🦱","👦🏽","🧒🏼","👧🏻"],$avatar)
                    Text("הֶחָבֵר שֶׁלִּי").labelTitle(20)
                    options(["🦊","🐯","🦄","🐲","🐨","🐱"],$animal)
                    HStack {
                        ForEach(colors.indices,id:\.self) { i in
                            Button { color = i } label: {
                                Circle().fill(colors[i]).frame(width:38,height:38).overlay {
                                    if color == i { Image(systemName:"checkmark").foregroundStyle(.white) }
                                }
                            }.buttonStyle(.plain)
                                .accessibilityLabel(colorNames[i])
                                .accessibilityAddTraits(color == i ? .isSelected : [])
                        }
                    }
                    Buddy(icon:animal,size:64)
                }.frame(width:360)
                Divider().frame(height:390)
                VStack(spacing:18) {
                    Text("מֵאֵיפֹה נַתְחִיל?").labelTitle(24)
                    Text("אפשר לקרוא בקול כדי לקבל המלצה, או לבחור עולם התחלה עם הורה.").multilineTextAlignment(.center)
                    Text(prompts[probe]).font(.system(size:31)).frame(minHeight:96)
                    Button(voice.listening ? "סִיּוּם יָדָנִי" : "🎙  נִסָּיוֹן קְרִיאָה") {
                        if voice.listening { voice.finish() }
                        else {
                            voice.start(prompts[probe],second:false) { m in
                                let check = InputCheck(m)
                                guard check == .ok else { message = check.instruction; return }
                                let first = m["final"] ?? ""
                                let transcript = first.isEmpty ? (m["second"] ?? "") : first
                                if Alignment.full(prompts[probe],transcript) {
                                    level = [1,3,5][probe]
                                    probe = min(probe+1,2)
                                    message = "המלצת התחלה לפי המילים שזוהו"
                                } else { message = "אפשר לנסות שוב או לבחור יחד עם הורה" }
                            }
                        }
                    }.disabled(voice.waiting)
                    Text(voice.listening ? (voice.phase == .quiet ? "מַקְשִׁיבִים…" : "שׁוֹמְעִים קוֹל! הַבְּדִיקָה תַּתְחִיל לְבַד") : voice.starting ? "מַפְעִילִים מִיקְרוֹפוֹן…" : voice.waiting ? "בּוֹדְקִים…" : voice.error.isEmpty ? message : voice.error).frame(height:40)
                    Text("בתרגילי אותיות אפשר לומר את שם האות או את הצליל שלה.").font(.caption).multilineTextAlignment(.center)
                    Picker("עולם", selection:$level) {
                        ForEach(worlds.indices,id:\.self) { i in Text(symbols[i]+" "+worlds[i]).tag(i) }
                    }
                }.frame(width:330)
            }.card()
            HStack {
                Button("חֲזָרָה",action:back).buttonStyle(Pill(tint:paper,dark:true))
                Button("לַמַּפָּה  ←") {
                    let i = Book.all.firstIndex { $0.world == level } ?? 0
                    let c = Child(name:String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(20)),girl:girl,avatar:avatar,animal:animal,color:color,start:i,journey:Journey(story:i))
                    if library.save(library.children+[c]) { done(library.children.count-1) }
                }.disabled(name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || voice.waiting || voice.listening)
            }
        }.onDisappear { voice.stop() }
    }
    func options(_ items:[String],_ selection:Binding<String>) -> some View {
        HStack {
            ForEach(items,id:\.self) { item in
                Button { selection.wrappedValue = item } label: {
                    Text(item).font(.system(size:32)).padding(6)
                        .background(selection.wrappedValue == item ? honey : Color.clear,in:Circle())
                }.buttonStyle(.plain)
            }
        }
    }
}
struct Shop: View {
    var back: ()->Void
    @EnvironmentObject var library: Library
    var c: Child { library.child }
    var body: some View {
        ScrollView { shopContent }
    }

    private var shopContent: some View {
        VStack(spacing:18) {
            HStack {
                Button("חֲזָרָה לַמַּפָּה",action:back)
                Spacer()
                Text("לִקְנִיּוֹת  ⭐ \(c.points)   •   🍎 \(c.treats)").labelTitle(22)
                ScoreButton()
            }
            Text("הַבַּיִת שֶׁלִּי").labelTitle(34)
            HStack {
                ForEach(c.rewards.filter { ["🪴","🧸","🎏"].contains($0) },id:\.self) { Text($0).font(.system(size:56)) }
                Buddy(icon:c.animal,size:106,hat:c.worn)
                Text(c.avatar).font(.system(size:100))
            }
            HStack {
                ForEach(Child.shopItems,id:\.self) { item in
                    let owned = c.rewards.contains(item)
                    Button {
                        library.change { p in
                            if !owned && p.points >= Child.itemCost { p.points -= Child.itemCost; p.rewards.append(item) }
                            if !["🪴","🧸","🎏"].contains(item) { p.worn = p.worn == item ? "" : item }
                        }
                    } label: {
                        VStack { Text(item).font(.largeTitle); Text(owned ? "✓" : "\(Child.itemCost) ⭐") }
                    }.buttonStyle(Pill(tint:paper,dark:true)).disabled(!owned && c.points < Child.itemCost)
                }
            }
            let gifts = EnglishGift.allCases.filter { c.rewards.contains($0.id) }
            if !gifts.isEmpty {
                ScrollView(.horizontal) {
                    HStack {
                        Text("מתנות מאנגלית").font(.headline)
                        ForEach(gifts,id:\.self) { gift in
                            if gift.wearable {
                                Button(gift.icon + (c.worn == gift.icon ? " ✓" : "")) {
                                    library.change { $0.worn = $0.worn == gift.icon ? "" : gift.icon }
                                }.buttonStyle(.bordered).help(gift.title)
                            } else { Text(gift.icon).help(gift.title) }
                        }
                    }.font(.title)
                }.frame(height:52)
            }
            Text("הַמַּדְבֵּקוֹת שֶׁלִּי  ·  \(c.stickers.count)").labelTitle(24)
            Text(c.rewards.filter { symbols.contains($0) }.joined(separator:"  ")).font(.title)
            ScrollView(.horizontal) {
                HStack {
                    if c.stickers.isEmpty { Text("בְּסוֹף כָּל סִפּוּר מְחַכָּה מַדְבֵּקָה!").font(.title3) }
                    ForEach(c.stickers.indices,id:\.self) { i in Text(c.stickers[i]).font(.system(size:52)).card(12) }
                }.padding()
            }.frame(height:136)
        }.padding(36)
    }
}

struct ScoreButton: View {
    @EnvironmentObject private var library: Library
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            HStack(spacing:7) {
                Text("⭐")
                Text(library.child.totalPoints, format:.number)
                    .font(.system(size:25,weight:.heavy,design:.rounded)).monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.easeOut(duration:0.35),value:library.child.totalPoints)
                Divider().frame(height:23)
                Text("🏆")
            }
            .font(.title2).fixedSize().padding(.horizontal,14).padding(.vertical,8)
            .foregroundStyle(ink).background(paper,in:Capsule())
            .overlay(Capsule().strokeBorder(honey,lineWidth:3))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("טבלת הניקוד, צברת עד עכשיו \(library.child.totalPoints) נקודות")
        .help("טַבְלַת הַנִּקּוּד")
        .sheet(isPresented:$showing) {
            Scoreboard(rows:Standing.table(library.children), selected:library.child.id)
                .environment(\.layoutDirection,.rightToLeft)
        }
    }
}

extension GameTable {
    var title: String {
        switch self {
        case .hebrew(let game): return game.card.icon + " " + game.card.title
        case .english(let game): return game.icon + " " + game.rawValue
        case .reading(let game):
            let i = games.firstIndex(of:game)!
            return badges[i] + " " + names[i]
        }
    }

    var options: [GameTable] {
        switch self {
        case .english: EnglishGame.allCases.map(GameTable.english)
        case .hebrew, .reading: HebrewMiniGame.allCases.map(GameTable.hebrew) + games.map(GameTable.reading)
        }
    }

    var rules: String {
        switch self {
        case .reading: "10 נְקֻדּוֹת עַל כָּל קֶטַע שֶׁמְּסַיְּמִים"
        case .english(.repeatAfterMe): "10 נְקֻדּוֹת לְהַאֲזָנָה מְלֵאָה • 5 עִם עֶזְרָה"
        default: "10 נְקֻדּוֹת בַּנִּסָּיוֹן הָרִאשׁוֹן • 5 עִם רֶמֶז אוֹ אַחֲרֵי טָעוּת"
        }
    }
}

struct GameScoreButton: View {
    @EnvironmentObject private var library: Library
    let table: GameTable
    var overview = false
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            HStack(spacing:6) {
                Text("🏆")
                Text(overview ? "נִקּוּד" : "\(library.child.score(table))")
                    .monospacedDigit().contentTransition(.numericText())
            }.labelTitle(20).fixedSize().padding(.horizontal,12).padding(.vertical,7)
                .background(paper,in:Capsule()).overlay(Capsule().strokeBorder(honey,lineWidth:2))
        }.buttonStyle(.plain)
        .help("טבלאות הניקוד של המשחקים")
        .accessibilityLabel(overview ? "טבלאות המשחקים" : "\(table.title), \(library.child.score(table)) נקודות, פתיחת הטבלה")
        .sheet(isPresented:$showing) {
            GameScores(initial:table).environment(\.layoutDirection,.rightToLeft)
        }
    }
}

struct GameScores: View {
    @EnvironmentObject private var library: Library
    @State private var table: GameTable
    init(initial: GameTable) { _table = State(initialValue:initial) }

    var body: some View {
        Scoreboard(rows:Standing.table(library.children,game:table),selected:library.child.id, game:$table)
    }
}

struct Scoreboard: View {
    let rows: [Standing]
    let selected: UUID
    var game: Binding<GameTable>? = nil
    private var unit: String { game == nil ? "⭐" : "נְק׳" }
    @Environment(\.dismiss) private var dismiss

    private func message(_ me: Standing) -> String {
        if game == nil && rows.count == 1 { return "כָּל סִפּוּר שֶׁמְּסַיְּמִים מוֹסִיף כּוֹכָבִים!" }
        if me.rank == 1 { return "אֵיזֶה יוֹפִי! מָקוֹם רִאשׁוֹן!" }
        let gap = (rows.first?.score ?? me.score) - me.score
        if game != nil { return "עוֹד \(gap) נְקֻדּוֹת לְמָקוֹם רִאשׁוֹן מְשֻׁתָּף!" }
        let needed = gap + 1
        return "עוֹד \(needed) נְקֻדּוֹת כְּדֵי לַעֲקֹף אֶת הַשִּׂיא!"
    }

    var body: some View {
        VStack(spacing:16) {
            Text("🏆  טַבְלַת הַנִּקּוּד").labelTitle(34)
            if let game {
                Picker("מִשְׂחָק",selection:game) {
                    ForEach(game.wrappedValue.options,id:\.self) { option in
                        Text(option.title).tag(option)
                    }
                }.font(.title2.bold()).controlSize(.large)
                Text(game.wrappedValue.rules).font(.title3.bold()).foregroundStyle(ocean)
            }
            if let me = rows.first(where:{ $0.id == selected }) {
                Text("הַמָּקוֹם שֶׁלִּי  \(me.rank)    •    \(unit) \(me.score)").labelTitle(23)
                Text(message(me)).font(.title3.bold()).foregroundStyle(ocean)
            } else if game != nil {
                Text("סַיְּמוּ סִיבוּב כְּדֵי לְהִצְטָרֵף לַטַּבְלָה!").labelTitle(22)
            }
            ScrollView {
                VStack(spacing:8) {
                    ForEach(rows) { row in
                        HStack(spacing:12) {
                            Text(row.rank <= 3 ? ["🥇","🥈","🥉"][row.rank-1] : "\(row.rank)")
                                .frame(width:42)
                            Text(row.avatar)
                            Text(row.name).lineLimit(1)
                            if row.id == selected { Text("אֲנִי").font(.headline).foregroundStyle(ocean) }
                            Spacer()
                            Text("\(unit) \(row.score)").monospacedDigit().fixedSize()
                        }
                        .labelTitle(23).padding(14)
                        .background(row.id == selected ? honey.opacity(0.36) : Color.white,
                                    in:RoundedRectangle(cornerRadius:18))
                    }
                }
            }.frame(height:min(game == nil ? 320 : 245,CGFloat(rows.count)*72))
            Text(game != nil ? "הַנְּקֻדּוֹת הָאֵלֶּה נִשְׁמָרוֹת רַק בַּמִּשְׂחָק הַזֶּה." : "הַנְּקֻדּוֹת נִשְׁמָרוֹת בַּטַּבְלָה גַּם אַחֲרֵי קְנִיָּה.").font(.title3)
            Button("חֲזָרָה לַמִּשְׂחָק") { dismiss() }.buttonStyle(Pill()).keyboardShortcut(.cancelAction)
        }.padding(28).frame(width:550).foregroundStyle(ink).background(paper)
    }
}
