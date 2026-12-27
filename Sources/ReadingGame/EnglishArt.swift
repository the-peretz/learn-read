import ReadingCore
import SwiftUI

enum EnglishArt {
    static let stamps = ["🏝️","🌈","🔢","🐶","🏡","🛋️","🧸","👗","🥕","👃","😊","🎒",
                         "🌲","🌦️","🚕","🐬","⚽️","⏰","🏙️","🛍️","🥞","✈️","🏘️","🏰"]
    struct World {
        let props: String
        let sky: Color
        let ground: Color

        init(_ props: String, _ sky: Color, _ ground: Color) {
            self.props = props
            self.sky = sky
            self.ground = ground
        }
    }

    // Each diorama has a landmark, a guide and a foreground prop, in catalog order.
    static let worlds: [World] = [
        World("🏝️🦜🔤", .cyan, .teal), World("🌈🦄🌷", .pink, .mint),
        World("🏰🐙🔢", .indigo, .purple), World("🌳🐶🦴", .teal, .green),
        World("🏡🐥🐣", .orange, .mint), World("🛋️🐭🪴", .blue, .orange),
        World("🎡🧸🚂", .cyan, .mint), World("👗🦚👒", .purple, .pink),
        World("🛒🐰🥕", .yellow, .green), World("🪞🦧👃", .teal, .indigo),
        World("🌻🐝😊", .pink, .green), World("🏫🦉🎒", .blue, .orange),
        World("🌲🦊🍄", .indigo, .teal), World("🌦️🐸☂️", .cyan, .mint),
        World("🏙️🦓🚕", .orange, .blue), World("🐬🐠🪸", .blue, .cyan),
        World("🥅🐆⚽️", .blue, .green), World("⏰🐢⌛", .purple, .indigo),
        World("🏙️🐼🚦", .pink, .blue), World("🏬🦝🛍️", .yellow, .pink),
        World("🥞🐷🍓", .orange, .pink), World("✈️🐧🧳", .cyan, .indigo),
        World("🏘️🐨📮", .mint, .green), World("🏰🐲📖", .purple, .blue)
    ]

    private static let cache: NSCache<NSString,NSImage> = {
        let cache = NSCache<NSString,NSImage>()
        cache.countLimit = 100
        return cache
    }()

    static func image(_ character: Character) -> NSImage? {
        guard !character.isASCII else { return nil }
        let key = character.unicodeScalars.filter { $0.value != 0xfe0f }
            .map { String($0.value, radix:16) }.joined(separator:"-")
        if let cached = cache.object(forKey:key as NSString) { return cached }
        guard let url = Bundle.main.url(forResource:key,withExtension:"png",subdirectory:"English/Art"),
              let image = NSImage(contentsOf:url) else { return nil }
        cache.setObject(image,forKey:key as NSString)
        return image
    }

    static func hasArt(_ value: String) -> Bool {
        !value.isEmpty && value.allSatisfy { image($0) != nil }
    }
}

/// Only receives the visible cue. Hidden tiles never pass their identity to the view.
struct EnglishPicture: View {
    let cue: String
    let size: CGFloat

    init(_ cue: String, _ size: CGFloat) {
        self.cue = cue
        self.size = size
    }

    var body: some View {
        let pieces = cue.split(separator:" ").map(String.init)
        if pieces.contains(where:EnglishArt.hasArt) {
            HStack(spacing:size * 0.12) {
                ForEach(pieces.indices,id:\.self) { i in
                    if EnglishArt.hasArt(pieces[i]) {
                        let chars = Array(pieces[i])
                        ForEach(chars.indices,id:\.self) { j in
                            if let image = EnglishArt.image(chars[j]) {
                                Image(nsImage:image).resizable().scaledToFit()
                                    .frame(maxWidth:size,maxHeight:size)
                                    .shadow(color:ink.opacity(0.14),radius:2,y:3)
                            }
                        }
                    } else {
                        text(pieces[i])
                    }
                }
            }
            .fixedSize(horizontal:false,vertical:true)
            .environment(\.layoutDirection,.leftToRight)
            .accessibilityElement(children:.ignore).accessibilityLabel(cue)
        } else {
            text(cue)
        }
    }

    private func text(_ value: String) -> some View {
        Text(value).labelTitle(size).lineLimit(1).minimumScaleFactor(0.35)
            .environment(\.layoutDirection,.leftToRight)
    }
}

struct EnglishWorldScene: View {
    let index: Int
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let world = EnglishArt.worlds[index]
        let props = Array(world.props)
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            ZStack {
                LinearGradient(colors:[world.sky.opacity(0.72),.white],startPoint:.top,endPoint:.bottom)
                Canvas { ctx, size in
                    func oval(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color) {
                        let rect = CGRect(x:x*w,y:y*h,width:width*w,height:height*h)
                        ctx.fill(Path(ellipseIn:rect),with:.color(color))
                    }
                    oval(0.74,0.08,0.18,0.34,.yellow.opacity(0.55))
                    for i in 0...2 {
                        let x = CGFloat(i) * 0.39 - 0.07
                        let y = CGFloat((index + i) % 3) * 0.09 + 0.06
                        oval(x,y+0.06,0.29,0.11,.white.opacity(0.72))
                        oval(x+0.08,y,0.13,0.15,.white.opacity(0.72))
                    }
                    oval(-0.4,0.47,1.25,0.85,world.ground.opacity(0.39))
                    oval(0.2,0.52,1.25,0.8,world.ground.opacity(0.55))
                    oval(-0.2,0.73,1.5,0.65,world.ground.opacity(0.88))
                    oval(0.14,0.75,0.74,0.19,ink.opacity(0.16))
                    for i in 0..<12 {
                        let x = CGFloat((i*23+index*7)%99)/100
                        oval(x,0.82+CGFloat(i%3)*0.06,0.021,0.024,.white.opacity(0.68))
                    }
                }
                EnglishPicture(String(props[0]),h*0.84).position(x:w*0.38,y:h*0.44)
                EnglishPicture(String(props[1]),h*0.68)
                    .rotationEffect(.degrees(hovering && !reduceMotion ? 8 : -4))
                    .offset(y:hovering && !reduceMotion ? -6 : 0)
                    .position(x:w*0.69,y:h*0.57)
                EnglishPicture(String(props[2]),h*0.41).position(x:w*0.22,y:h*0.75)
                Image(systemName:"sparkles").font(.title3.bold()).foregroundStyle(.white)
                    .position(x:w*0.12,y:h*0.28)
            }
        }
        .background(.white).clipped().accessibilityHidden(true)
        .onHover { hovering = $0 }
        .animation(reduceMotion ? nil : .spring(duration:0.4,bounce:0.35),value:hovering)
    }
}

struct EnglishCelebration: ViewModifier {
    let active: Bool
    var sequence = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let animate = active && !reduceMotion
        return content.keyframeAnimator(initialValue:1.0,trigger:animate ? sequence + 1 : 0) { view, scale in
            view.scaleEffect(animate ? scale : 1)
        } keyframes: { _ in
            CubicKeyframe(0.91,duration:0.10)
            CubicKeyframe(1.06,duration:0.17)
            CubicKeyframe(1,duration:0.16)
        }
    }
}
