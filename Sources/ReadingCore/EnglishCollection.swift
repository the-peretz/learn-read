import Foundation

public struct EnglishSettings: Codable, Equatable, Sendable {
    public enum Difficulty: String, Codable, Sendable { case adaptive, beginner, advanced }
    public enum Guidance: String, Codable, Sendable { case adaptive, hebrew, english }
    public var difficulty = Difficulty.adaptive
    public var guidance = Guidance.adaptive
    public var narration = true
    public var captureEnabled = false
    public var generationEnabled = false
    public init() {}
}

public enum EnglishGift: String, CaseIterable, Codable, Sendable {
    case backpack, owl, graduation, crown, bookshelf, bronze, silver, gold
    case fish, coral, seahorse, turtle, chest, dolphin, castle, kingdom
    public var id: String { "english.gift." + rawValue }
    public var letters: Bool { [.owl,.graduation,.crown,.fish].contains(self) }
    public var wearable: Bool { [.backpack,.owl,.graduation,.crown].contains(self) }
    public var decoration: Bool { [.coral,.chest,.castle,.kingdom].contains(self) }
    public var goal: Int {
        switch self {
        case .backpack: 1
        case .owl,.fish: 5
        case .coral: 10
        case .graduation: 13
        case .seahorse,.bookshelf: 25
        case .crown: 26
        case .turtle: 50
        case .bronze,.chest: 100
        case .dolphin: 250
        case .silver,.castle: 500
        case .gold,.kingdom: 1000
        }
    }
}

public struct EnglishCollection: Codable, Equatable, Sendable {
    public private(set) var letters: Set<String> = []
    public private(set) var stamps: Set<String> = []
    public private(set) var gifts: Set<EnglishGift> = []
    public private(set) var decorations: Set<EnglishGift> = []
    public private(set) var meals = 0
    public private(set) var words = 0

    public func owns(_ gift: EnglishGift) -> Bool { gifts.contains(gift) }

    public mutating func unlock(_ history: Set<EnglishTarget>, worlds: Set<String>) {
        stamps.formUnion(worlds.intersection(EnglishCatalog.worldIDs))
        for letter in EnglishCatalog.letters where [EnglishSkill.uppercase,.lowercase,.name].allSatisfy({
            history.contains(.init(letter.id,$0))
        }) { letters.insert(letter.id) }
        words = max(words,history.filter { $0.skill == .meaning }.count)
        for gift in EnglishGift.allCases where (gift.letters ? letters.count : words) >= gift.goal {
            gifts.insert(gift)
        }
    }

    public mutating func place(_ gift: EnglishGift) -> Bool {
        guard gift.decoration, owns(gift) else { return false }
        if !decorations.insert(gift).inserted { decorations.remove(gift) }
        return true
    }

    public mutating func feed() -> Bool {
        guard owns(.fish) else { return false }
        meals += 1
        return true
    }
}

extension EnglishProgress {
    public var settings: EnglishSettings {
        get { preferences ?? EnglishSettings() }
        set { preferences = newValue }
    }
    public var collection: EnglishCollection {
        get { awards ?? EnglishCollection() }
        set { awards = newValue }
    }
    public func guidanceLevel(_ skill: EnglishSkill) -> Int {
        switch settings.guidance {
        case .adaptive: support[skill,default:0]
        case .hebrew: 0
        case .english: 3
        }
    }
    public func voiced(on date: Date, calendar: Calendar = .current) -> Int {
        guard let day = Self.localDay(date,calendar:calendar) else { return 0 }
        return daily[day]?.voiced ?? 0
    }
}
