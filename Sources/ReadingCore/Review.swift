public enum ReviewState: Equatable {
    case listening, listenAgain, secondModel, parent, accepted
}

public struct Review {
    public private(set) var state: ReviewState = .listening
    /// Readings that both recognizers heard as the same wrong words.
    public private(set) var mistakes = 0

    public init() {}

    public mutating func read(_ verdict: Verdict) {
        guard state != .accepted, state != .secondModel else { return }
        switch verdict {
        case .pass:
            state = .accepted
        case .retry:
            state = .listening
        case .unsure:
            state = state == .listening ? .listenAgain : .secondModel
        }
    }

    public mutating func resolve(_ verdict: Verdict, conflict: Bool) {
        guard state == .secondModel else { return }
        if !conflict && verdict == .retry { mistakes += 1 }
        // Recognizers can agree and still be wrong. Do not repeat that for ever.
        if conflict || verdict == .unsure || verdict == .retry && mistakes > 1 {
            state = .parent
        } else {
            state = verdict == .pass ? .accepted : .listening
        }
    }

    /// Call only after verifying the parent's PIN and obtaining their
    /// confirmation that they witnessed the entire reading.
    public mutating func confirm() {
        guard state == .parent else { return }
        state = .accepted
    }
}
