public struct Sample: Codable {
    public let correct: Bool
    public let verdict: Verdict
    public let markMS: Int?
    public let endMS: Int
}

public func report(_ rows: [Sample]) -> String {
    guard !rows.isEmpty else { return "no data" }
    func p95(_ values: [Int]) -> String {
        guard !values.isEmpty else { return "NA" }
        return String(values.sorted()[(95 * values.count - 1) / 100])
    }
    let correct = rows.filter { $0.correct }
    let incorrect = rows.filter { !$0.correct }
    let marks = rows.compactMap { $0.markMS }
    return [
        "n=\(rows.count)",
        "falsePass=\(incorrect.filter { $0.verdict == .pass }.count)/\(incorrect.count)",
        "falseRetry=\(correct.filter { $0.verdict == .retry }.count)/\(correct.count)",
        "auto=\(correct.filter { $0.verdict == .pass }.count)/\(correct.count)",
        "unsure=\(rows.filter { $0.verdict == .unsure }.count)/\(rows.count)",
        "missing=\(rows.count - marks.count)",
        "mark95=\(p95(marks))",
        "end95=\(p95(rows.map { $0.endMS }))"
    ].joined(separator: " ")
}
