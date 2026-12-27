import Darwin
import Foundation
import ReadingCore

let input = FileHandle.standardInput.readDataToEndOfFile()
guard let samples = try? JSONDecoder().decode([Sample].self, from: input),
      samples.allSatisfy({ $0.endMS >= 0 && ($0.markMS ?? 0) >= 0 }) else {
    FileHandle.standardError.write(Data("Invalid input\n".utf8))
    exit(1)
}

print(report(samples))
