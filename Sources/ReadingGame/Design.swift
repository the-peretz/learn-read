import SwiftUI
import ReadingCore

let ink = Color(red:0.10, green:0.19, blue:0.29)
let ocean = Color(red:0.02,green:0.42,blue:0.40)
let honey = Color(red:1,green:0.78,blue:0.27)
let paper = Color(red:1,green:0.99,blue:0.95)
let colors: [Color] = [ocean,Color.indigo,Color.pink,Color.blue,Color.purple]
let worlds = ["יַעַר הַקְּסָמִים","חַוַּת הַחַיּוֹת","אִי הָאוֹצָר","עוֹלַם הַדִּינוֹזָאוּרִים","מַמְלֶכֶת הָאַגָּדוֹת","מַסָּע בֶּחָלָל","אֶרֶץ הַדְּרָקוֹנִים"]
let symbols = ["🌳","🐮","🏝️","🦕","🏰","🚀","🐲"]
let names = ["מַסָּע בְּעִקְבוֹת הָאוֹצָר","רַכֶּבֶת הַמִּלִּים","בַּלָּשֵׁי הַתְּמוּנוֹת"]
let games: [Game] = [.chest,.train,.pictures]
let badges = ["🗝️","🚂","🔍"]

struct Pill: ButtonStyle {
    var tint: Color = ocean
    var dark = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size:18,weight:.bold,design:.rounded))
            .padding(.horizontal,20).padding(.vertical,12)
            .foregroundStyle(dark ? ink : Color.white)
            .background {
                Capsule().fill(tint)
                    .shadow(color:ink.opacity(0.16),radius:0,y:configuration.isPressed ? 1 : 4)
            }
            .offset(y:configuration.isPressed ? 3 : 0).opacity(enabled ? 1 : 0.48)
    }
}
extension View {
    func card(_ pad: CGFloat = 24) -> some View {
        padding(pad).background(paper,in:RoundedRectangle(cornerRadius:28))
            .shadow(color:ink.opacity(0.09),radius:12,y:7)
    }
    func labelTitle(_ size: CGFloat = 32) -> some View {
        font(.system(size:size,weight:.heavy,design:.rounded)).foregroundStyle(ink)
    }
}
struct Scenery: View {
    var world: Int
    var body: some View {
        let sky = [Color.cyan, .mint, .teal, .orange, .pink, .indigo, .purple][world]
        ZStack {
            LinearGradient(colors:[sky.opacity(0.3),.white,sky.opacity(0.24)],startPoint:.top,endPoint:.bottom)
            Canvas { ctx,s in
                let width = s.width, height = s.height
                ctx.fill(Path(ellipseIn:CGRect(x:width*0.08,y:height*0.12,width:144,height:144)),with:.color(honey.opacity(0.6)))
                for i in 0..<3 {
                    let base = height * (0.67 + CGFloat(i)*0.1)
                    var p = Path()
                    p.move(to:CGPoint(x:0,y:height))
                    p.addLine(to:CGPoint(x:0,y:base))
                    p.addCurve(to:CGPoint(x:width,y:base),control1:CGPoint(x:width*0.22,y:base+(i == 1 ? 230 : -230)),control2:CGPoint(x:width*0.74,y:base+(i == 1 ? -290 : 220)))
                    p.addLine(to:CGPoint(x:width,y:height))
                    p.closeSubpath()
                    ctx.fill(p,with:.color((i == 1 ? sky : ocean).opacity(0.13+Double(i)*0.1)))
                }
                for i in 0..<12 {
                    let x = CGFloat((i*137)%101)/101
                    let y = CGFloat((i*41)%97)/110
                    ctx.draw(Text(world == 5 ? "✦" : "☁︎").font(.system(size:CGFloat(24+i*6))).foregroundColor(.white.opacity(0.75)),at:CGPoint(x:width*x,y:height*y))
                }
            }
        }.ignoresSafeArea()
    }
}

struct Buddy: View {
    var icon:String
    var size:CGFloat = 90
    var hat = ""
    @State private var lift = false
    @Environment(\.accessibilityReduceMotion) var reduce
    var body: some View {
        ZStack {
            Ellipse().fill(ink.opacity(0.13)).frame(width:size*0.9,height:size*0.16).offset(y:size*0.52)
            Text(icon).font(.system(size:size)).overlay(alignment:.top) {
                Text(hat).font(.system(size:size*0.46)).offset(y: -size*0.24)
            }.offset(y:lift ? -6 : 0)
        }.padding(.vertical,size*0.16).onAppear {
            if !reduce { withAnimation(.easeInOut(duration:1.7).repeatForever(autoreverses:true)) { lift = true } }
        }
    }
}

struct GuideButton: View {
    @ObservedObject var voice: Voice
    let play: () -> Void
    var body: some View {
        Button {
            if voice.playing { voice.stop() } else { play() }
        } label: {
            Label(voice.playing ? "עֲצִירָה" : "הוֹרָאוֹת",
                  systemImage:voice.playing ? "stop.circle.fill" : "speaker.wave.2.fill")
        }.buttonStyle(Pill(tint:honey,dark:true))
            .disabled(voice.listening || voice.waiting)
    }
}
