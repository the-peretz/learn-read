import Foundation
import ReadingCore

enum EnglishModel {
    case speech, language

    var executable: URL {
        let bin = LocalJob.embeddedRuntime?.appending(path:"English/bin") ?? URL(fileURLWithPath:"/opt/homebrew/bin")
        return bin.appending(path:self == .speech ? "whisper-cli" : "llama-completion")
    }
    var weights: URL {
        LocalJob.runtime.appending(path:"English")
            .appending(path:self == .speech ? "ggml-base.en.bin" : "Qwen3-4B-Q4_K_M.gguf")
    }
    var available: Bool {
        FileManager.default.isExecutableFile(atPath:executable.path) &&
            FileManager.default.isReadableFile(atPath:weights.path)
    }
}

struct EnglishInference {
    let executable: URL
    let arguments: [String]
    let input: Data?
    let timeout: Double

    static func generate(_ proposal: EnglishProposal) -> Self {
        let model = EnglishModel.language
        let grammar = "root ::= " + proposal.options.map {
            "\"" + $0.replacingOccurrences(of:"\"",with:"\\\"") + "\""
        }.joined(separator:" | ")
        let prompt = """
        <|im_start|>user
        Choose one JSON tuple for \(proposal.game.rawValue), theme \(proposal.world), level \(proposal.level).
        Format [pattern,target,contrast]. Prefer easily distinguished pictures.
        Choose a simple action at level 0. At higher levels prefer a relationship or a two-event question.
        \(proposal.options.joined(separator:" "))
        <|im_end|>
        <|im_start|>assistant
        <think>

        </think>

        """
        return Self(executable:model.executable,arguments:["--offline","--no-warmup","-no-cnv","--no-display-prompt",
            "--color","off","-c","1024","-t","2","-n","32","-m",model.weights.path,"--grammar",grammar,"-p",prompt],
            input:nil,timeout:8)
    }

    static func recognize(_ pcm: Data) -> Self {
        let model = EnglishModel.speech
        var wave = Data("RIFF".utf8)
        func integer(_ value: Int) {
            var number = UInt32(value).littleEndian
            withUnsafeBytes(of:&number) { wave.append(contentsOf:$0) }
        }
        integer(pcm.count + 36)
        wave.append(contentsOf:"WAVEfmt ".utf8)
        integer(16)
        integer(0x00010001) // PCM, mono
        integer(16000)
        integer(32000)
        integer(0x00100002) // block alignment, bit depth
        wave.append(contentsOf:"data".utf8)
        integer(pcm.count)
        wave.append(pcm)
        // With stdin, whisper.cpp 1.9.5 suppresses normal stdout unless the output
        // base differs from "-". Enable no file formats and discard the base.
        return Self(executable:model.executable,arguments:["-m",model.weights.path,"-t","2","-l","en","-nt",
            "-nf","-of","/dev/null","-f","-"],input:wave,timeout:5)
    }

    private static let worker = DispatchQueue(label:"learnread.english.models",qos:.userInitiated)

    // Only one set of weights is resident. Cancellation can interrupt a
    // blocked read or write without waiting for the serial worker.
    func start(_ done: @escaping (String?) -> Void) -> () -> Void {
        let job = EnglishProcess()
        let timer = DispatchWorkItem { job.stop() }
        DispatchQueue.global().asyncAfter(deadline:.now()+timeout,execute:timer)
        Self.worker.async {
            let result = job.run(self)
            timer.cancel()
            DispatchQueue.main.async { done(result) }
        }
        return { job.stop() }
    }
}

private final class EnglishProcess {
    private let process = Process()
    private let lock = NSLock()
    private var cancelled = false

    func stop() {
        lock.withLock {
            cancelled = true
            if process.isRunning { process.terminate() }
        }
    }

    func run(_ job: EnglishInference) -> String? {
        let output = Pipe()
        let input = Pipe()
        process.executableURL = job.executable
        process.arguments = job.arguments
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try lock.withLock {
                guard !cancelled else { throw CancellationError() }
                try process.run()
            }
        } catch { return nil }
        let writer = input.fileHandleForWriting
        _ = fcntl(writer.fileDescriptor,F_SETNOSIGPIPE,1)
        if let data = job.input { try? writer.write(contentsOf:data) }
        try? writer.close()
        var bytes = Data()
        do {
            while let part = try output.fileHandleForReading.read(upToCount:4097), !part.isEmpty {
                guard bytes.count + part.count <= 4096 else { stop(); break }
                bytes.append(part)
            }
        } catch { stop() }
        process.waitUntilExit()
        guard !lock.withLock({ cancelled }), process.terminationStatus == 0,
              var text = String(data:bytes,encoding:.utf8)?.trimmingCharacters(in:.whitespacesAndNewlines)
        else { return nil }
        let marker = " [end of text]"
        if job.input == nil, text.hasSuffix(marker) { text.removeLast(marker.count) }
        return text
    }
}
