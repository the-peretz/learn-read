import SwiftUI
import AVFoundation
import CoreAudio

enum SoundOutput {
    static func currentName() -> String? {
        var address = AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyDefaultOutputDevice,
            mScope:kAudioObjectPropertyScopeGlobal, mElement:kAudioObjectPropertyElementMain)
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout.size(ofValue:device))
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address,
            0, nil, &size, &device) == noErr, device != kAudioObjectUnknown else { return nil }
        address.mSelector = kAudioObjectPropertyName
        var name: Unmanaged<CFString>?
        size = UInt32(MemoryLayout.size(ofValue:name))
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &name) == noErr,
              let name else { return nil }
        return name.takeRetainedValue() as String
    }
}

struct MicrophonePanel: View {
    @Environment(\.dismiss) var dismiss
    @AppStorage(MicOption.key) private var selected = ""
    @State private var devices = [MicOption]()
    @StateObject private var preview = Voice()
    @State private var outputName: String?
    @State private var systemID: String?
    @State private var auth = AVCaptureDevice.authorizationStatus(for:.audio)
    @State private var stream: MicStream?
    @State private var check = MicCheck()
    @State private var message = ""
    @State private var token = UUID()
    @State private var waiting = false
    private var current: MicOption? { MicOption.resolve(selected,devices,systemID) }
    private var blocked: Bool { auth == .denied || auth == .restricted }
    private var running: Bool { stream != nil || waiting }
    private var instruction: String {
        if !message.isEmpty { return message }
        if blocked { return "כדי להמשיך יש לאפשר למשחק גישה למיקרופון בהגדרות הפרטיות של המק." }
        if auth == .notDetermined && !waiting { return "בתחילת הבדיקה המק יבקש הרשאה למיקרופון." }
        if current == nil { return "המיקרופון אינו מחובר. חברו אותו או בחרו התקן אחר." }
        if waiting { return "מתחברים למיקרופון…" }
        switch check.result {
        case .good: return "הקול נשמע היטב מעל רעש הרקע. אפשר להתחיל לשחק!"
        case .quiet: return "הקול חלש מדי. בדקו שהמיקרופון לא מושתק, התקרבו אליו ונסו שוב."
        case .noisy: return "קשה להבחין בקול מעל הרקע. נסו מקום שקט יותר ושמרו על שקט בתחילת הבדיקה."
        case .clipped: return "הקול חזק מדי. התרחקו מעט מהמיקרופון או הנמיכו את עוצמת הקלט."
        case nil:
            if stream == nil { return "נשמור על שקט לשתי שניות ואז נקרא בקול." }
            return check.count < 20 ? "עכשיו שקט… בודקים את רעש הרקע" : "עכשיו בקול רם  •  שָׁלוֹם, אֲנִי אוֹהֵב לִקְרֹא!"
        }
    }
    var body: some View {
        VStack(spacing:14) {
            HStack {
                Label("בחירת מיקרופון ובדיקת שמע",systemImage:"mic.fill").labelTitle(28)
                Spacer()
                Button("סגירה") { cancel(); dismiss() }.keyboardShortcut(.cancelAction).buttonStyle(.bordered)
            }
            HStack {
                Picker("מיקרופון למשחק",selection:$selected) {
                    Text("ברירת המחדל של המק").tag("")
                    if !selected.isEmpty && current == nil { Text("התקן מנותק").tag(selected) }
                    ForEach(devices) { mic in Text(mic.name).tag(mic.id) }
                }.pickerStyle(.menu).buttonStyle(.automatic).controlSize(.large)
                Button { refresh() } label: { Image(systemName:"arrow.clockwise") }.buttonStyle(.bordered).help("רענון התקנים")
            }
            Text("הבחירה נשמרת למשחק בלבד. אם השמע באוזניות Bluetooth קטוע, נסו לבחור במיקרופון המובנה של המק ולהמשיך להאזין באוזניות.")
                .font(.callout).fixedSize(horizontal:false,vertical:true)
            HStack {
                Label(auth == .authorized ? "הגישה מאושרת" : blocked ? "אין הרשאה" : "נדרשת הרשאה",systemImage:auth == .authorized ? "checkmark.circle.fill" : "lock.fill")
                Spacer()
                Text(current?.name ?? "אין התקן זמין").lineLimit(1)
            }.foregroundStyle(auth == .authorized && current != nil ? ocean : ink)
            HStack {
                Label("השמעה",systemImage:"speaker.wave.2.fill")
                Text(outputName ?? "ברירת המחדל של המק").lineLimit(1).truncationMode(.middle)
                Spacer()
                Button(preview.playing ? "עצירת הדוגמה" : "השמעת דוגמה") {
                    if preview.playing { preview.stop() }
                    else {
                        outputName = SoundOutput.currentName()
                        preview.guide(["מוכנים? לחצו על הכפתור הצבעוני עם החץ."])
                    }
                }.buttonStyle(.bordered).disabled(running)
            }
            VStack(spacing:15) {
                HStack(spacing:4) {
                    ForEach(0..<32,id:\.self) { i in
                        let fill = i > 29 ? Color.red : i > 25 ? honey : ocean
                        Capsule().fill(stream != nil && check.level > -64+Double(i)*2 ? fill : ink.opacity(0.09)).frame(height:30)
                    }
                }.accessibilityElement(children:.ignore).accessibilityLabel("עוצמת קול").accessibilityValue("\(Int(check.level)) דציבלים")
                ProgressView(value:Double(check.count),total:70).tint(ocean)
                Text(instruction).font(.system(size:19,weight:.semibold)).multilineTextAlignment(.center).frame(minHeight:64)
            }.card(18)
            if blocked {
                Button("פתיחת הגדרות המיקרופון") {
                    if let url = URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                        NSWorkspace.shared.open(url)
                    }
                }
            } else if running {
                Button("עצירת הבדיקה") { cancel(); check = MicCheck() }
            } else {
                Button(check.result == nil ? "התחלת בדיקה" : "בדיקה חוזרת") { start() }
                    .disabled(preview.playing || (current == nil && auth == .authorized))
            }
            Text("הבדיקה נמשכת 7 שניות. השמע אינו נשמר ואינו נשלח לזיהוי.").font(.callout)
        }
        .foregroundStyle(ink).padding(26).frame(width:580).background(Color.white)
        .buttonStyle(Pill()).environment(\.layoutDirection,.rightToLeft)
        .onAppear { refresh() }
        .onDisappear { preview.stop(); cancel() }
        .onChange(of:selected) { _,_ in preview.stop(); cancel(); check = MicCheck(); message = "" }
        .onReceive(NotificationCenter.default.publisher(for:AVCaptureDevice.wasConnectedNotification)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for:AVCaptureDevice.wasDisconnectedNotification)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)) { _ in refresh() }
    }
    private func refresh() {
        outputName = SoundOutput.currentName()
        let previous = current?.id
        auth = AVCaptureDevice.authorizationStatus(for:.audio)
        devices = MicOption.available()
        systemID = AVCaptureDevice.default(for:.audio)?.uniqueID
        if previous != current?.id || blocked {
            if !waiting { cancel() }
            check = MicCheck()
            message = ""
        }
    }
    private func cancel() {
        token = UUID()
        stream?.stop()
        stream = nil
        waiting = false
    }
    private func start() {
        cancel()
        check = MicCheck()
        message = ""
        waiting = true
        let key = token
        MicrophonePermission.shared.ensure { ok in
            guard key == token else { return }
            refresh()
            guard ok, let current else { waiting = false; return }
            let input = MicStream()
            stream = input
            input.start(current.id,ready:{ waiting = false },audio:{ data in
                check.append(data)
                if check.count >= 70 { cancel() }
            },failed:{ error in cancel(); message = error })
            DispatchQueue.main.asyncAfter(deadline:.now()+15) {
                guard key == token else { return }
                cancel()
                message = "הבדיקה לא הסתיימה. ודאו שהמיקרופון מחובר ונסו שוב."
            }
        }
    }
}

struct MicButton: View {
    @Binding var open: Bool
    var body: some View {
        Button { open = true } label: {
            Label("בחירת מיקרופון",systemImage:"mic.fill").lineLimit(1).minimumScaleFactor(0.8)
        }.buttonStyle(Pill(tint:paper,dark:true))
    }
}
