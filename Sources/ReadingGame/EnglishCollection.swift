import SwiftUI
import ReadingCore

extension EnglishGift {
    var icon: String {
        switch self {
        case .backpack: "🎒"
        case .owl: "🦉"
        case .graduation: "🎓"
        case .crown: "👑"
        case .bookshelf: "📚"
        case .bronze: "🥉"
        case .silver: "🥈"
        case .gold: "🏆"
        case .fish: "🐟"
        case .coral: "🪸"
        case .seahorse: "🌊"
        case .turtle: "🐢"
        case .chest: "💎"
        case .dolphin: "🐬"
        case .castle: "🏰"
        case .kingdom: "🔮🏯"
        }
    }
    var title: String {
        switch self {
        case .backpack: "תיק"
        case .owl: "ינשוף"
        case .graduation: "כובע בוגרים"
        case .crown: "כתר האותיות"
        case .bookshelf: "ספרייה"
        case .bronze: "ארד"
        case .silver: "כסף"
        case .gold: "גביע הזהב"
        case .fish: "דג"
        case .coral: "אלמוג"
        case .seahorse: "סוסון ים"
        case .turtle: "צב"
        case .chest: "אוצר"
        case .dolphin: "דולפין"
        case .castle: "טירה"
        case .kingdom: "ממלכה קסומה"
        }
    }
}

struct EnglishCollectionView: View {
    @EnvironmentObject var library: Library
    let child: Child
    let progress: EnglishProgress
    let speak: ([EnglishAudio.Clip]) -> Void
    @State private var prompt: Int?
    @State private var fed: Int?
    @State private var feedback = ""
    private let cues = ["Feed the blue fish.","Feed the yellow fish."]
    private var collection: EnglishCollection { progress.collection }

    var body: some View {
        VStack(spacing:16) {
            Text("האקווריום שלי  •  \(collection.meals) ארוחות").labelTitle(24)
            aquarium
            Text("מתנות  •  \(collection.words) מילים  •  \(collection.letters.count) אותיות").labelTitle(23)
            LazyVGrid(columns:[GridItem(.adaptive(minimum:175))]) {
                ForEach(EnglishGift.allCases,id:\.self) { gift in
                    let owned = collection.owns(gift)
                    Button {
                        if gift.decoration {
                            var updated = collection
                            guard updated.place(gift), library.child.id == child.id else { return }
                            library.change { $0.english?.collection = updated }
                        } else if gift.wearable {
                            library.change { $0.worn = $0.worn == gift.icon ? "" : gift.icon }
                        }
                    } label: {
                        VStack {
                            if gift == .seahorse { Seahorse().frame(width:40,height:65) }
                            else { EnglishPicture(gift.icon,65).accessibilityHidden(true) }
                            Text(gift.title).font(.title3.bold())
                            Text("\(gift.goal) " + (gift.letters ? "אותיות" : "מילים")).font(.headline)
                            Text(!owned ? "🔒" : gift.decoration ? (collection.decorations.contains(gift) ? "הסרה" : "הצבה במים") :
                                    gift.wearable ? (child.worn == gift.icon ? "הסרה" : "לבישה") : "✓")
                        }.frame(maxWidth:.infinity).card(10)
                    }.buttonStyle(.plain).disabled(!owned || !(gift.decoration || gift.wearable))
                }
            }
            Text("פאזל האותיות  •  אות גדולה, אות קטנה ושם האות").labelTitle(21)
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:13)) {
                ForEach(EnglishCatalog.letters,id:\.id) { letter in
                    Text(letter.id).labelTitle(23).padding(9)
                        .background(collection.letters.contains(letter.id) ? honey : paper,in:RoundedRectangle(cornerRadius:10))
                }
            }.environment(\.layoutDirection,.leftToRight)
            Text("דרכון  •  \(collection.stamps.count) / 24").labelTitle(21)
            LazyVGrid(columns:[GridItem(.adaptive(minimum:165))]) {
                ForEach(EnglishCatalog.worldIDs.indices,id:\.self) { index in
                    VStack {
                        EnglishWorldScene(index:index).frame(height:78).clipShape(RoundedRectangle(cornerRadius:15))
                        Text(EnglishCatalog.worlds[index]).font(.headline)
                    }
                        .opacity(collection.stamps.contains(EnglishCatalog.worldIDs[index]) ? 1 : 0.35)
                }
            }
        }
    }

    private var aquarium: some View {
        VStack {
            EnglishTank(collection:collection,fed:fed) { i in
                if let prompt, prompt != i { feedback = "ננסה את הדג השני"; return }
                var updated = collection
                guard updated.feed(), library.child.id == child.id,
                      library.change({ $0.english?.collection = updated }) else { return }
                fed = i
                feedback = "בתיאבון! 💙"
                prompt = nil
            }
            if collection.owns(.fish) {
                HStack {
                    Button("🔊 משימה באנגלית") {
                        let index = prompt ?? Int.random(in:0..<2)
                        prompt = index
                        feedback = ""
                        speak([EnglishAudio.english(cues[index])])
                    }.buttonStyle(.bordered)
                    if let prompt { Text(cues[prompt]).font(.headline); Button("דילוג") { self.prompt = nil; feedback = "" }.buttonStyle(.bordered) }
                    else { Text("לחצו על דג להאכלה חינם") }
                    Text(feedback)
                }
            } else {
                Text("נכיר חמש אותיות ונקבל דג ראשון!").labelTitle(23).padding()
            }
        }.frame(maxWidth:.infinity).card(12)
    }
}

private struct Seahorse: View {
    var body: some View {
        Canvas { context, _ in
            var body = Path()
            body.move(to:.init(x:5,y:17))
            body.addCurve(to:.init(x:23,y:20),control1:.init(x:29,y:-4),control2:.init(x:34,y:11))
            body.addCurve(to:.init(x:26,y:45),control1:.init(x:1,y:32),control2:.init(x:20,y:42))
            body.addCurve(to:.init(x:15,y:51),control1:.init(x:43,y:61),control2:.init(x:8,y:65))
            context.stroke(body,with:.color(.orange),style:.init(lineWidth:8,lineCap:.round))
            context.fill(Path(ellipseIn:CGRect(x:12,y:4,width:16,height:15)),with:.color(.orange))
            context.fill(Path(ellipseIn:CGRect(x:15,y:8,width:5,height:5)),with:.color(ink))
            context.fill(Path(ellipseIn:CGRect(x:14,y:24,width:14,height:19)),with:.color(honey))
        }.accessibilityLabel("סוסון ים")
    }
}

private struct EnglishTank: View {
    let collection: EnglishCollection
    let fed: Int?
    let feed: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            TimelineView(.animation(minimumInterval:1/24,paused:reduceMotion || phase != .active)) { tick in
                let t = reduceMotion ? 0 : tick.date.timeIntervalSinceReferenceDate
                ZStack {
                    reef(t)
                    ForEach([EnglishGift.coral,.chest,.castle,.kingdom],id:\.self) { gift in
                        if collection.decorations.contains(gift) {
                            EnglishPicture(gift.icon,gift == .kingdom ? 67 : 81)
                                .position(x:width*anchor(gift),y:224).accessibilityLabel(gift.title)
                        }
                    }
                    if collection.owns(.seahorse) {
                        Seahorse().frame(width:40,height:65).position(x:width*0.12,y:122+sin(t)*12)
                    }
                    if collection.owns(.dolphin) {
                        EnglishPicture("🐬",90).position(x:width*0.53+cos(t*0.54)*54,y:60+sin(t)*9)
                    }
                    if collection.owns(.turtle) {
                        EnglishPicture("🐢",69).position(x:width*0.87+cos(t*0.4)*22,y:132+sin(t)*6)
                    }
                    if collection.owns(.fish) {
                        ForEach(0..<2,id:\.self) { i in
                            Button {
                                feed(i)
                            } label: {
                                ReefFish(blue:i == 0)
                                    .scaleEffect(x:i == 0 ? 1 : -1,y:1)
                                    .rotationEffect(.degrees(sin(t*2+Double(i))*3))
                                    .offset(x:cos(t+Double(i))*13,y:sin(t+Double(i))*8)
                                    .frame(width:151,height:111)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(i == 0 ? "האכלת דג כחול" : "האכלת דג צהוב")
                            .modifier(EnglishCelebration(active:fed == i,sequence:collection.meals))
                            .position(x:width*(i == 0 ? 0.31 : 0.69),y:i == 0 ? 118 : 132)
                        }
                    }
                }
            }
        }.frame(height:278).clipShape(RoundedRectangle(cornerRadius:22))
            .environment(\.layoutDirection,.leftToRight)
    }

    private func anchor(_ gift: EnglishGift) -> CGFloat {
        switch gift {
        case .coral: 0.19
        case .chest: 0.39
        case .castle: 0.60
        default: 0.80
        }
    }

    private func reef(_ t: Double) -> some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let top = Color(red:0.26,green:0.93,blue:0.9)
            let deep = Color(red:0.025,green:0.2,blue:0.52)
            ctx.fill(Path(CGRect(origin:.zero,size:size)),with:.linearGradient(
                Gradient(colors:[top,.cyan,deep]),startPoint:.zero,endPoint:.init(x:0,y:h)))
            for i in 0..<9 {
                let x = w * CGFloat(i) / 8 + sin(t*0.38+Double(i))*15
                var ray = Path()
                ray.addLines([.init(x:x,y:0),.init(x:x+CGFloat(i%3)*17+13,y:0),
                              .init(x:x-26,y:h),.init(x:x-154,y:h)])
                ctx.fill(ray,with:.linearGradient(Gradient(colors:[.white.opacity(0.24),.clear]),
                    startPoint:.zero,endPoint:.init(x:0,y:h)))
            }
            for i in 0..<30 {
                let x = CGFloat((i*83)%101)/101*w
                let y = h-(t*Double(10+i%6)+Double(i*49)).truncatingRemainder(dividingBy:h)
                let r = CGFloat(4+i%6*2)
                ctx.stroke(Path(ellipseIn:CGRect(x:x,y:y,width:r,height:r)),with:.color(.white.opacity(0.5)),lineWidth:1.2)
                ctx.fill(Path(ellipseIn:CGRect(x:x+r*0.2,y:y+r*0.12,width:r*0.26,height:r*0.26)),with:.color(.white))
            }
            for i in 0..<5 {
                let x = (CGFloat(i)/4-0.24)*w
                let y = i.isMultiple(of:2) ? h*0.78 : h*0.87
                let ridge = Path(ellipseIn:CGRect(x:x,y:y,width:w*0.57,height:h*0.8))
                ctx.fill(ridge,with:.linearGradient(Gradient(colors:[paper,honey]),startPoint:.init(x:0,y:y),endPoint:.init(x:0,y:h+26)))
            }
            for i in 0..<24 {
                let x = i < 12 ? CGFloat(i*9) : w-CGFloat((i-12)*9)
                let y = h-CGFloat(45+(i*73)%107)
                var leaf = Path()
                leaf.move(to:.init(x:x,y:h))
                leaf.addCurve(to:.init(x:x+sin(t+Double(i))*7,y:y),control1:.init(x:x-42,y:h-20),control2:.init(x:x+23,y:y+38))
                leaf.addQuadCurve(to:.init(x:x+17,y:h),control:.init(x:x+34,y:y+48))
                ctx.fill(leaf,with:.color([ocean,.mint,.teal][i%3].opacity(0.91)))
            }
            for i in 0..<42 {
                let x = CGFloat((i*29)%101)/101*w
                let y = h-CGFloat((i*17)%25)
                let r = CGFloat(3+i%7)
                ctx.fill(Path(ellipseIn:CGRect(x:x,y:y,width:r*2,height:r)),with:.color([paper,honey,.orange][i%3].opacity(0.65)))
            }
        }.accessibilityHidden(true)
    }
}

private struct ReefFish: View {
    let blue: Bool

    var body: some View {
        Canvas { ctx, _ in
            let bright = blue ? Color.cyan : Color.yellow
            let dark = blue ? Color.blue : Color.orange
            let paint = GraphicsContext.Shading.linearGradient(Gradient(colors:[bright,dark]),
                startPoint:.init(x:0,y:19),endPoint:.init(x:0,y:77))
            var tail = Path()
            tail.move(to:.init(x:45,y:44))
            tail.addQuadCurve(to:.init(x:6,y:16),control:.init(x:19,y:13))
            tail.addQuadCurve(to:.init(x:6,y:75),control:.init(x:19,y:45))
            tail.addQuadCurve(to:.init(x:45,y:44),control:.init(x:20,y:79))
            ctx.fill(tail,with:paint)
            func oval(_ rect: CGRect, _ color: Color) { ctx.fill(Path(ellipseIn:rect),with:.color(color)) }
            oval(CGRect(x:42,y:4,width:48,height:40),dark)
            let body = Path(ellipseIn:CGRect(x:29,y:12,width:91,height:70))
            ctx.fill(body,with:paint)
            ctx.stroke(body,with:.color(.white.opacity(0.7)),lineWidth:2)
            oval(CGRect(x:44,y:42,width:33,height:22),bright)
            oval(CGRect(x:79,y:24,width:28,height:30),.white)
            oval(CGRect(x:88,y:28,width:17,height:21),ink)
            oval(CGRect(x:92,y:31,width:7,height:7),.white)
            oval(CGRect(x:75,y:53,width:12,height:7),.pink.opacity(0.55))
            var smile = Path()
            smile.move(to:.init(x:95,y:59))
            smile.addQuadCurve(to:.init(x:111,y:57),control:.init(x:105,y:69))
            ctx.stroke(smile,with:.color(ink),style:.init(lineWidth:3,lineCap:.round))
        }.frame(width:124,height:88).shadow(color:ink.opacity(0.3),radius:5,y:4)
    }
}
