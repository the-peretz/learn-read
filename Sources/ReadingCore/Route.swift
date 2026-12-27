public enum Game: String, Codable {
    case chest, train, pictures
}

/// Progress for one profile in one world. Publish a changed copy only after saving it.
public struct Route: Codable {
    public private(set) var story = 1
    public private(set) var next = Game.chest

    public init() {}

    /// Requires approval of every reading unit and completion of the game action.
    public mutating func finish(
        _ number: Int, _ game: Game, units: Bool, action: Bool
    ) -> Bool {
        guard story > 0, story < Int.max, story == number, game == next,
              units, action else { return false }

        switch game {
        case .chest:
            next = .train
        case .train:
            next = .pictures
        case .pictures:
            story += 1
            next = .chest
        }
        return true
    }
}
