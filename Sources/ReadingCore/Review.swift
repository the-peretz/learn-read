public enum ReviewState: Equatable {
    case listening, listenAgain, secondModel, parent, accepted
}

public struct Review {
    public private(set) var state: ReviewState = .listening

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
        if conflict || verdict == .unsure {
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
