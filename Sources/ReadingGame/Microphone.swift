import AVFoundation
import Foundation

/// macOS owns the permission. Never cache an approval across a settings change.
@MainActor
final class MicrophonePermission {
    static let shared = MicrophonePermission(
        status: { AVCaptureDevice.authorizationStatus(for: .audio) },
        request: { reply in
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                DispatchQueue.main.async { reply(granted) }
            }
        }
    )

    private let status: () -> AVAuthorizationStatus
    private let request: (@escaping (Bool) -> Void) -> Void
    private var pending: [(Bool) -> Void] = []

    init(status: @escaping () -> AVAuthorizationStatus,
         request: @escaping (@escaping (Bool) -> Void) -> Void) {
        self.status = status
        self.request = request
    }

    func ensure(_ completion: @escaping (Bool) -> Void = { _ in }) {
        switch status() {
        case .authorized:
            completion(true)
        case .notDetermined:
            pending.append(completion)
            guard pending.count == 1 else { return }
            request { [weak self] granted in
                guard let self else { return }
                let callbacks = self.pending
                self.pending.removeAll()
                callbacks.forEach { $0(granted) }
            }
        case .denied, .restricted:
            completion(false)
        @unknown default:
            completion(false)
        }
    }
}

struct MicOption: Identifiable, Equatable {
    static let key = "readingInputUID"
    let id: String
    let name: String

    static func resolve(_ saved: String, _ options: [Self], _ system: String?) -> Self? {
        options.first { $0.id == (saved.isEmpty ? system : saved) }
    }

    static func available() -> [Self] {
        let discovery = AVCaptureDevice.DiscoverySession(deviceTypes:[.microphone,.external],
                                                         mediaType:.audio,position:.unspecified)
        return discovery.devices.filter { $0.isConnected && $0.hasMediaType(.audio) }
            .map { Self(id:$0.uniqueID,name:$0.localizedName) }
    }
}

struct MicCheck {
    enum Result { case good, quiet, noisy, clipped }
    private var pending = Data()
    private var levels: [Double] = []
    private var clipped = 0
    var count: Int { levels.count }
    var level: Double { levels.last ?? -90 }
    var result: Result? {
        guard count >= 70 else { return nil }
        let background = levels.prefix(20).sorted()[10]
        let speech = levels.suffix(50).sorted()[44]
        if clipped >= 2 { return .clipped }
        if speech < -43 { return .quiet }
        if background > -35 || speech - background < 10 { return .noisy }
        return .good
    }

    // 100 ms windows of 16 kHz mono signed PCM. Retain levels only.
    mutating func append(_ bytes: Data) {
        pending.append(bytes)
        while pending.count >= 3200 && count < 70 {
            var sum = 0.0
            var high = 0
            pending.prefix(3200).withUnsafeBytes { raw in
                for i in stride(from:0,to:3200,by:2) {
                    let sample = Double(raw.loadUnaligned(fromByteOffset:i,as:Int16.self))/32768
                    sum += sample * sample
                    if abs(sample) > 0.99 { high += 1 }
                }
            }
            if high >= 8 && count >= 20 { clipped += 1 }
            levels.append(10 * log10(max(1e-9,sum/1600)))
            pending.removeFirst(3200)
        }
    }
}

/// A single capture session, shared by the diagnostic and reading flows.
/// Session operations run off the main thread, callbacks arrive on main.
final class MicStream: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate {
    private static let queue = DispatchQueue(label:"learnread.capture")
    private let session = AVCaptureSession()
    private let output = AVCaptureAudioDataOutput()
    private var observers: [NSObjectProtocol] = []
    private var closed = false
    private var received = false
    private var lastBuffer: TimeInterval = 0
    private var bytes: ((Data)->Void)?
    private var failure: ((String)->Void)?

    func start(_ uid:String, ready:@escaping ()->Void, audio:@escaping (Data)->Void, failed:@escaping (String)->Void) {
        bytes = audio
        failure = failed
        Self.queue.async { [weak self] in
            guard let self else { return }
            let device = uid.isEmpty ? AVCaptureDevice.default(for:.audio) : AVCaptureDevice(uniqueID:uid)
            guard let device, device.isConnected, device.hasMediaType(.audio) else {
                fail("המיקרופון שנבחר אינו מחובר. אפשר לבחור מיקרופון אחר בבדיקת המיקרופון.")
                return
            }
            guard let input = try? AVCaptureDeviceInput(device:device), session.canAddInput(input) else {
                fail("אין גישה למיקרופון הזה. כדאי לבדוק את ההרשאה או לבחור התקן אחר.")
                return
            }
            session.addInput(input)
            output.audioSettings = [
                AVFormatIDKey:kAudioFormatLinearPCM, AVSampleRateKey:16000,
                AVNumberOfChannelsKey:1, AVLinearPCMBitDepthKey:16,
                AVLinearPCMIsFloatKey:false, AVLinearPCMIsBigEndianKey:false,
                AVLinearPCMIsNonInterleaved:false
            ]
            guard session.canAddOutput(output) else { fail("התקן השמע אינו זמין."); return }
            session.addOutput(output)
            output.setSampleBufferDelegate(self,queue:Self.queue)
            for (event,source) in [(AVCaptureDevice.wasDisconnectedNotification,device as AnyObject),
                                   (AVCaptureSession.runtimeErrorNotification,session as AnyObject),
                                   (AVCaptureSession.wasInterruptedNotification,session as AnyObject)] {
                let observer = NotificationCenter.default.addObserver(forName:event,object:source,queue:nil) { [weak self] _ in
                    self?.fail("הקלט נפסק. יש לבדוק את החיבור ולבחור שוב מיקרופון.")
                }
                observers.append(observer)
            }
            session.startRunning()
            guard session.isRunning else { fail("לא ניתן להפעיל את המיקרופון."); return }
            DispatchQueue.main.async { [weak self] in if self?.closed == false { ready() } }
            DispatchQueue.main.asyncAfter(deadline:.now()+5) { [weak self] in
                if self?.received == false { self?.fail("לא מתקבל שמע. כדאי לבדוק את החיבור וההרשאות.") }
            }
        }
    }
    var interrupted: Bool {
        received && ProcessInfo.processInfo.systemUptime - lastBuffer > 3
    }
    private func fail(_ message:String) {
        DispatchQueue.main.async { [weak self] in
            guard let self, !closed else { return }
            let callback = failure
            stop()
            callback?(message)
        }
    }
    func stop() {
        guard !closed else { return }
        closed = true
        bytes = nil
        failure = nil
        Self.queue.async { [self] in
            for entry in observers { NotificationCenter.default.removeObserver(entry) }
            observers.removeAll()
            output.setSampleBufferDelegate(nil,queue:nil)
            if session.isRunning { session.stopRunning() }
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let format = CMSampleBufferGetFormatDescription(sampleBuffer),
              let audio = CMAudioFormatDescriptionGetStreamBasicDescription(format)?.pointee,
              audio.mFormatID == kAudioFormatLinearPCM, audio.mSampleRate == 16000,
              audio.mChannelsPerFrame == 1, audio.mBitsPerChannel == 16, audio.mBytesPerFrame == 2,
              audio.mFormatFlags & kAudioFormatFlagIsSignedInteger != 0,
              audio.mFormatFlags & (kAudioFormatFlagIsBigEndian | kAudioFormatFlagIsFloat) == 0,
              let block = CMSampleBufferGetDataBuffer(sampleBuffer) else {
            fail("פורמט השמע אינו מתאים. נסו מיקרופון אחר."); return
        }
        let length = CMBlockBufferGetDataLength(block)
        guard length > 0 else { return }
        guard length == CMSampleBufferGetNumSamples(sampleBuffer) * 2 else {
            fail("התקבל קלט חלקי. נבדוק את המיקרופון וננסה שוב.")
            return
        }
        var data = Data(count:length)
        let code = data.withUnsafeMutableBytes { raw in
            CMBlockBufferCopyDataBytes(block,atOffset:0,dataLength:length,destination:raw.baseAddress!)
        }
        guard code == noErr else { fail("קריאת השמע נכשלה."); return }
        let chunk = data
        DispatchQueue.main.async { [weak self] in
            self?.lastBuffer = ProcessInfo.processInfo.systemUptime
            self?.received = true
            self?.bytes?(chunk)
        }
    }
}

/// 20 ms PCM frames. Detect pauses independently of model startup and decoding.
/// A pause only submits audio for review. It never grants progress.
struct ReadingEndpoint {
    enum Phase { case quiet, speaking, pause }
    private(set) var phase = Phase.quiet
    private(set) var level = 0.0
    private var pending = Data()
    private var frames = 0
    private var run = 0
    private var silence = 0
    private var hush = 0
    private(set) var longestPause = 0
    private var peak = 0.0
    private var floor = 0.001

    mutating func append(_ data: Data, pauseFrames: Int) -> Bool {
        pending.append(data)
        while pending.count >= 640 {
            var sum = 0.0, squares = 0.0, adjacent = 0.0, previous = 0.0
            pending.prefix(640).withUnsafeBytes { bytes in
                for i in stride(from:0,to:640,by:2) {
                    let x = Double(bytes.loadUnaligned(fromByteOffset:i,as:Int16.self))/32768
                    sum += x
                    squares += x*x
                    adjacent += previous*x
                    previous = x
                }
            }
            pending.removeFirst(640)
            frames += 1
            let dc = sum*sum/320
            let power = max(0,squares-dc)
            let rms = sqrt(power/320)
            level = min(1,max(level*0.74,rms*12))
            // Absolute (floor adapts up to a soft voice): the worker's "quiet" limit.
            hush = rms < 0.004 ? hush+1 : 0
            let correlated = adjacent-dc > power*0.35
            if !correlated || rms < floor*2 {
                floor += (min(rms,0.02)-floor)*0.08
            }
            let active = correlated && rms > max(0.004, floor*2, peak*0.10)
            if active {
                run += 1
                if run >= 4 || phase != .quiet {
                    peak = max(peak*0.96,rms)
                    longestPause = max(longestPause,silence)
                    silence = 0
                    phase = .speaking
                }
            } else {
                run = 0
                if phase != .quiet {
                    silence += 1
                    if silence >= 8 { phase = .pause }
                }
            }
        }
        // Without detected speech, submit for diagnostics after ten seconds of
        // near silence, or at thirty seconds so steady sub-threshold noise ends.
        return phase == .quiet ? run == 0 && (hush >= 500 || frames >= 1500) : phase == .pause && silence >= pauseFrames
    }
}
