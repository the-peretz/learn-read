import SwiftUI
import ReadingCore

extension EnglishGame {
    var icon: String {
        switch self {
        case .listen: "👂"
        case .memory: "🃏"
        case .bubbles: "🫧"
        case .spell: "🔤"
        case .color: "🎨"
        case .place: "🪑"
        case .shopping: "🛒"
        case .monster: "👾"
        case .repeatAfterMe: "🎤"
        case .train: "🚂"
        case .detective: "🕵️"
        case .stories: "📖"
        case .conversation: "💬"
        case .missing: "🧩"
        case .daily: "🎯"
        case .twins: "👯"
        case .pop: "🫧"
        case .uppercase: "🔦"
        case .crocodile: "🐊"
        case .rocket: "🚀"
        case .lowercase: "🔎"
        case .disappearing: "🪄"
        case .sound: "🔊"
        case .pairs: "🪞"
        case .suitcase: "🧳"
        case .monkey: "🐒"
        case .wheel: "🎡"
        case .frozen: "🧊"
        case .catchObjects: "🥅"
        case .hidden: "🔭"
        case .mystery: "🎁"
        case .robot: "🤖"
        case .simon: "🙋"
        case .scene: "🏞️"
        case .chef: "🧑‍🍳"
        case .telephone: "☎️"
        case .treasure: "🗺️"
        }
    }

    var instruction: String {
        switch self {
        case .listen: "הקשיבו ובחרו תמונה"
        case .memory: "חברו שם לתמונה"
        case .bubbles: "פוצצו את האות ששמעתם"
        case .spell: "הרכיבו מילה משמאל לימין"
        case .color: "בחרו צבע לצורה"
        case .place: "קודם נבחר חפץ, ואז מקום"
        case .shopping: "הכניסו לסל לפי הסדר"
        case .monster: "מה המפלצת רוצה לאכול?"
        case .repeatAfterMe: "רוצים לחזור בקול?"
        case .train: "סדרו קרונות לפי המשפט"
        case .detective: "איזו תמונה מתאימה למשפט?"
        case .stories: "הקשיבו לסיפור וענו על השאלה"
        case .conversation: "איזו תשובה מתאימה?"
        case .missing: "איזו אות חסרה?"
        case .daily: "חמש משימות אישיות"
        case .twins: "מצאו את התאומים"
        case .pop: "פוצצו בועות לפי הסדר"
        case .uppercase: "חפשו את האות הגדולה בפנס"
        case .crocodile: "האכילו את התנין באות"
        case .rocket: "השלימו רצף של אותיות"
        case .lowercase: "חפשו את האות הקטנה"
        case .disappearing: "איזו אות נעלמה?"
        case .sound: "באיזו מילה שומעים את הצליל?"
        case .pairs: "חברו הקלטה לתמונה"
        case .suitcase: "זכרו מה היה במזוודה"
        case .monkey: "חקו את הקוף לפי הסדר"
        case .wheel: "סובבו ופתרו חידה"
        case .frozen: "בואו נמיס את הקרח בעזרת רמזים"
        case .catchObjects: "תפסו לפי הסדר"
        case .hidden: "מצאו את החפץ המסתתר"
        case .mystery: "מה בקופסה?"
        case .robot: "הזיזו את הרובוט לפי ההוראות"
        case .simon: "אם סיימון לא אמר, לחצו עצור"
        case .scene: "בנו תמונה לפי התיאור"
        case .chef: "בחרו מרכיבים ואז בשלו"
        case .telephone: "שחזרו את המשפט בתמונות"
        case .treasure: "עקבו אחרי המסלול לאוצר"
        }
    }
}

struct EnglishPlay: View {
    @EnvironmentObject private var library: Library
    let child: Child
    let progress: EnglishProgress
    let step: EnglishCheckpoint
    let session: EnglishSession
    let exercise: EnglishRound
    @ObservedObject var audio: EnglishAudio
    let start: (EnglishPlan) -> Void
    let leave: () -> Void
    @StateObject private var models = EnglishModels()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var heard = false
    @State private var ready = false
    @State private var inspect = false
    @State private var clue = 0
    @State private var light: Int?
    @State private var still = true
    @State private var drifting = false
    @State private var spin = 0.0
    @State private var choiceAudioError = false

    private var game: EnglishGame { session.plan.game }
    private var preview: Bool {
        [.disappearing,.suitcase,.wheel].contains(game) && !ready && session.selected.isEmpty &&
            session.mistakes == 0 && !step.complete
    }
    private var revealing: Bool { step.helped || step.visual || step.complete }
    private var canAnswer: Bool {
        heard || step.visual || [.uppercase,.lowercase,.twins,.memory,.pairs,.disappearing,.rocket].contains(game)
    }
    private var selected: [EnglishTile] { session.selected.compactMap { exercise.tiles.indices.contains($0) ? exercise.tiles[$0] : nil } }
    private var clues: [String] { exercise.cue.components(separatedBy:". ") }
    private var riddle: Bool { [.wheel,.frozen,.mystery].contains(game) }
    private var cue: String {
        if riddle { return clues.prefix(clue + 1).joined(separator:". ") }
        if game == .listen, exercise.cue == exercise.target.id, progress.guidanceLevel(.meaning) > 1 { return "Find the picture for the word " + exercise.cue + "." }
        return exercise.cue
    }

    var body: some View {
        VStack(spacing:12) {
            HStack {
                EnglishPicture(game.icon,42).accessibilityHidden(true)
                Text(game.rawValue).labelTitle(23).lineLimit(1).minimumScaleFactor(0.68)
                GameScoreButton(table:.english(step.scoringGame ?? game))
                Spacer()
                Text(step.complete ? "כל הכבוד! +\(step.gameAward)" : game.instruction).labelTitle(24).lineLimit(2).minimumScaleFactor(0.75)
                Spacer()
                Button("דילוג",action:leave).buttonStyle(Pill(tint:paper,dark:true))
            }
            GeometryReader { bounds in
                ScrollView {
                    playArea.frame(minHeight:bounds.size.height)
                }
            }
            controls
        }.onAppear {
            if child.englishNarration && game != .wheel { replay() }
        }.onDisappear { models.cancel(); audio.stop() }
        .onChange(of:child.id) { models.cancel() }
        .onChange(of:progress.settings) { models.cancel() }
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.willResignActiveNotification)) { _ in
            models.cancel()
        }
    }

    private var playArea: some View {
        VStack(spacing:13) {
            scene
            modelControls
            if revealing {
                if exercise.soundIndex == nil {
                    Text(session.printedCue).labelTitle(min(31,child.font)).multilineTextAlignment(.center)
                        .environment(\.layoutDirection,.leftToRight)
                }
                Text(exercise.hint).font(.title3.bold())
            }
            if step.visual || choiceAudioError {
                Text("אפשר להמשיך בעזרת התמונות. להורים — בדקו את השמע עבור " + exercise.target.id).font(.headline)
            }
            if preview {
                Button(game == .wheel ? "סיבוב!" : "זכרתי!") {
                    ready = true
                    if game == .wheel {
                        withAnimation(reduceMotion ? nil : .easeOut(duration:1.1)) { spin = 1080 }
                        replay()
                    }
                }.keyboardShortcut(.defaultAction)
            } else {
                board
            }
            if !session.mismatch.isEmpty && !step.complete {
                Text("כמעט! ננסה יחד").labelTitle(20)
            }
        }.frame(maxWidth:.infinity).card(17).padding(12)
    }

    @ViewBuilder private var modelControls: some View {
        if !models.message.isEmpty { Text(models.message).font(.headline) }
        if models.busy {
            Button("ביטול") { models.cancel() }
        } else if game == .repeatAfterMe, progress.settings.captureEnabled, !step.complete, !step.visual {
            Button("🎤 לדבר עכשיו") {
                audio.stop()
                models.listen(exercise.target.id,settings:progress.settings) {
                    library.updateEnglish(child.id,.voiced(UUID()),at:step)
                }
            }.disabled(!heard)
        } else if step.complete, step.remaining?.isEmpty != false, progress.settings.generationEnabled,
                  [.listen,.detective,.stories].contains(game) {
            Button("✨ משימה אישית") {
                audio.stop()
                let prepared = plan(game)
                let known = progress.items.keys.filter { $0.skill == .meaning }.map(\.id)
                guard let request = EnglishProposal(game,known:known,level:prepared.level,seed:prepared.seed)
                else { start(prepared); return }
                models.generate(request,settings:progress.settings) { accepted in
                    guard library.child.id == child.id, library.child.english?.checkpoint == step,
                          library.child.english?.settings.generationEnabled == true else { return }
                    start(accepted ?? prepared)
                }
            }
        }
    }

    private var controls: some View {
        HStack(spacing:12) {
            let needsCue = !canAnswer && !preview && !step.complete && !inspect
            Button(needsCue ? "🔊 קודם מקשיבים" : "🔊 האזנה") { replay() }.buttonStyle(Pill(tint:honey,dark:true))
            if step.complete {
                if step.remaining?.isEmpty == false {
                    Button("המשימה הבאה ←") { library.updateEnglish(child.id,.next,at:step) }
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("עוד סיבוב") { start(plan(step.scoringGame ?? game)) }
                    let games = EnglishGame.arcade
                    let next = games[(session.plan.seed + 1) % games.count]
                    Button("הפסקת משחק " + next.icon) { start(plan(next)) }
                    Button("חזרה למפה",action:leave).keyboardShortcut(.defaultAction)
                }
            } else {
                Button("עזרה בעברית") {
                    if step.helped || library.updateEnglish(child.id,.help,at:step) { replay(help:true) }
                }.buttonStyle(Pill(tint:paper,dark:true))
                if !preview, exercise.mode != .pairs && exercise.mode != .listenOnly {
                    Button(inspect ? "✓ בחירה" : "👂 שמות") { inspect.toggle() }
                }
                if !reduceMotion && (game == .catchObjects || game == .bubbles || game == .pop) {
                    Button(still ? "בתנועה" : "ללא תנועה") {
                        still.toggle()
                        if !still {
                            withAnimation(.easeInOut(duration:1.4).repeatForever()) { drifting = true }
                        } else { drifting = false }
                    }
                }
                if game == .uppercase { Button("🔦") { light = ((light ?? -1) + 1) % exercise.tiles.count } }
                if riddle && clue + 1 < clues.count && !preview {
                    Button("רמז נוסף") {
                        guard step.extraClue == true || library.updateEnglish(child.id,.extraClue,at:step) else { return }
                        clue += 1
                        replay()
                    }
                }
            }
        }
    }

    private func plan(_ next: EnglishGame) -> EnglishPlan {
        progress.plan(next,world:exercise.world,seed:Int.random(in:0..<100000))
    }

    private func replay(help: Bool = false) {
        models.cancel()
        var clips: [EnglishAudio.Clip] = []
        if help || step.helped || step.complete {
            clips.append(EnglishAudio.hebrew(exercise.hint))
        } else if progress.guidanceLevel(exercise.target.skill) == 0 {
            clips.append(EnglishAudio.hebrew(game.instruction))
        } else if game == .listen, exercise.cue == exercise.target.id, progress.guidanceLevel(.meaning) == 1 {
            clips.append(EnglishAudio.hebrew("איפה"))
        }
        if let index = exercise.soundIndex {
            clips.append(EnglishAudio.sound(exercise.target.id,index))
        } else {
            clips.append(EnglishAudio.english(cue))
        }
        guard let current = library.child.english?.checkpoint, current.round == step.round else { return }
        audio.play(clips) { success in
            guard library.child.id == child.id, library.child.english?.checkpoint == current else { return }
            if success { heard = true }
            else if !current.complete { library.updateEnglish(child.id,.visual,at:current) }
        }
    }

    private func choose(_ i: Int) {
        models.cancel()
        let tile = exercise.tiles[i]
        if inspect || step.complete {
            if !step.complete && exercise.mode == .recognition && game != .conversation && !step.helped {
                guard library.updateEnglish(child.id,.help,at:step) else { return }
            }
            playTile(tile)
            return
        }
        if game == .uppercase, light != i && !revealing {
            light = i
            return
        }
        guard library.updateEnglish(child.id,.choose(i),at:step),
              let updated = library.child.english?.checkpoint else { return }
        audio.stop()
        if updated.complete {
            if child.sounds { NSSound(named:"Glass")?.play() }
            if child.englishNarration { playTile(tile) }
        } else if exercise.mode == .pairs {
            playTile(tile)
        } else if updated.helped && child.englishNarration {
            replay(help:true)
        } else if child.sounds { NSSound(named:"Pop")?.play() }
    }

    private func playTile(_ tile: EnglishTile) {
        audio.play([EnglishAudio.english(tile.voice)]) { ok in
            if !ok {
                choiceAudioError = true
                if exercise.mode == .pairs, let active = library.child.english?.checkpoint,
                   active.round == step.round, library.child.id == child.id, !active.complete {
                    library.updateEnglish(child.id,.visual,at:active)
                }
            }
        }
    }

    @ViewBuilder private var board: some View {
        if exercise.mode == .listenOnly {
            Button("סיימתי להקשיב") { choose(0) }.disabled(!canAnswer)
        } else {
            if game == .uppercase && !revealing {
                Text("הזיזו את הפנס בלחיצה. לחצו שוב כדי לבחור.").font(.headline)
            }
            let count = exercise.tiles.count
            let columns = count > 10 ? 4 : count > 5 ? (count + 1) / 2 : count
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:14),count:columns),spacing:14) {
                ForEach(exercise.tiles.indices,id:\.self) { i in
                    tile(i)
                }
            }
            .frame(maxWidth:CGFloat(columns) * (count <= 5 ? 208 : 166))
            .padding(12)
            .background(game == .uppercase ? ink.opacity(0.96) : game == .hidden ? .mint.opacity(0.22) : .clear,
                        in:RoundedRectangle(cornerRadius:24))
            .environment(\.layoutDirection,.leftToRight)
        }
    }

    private func tile(_ i: Int) -> some View {
        let card = exercise.tiles[i]
        let taken = session.selected.contains(i) && !session.reusable
        let recommended = revealing && (step.complete ? taken : session.nextTile == i)
        let pairBack = exercise.mode == .pairs && !taken && !recommended && !session.mismatch.contains(i)
        let dark = game == .uppercase && light != i && !revealing
        let face = choiceAudioError && card.face == "🔊" ? card.key : card.face
        let front = pairBack ? "❔" : dark ? "·" : face
        let height: CGFloat = exercise.tiles.count > 10 ? 75 : exercise.tiles.count <= 5 ? 150 : 107
        let bubble = game == .pop || game == .bubbles
        let shape = RoundedRectangle(cornerRadius:bubble ? height / 2 : 19, style:bubble ? .circular : .continuous)
        let fill = recommended ? honey : dark ? .indigo.opacity(0.35) : pairBack || bubble ? .cyan.opacity(0.22) : .white
        return Button { choose(i) } label: {
            Group {
                if pairBack {
                    ZStack {
                        Circle().fill(.white.opacity(0.70)).frame(width:height*0.68,height:height*0.68)
                        Image(systemName:"questionmark").font(.system(size:height*0.39,weight:.heavy,design:.rounded))
                            .foregroundStyle(ocean)
                    }.accessibilityElement(children:.ignore).accessibilityLabel("קלף הפוך")
                } else if let arrangement = card.arrangement, !dark {
                    EnglishSceneChoice(scene:arrangement)
                } else {
                    EnglishPicture(front, EnglishArt.hasArt(front) ? height*0.77 : min(child.font,front.count > 3 ? 31 : 57))
                }
            }
                .frame(maxWidth:.infinity,minHeight:height)
                .background(fill,in:shape)
                .overlay(shape.stroke(recommended ? ocean : ocean.opacity(0.2),lineWidth:3))
                .overlay(alignment:.topTrailing) {
                    if taken { Text("✓").font(.title2.bold()).foregroundStyle(ocean).padding(5) }
                    if game == .uppercase && light == i { Text("🔦").font(.title) }
                }
        }
        .buttonStyle(EnglishTileStyle())
        .modifier(EnglishCelebration(active:taken || (step.complete && recommended)))
        .offset(y:!reduceMotion && !still && drifting ? (i.isMultiple(of:2) ? 8 : -8) : 0)
        .disabled(!inspect && !step.complete && (!canAnswer || taken))
    }

    @ViewBuilder private var scene: some View {
        switch game {
        case .color:
            Image(systemName:exercise.scene + ".fill").font(.system(size:105))
                .foregroundStyle(paint).shadow(color:ink.opacity(0.18),radius:4,y:4)
        case .place:
            let object = selected.first?.face ?? "❔"
            EnglishPicture(exercise.scene,72).frame(width:250,height:164)
                .overlay {
                    if !selected.isEmpty {
                        EnglishPicture(object,40)
                            .offset(x:placementX,y:placementY)
                    }
                }
        case .robot, .treasure:
            grid
        case .missing, .disappearing:
            EnglishPicture(session.letterScene(preview:preview),60).environment(\.layoutDirection,.leftToRight)
        case .suitcase:
            let before = exercise.solution.map(EnglishCatalog.picture).joined(separator:" ")
            EnglishPicture(preview ? before : "🧳",60).environment(\.layoutDirection,.leftToRight)
            if !preview { trail }
        case .rocket:
            HStack {
                EnglishPicture(exercise.scene,52)
                trail
            }.environment(\.layoutDirection,.leftToRight)
        case .wheel, .frozen, .mystery:
            HStack {
                if game == .wheel {
                    EnglishPicture("🎡",85).rotationEffect(.degrees(spin))
                    if !preview { Text(exercise.scene).labelTitle(24) }
                } else if game == .frozen {
                    EnglishPicture(step.complete ? EnglishCatalog.picture(exercise.target.id) : String(repeating:"🧊",count:max(1,clues.count-clue)),70)
                } else {
                    EnglishPicture(step.complete ? EnglishCatalog.picture(exercise.target.id) : "🎁",88)
                }
                if !preview && !revealing { Text(cue).labelTitle(24) }
            }.environment(\.layoutDirection,.leftToRight)
        case .scene:
            HStack(alignment:.bottom) {
                ForEach(0..<3,id:\.self) { index in
                    EnglishPicture(selected.indices.contains(index) ? selected[index].face : "◌",[65,38,90][index])
                }
            }.environment(\.layoutDirection,.leftToRight)
        case .repeatAfterMe:
            EnglishPicture(exercise.scene,107)
            Text(exercise.target.id).labelTitle(child.font)
        default:
            if !exercise.scene.isEmpty {
                EnglishPicture(exercise.scene,65)
                    .environment(\.layoutDirection,.leftToRight)
            } else {
                Button { replay() } label: {
                    HStack(spacing:18) {
                        EnglishPicture("🎧",72).accessibilityHidden(true)
                        VStack(alignment:.leading,spacing:5) {
                            Text(heard || revealing ? "נשמע שוב" : "לחצו והקשיבו").labelTitle(23)
                            HStack(spacing:4) {
                                ForEach(0..<19,id:\.self) { i in
                                    Capsule().fill(ocean).frame(width:4,height:CGFloat(5+(i*13)%22))
                                }
                            }.frame(height:28)
                        }
                    }.padding(.horizontal,24).padding(.vertical,9)
                        .background(.mint.opacity(0.14),in:Capsule())
                }.buttonStyle(.plain)
            }
            if exercise.mode == .sequence { trail }
            if step.complete && [.monster,.crocodile,.conversation].contains(game) {
                Text(selected.last?.voice ?? "").labelTitle(25)
            }
        }
    }

    private var placementX: CGFloat {
        if selected.count == 1 { return -90 }
        return selected.last?.key == "beside" ? 76 : 0
    }

    private var placementY: CGFloat {
        switch selected.last?.key {
        case "under": 57
        case "on": -51
        default: 0
        }
    }

    private var paint: Color {
        switch selected.first?.key {
        case "red": .red
        case "yellow": .yellow
        case "blue": .blue
        case "green": .green
        case "orange": .orange
        case "purple": .purple
        default: .gray.opacity(0.35)
        }
    }

    private var trail: some View {
        let blanks = Array(repeating:"＿",count:max(0,exercise.solution.count - selected.count))
        return EnglishPicture((selected.map(\.face) + blanks).joined(separator:game == .spell ? "" : " "),32).environment(\.layoutDirection,.leftToRight)
    }

    private var grid: some View {
        let location = selected.reduce(0) { $0 + ($1.key == "right" ? 1 : 3) }
        return LazyVGrid(columns:Array(repeating:GridItem(.fixed(65)),count:3),spacing:5) {
            ForEach(0..<9,id:\.self) { i in
                EnglishPicture(location == i ? (step.complete && game == .treasure ? "💎" : exercise.scene) : "·",41).frame(width:65,height:55)
                    .background(i.isMultiple(of:2) ? .mint.opacity(0.28) : .orange.opacity(0.19),in:RoundedRectangle(cornerRadius:10))
            }
        }.environment(\.layoutDirection,.leftToRight)
    }
}

// Keep the visual cue legible while the first audio cue is playing.
private struct EnglishTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y:configuration.isPressed ? 2 : 0)
            .shadow(color:ink.opacity(0.12),radius:0,y:configuration.isPressed ? 1 : 3)
    }
}

private struct EnglishSceneChoice: View {
    let scene: EnglishArrangement

    @ViewBuilder private var landmark: some View {
        if scene.landmark == "🍽️" {
            VStack(spacing:0) {
                RoundedRectangle(cornerRadius:3).frame(width:58,height:8)
                HStack(spacing:30) {
                    Rectangle().frame(width:6,height:29)
                    Rectangle().frame(width:6,height:29)
                }
            }.foregroundStyle(.brown)
        } else {
            EnglishPicture(scene.landmark,scene.twoLandmarks ? 38 : 57)
        }
    }

    private var object: some View {
        EnglishPicture(scene.object,scene.twoLandmarks ? 28 : 32)
    }

    var body: some View {
        ZStack {
            switch scene.position {
            case .on:
                landmark.offset(y:16)
                object.offset(y:scene.landmark == "🍽️" ? -19 : -25)
            case .under:
                landmark.offset(y:-17)
                object.offset(y:28)
            case .beside:
                HStack(spacing:3) {
                    object
                    landmark
                    if scene.twoLandmarks { landmark }
                }
            case .behind:
                object.offset(x:-16,y:-9)
                landmark
            case .inside:
                landmark
                object.offset(y:scene.landmark == "📦" ? -14 : -4)
                if scene.landmark == "📦" {
                    RoundedRectangle(cornerRadius:3).fill(.brown).frame(width:43,height:17).offset(y:9)
                }
            case .between:
                HStack(spacing:2) { landmark; object; landmark }
            case .above:
                HStack(spacing:3) {
                    landmark
                    if scene.twoLandmarks { landmark }
                }.offset(y:22)
                object.offset(x:scene.twoLandmarks ? -22 : 0,y:-30)
            }
        }.frame(width:132,height:116)
            .accessibilityElement(children:.ignore)
            .accessibilityLabel(scene.object + " " + scene.position.rawValue + " " + scene.landmark)
    }
}
