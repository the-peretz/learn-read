import Foundation

public enum EnglishGame: String, CaseIterable, Codable, Sendable {
    case listen = "Listen & Find", memory = "Memory Match", bubbles = "Letter Bubbles"
    case spell = "Build a Word", color = "Color Me", place = "Find & Place"
    case shopping = "Shopping Challenge", monster = "Feed the Monster", repeatAfterMe = "Repeat After Me"
    case train = "Sentence Train", detective = "Picture Detective", stories = "Interactive Stories"
    case conversation = "Conversation Game", missing = "What's Missing?", daily = "Daily Challenge"

    case twins = "Letter Twins", pop = "Bubble Pop", uppercase = "Flashlight Hunt"
    case crocodile = "Hungry Crocodile", rocket = "Alphabet Rocket", lowercase = "Letter Detective"
    case disappearing = "Disappearing Letters", sound = "Sound Match", pairs = "Picture Pairs"
    case suitcase = "Memory Suitcase", monkey = "Copy the Monkey", wheel = "Lucky Wheel"
    case frozen = "Frozen Words", catchObjects = "Catch the Objects", hidden = "Hidden Objects"
    case mystery = "Mystery Box", robot = "Robot Commander", simon = "Simon Says"
    case scene = "Build My Scene", chef = "Little Chef", telephone = "Telephone Game", treasure = "Treasure Hunter"

    public static let main = Array(allCases.prefix(through: allCases.firstIndex(of: .daily)!))
    public static let arcade = Array(allCases.dropFirst(main.count))

    public var skill: EnglishSkill {
        switch self {
        case .uppercase: return .uppercase
        case .lowercase, .twins: return .lowercase
        case .sound: return .sound
        case .bubbles, .pop, .crocodile, .rocket, .disappearing: return .name
        case .train, .detective, .stories, .conversation, .place, .scene, .robot, .simon,
             .chef, .telephone, .treasure: return .sentence
        default: return .meaning
        }
    }
}

/// A saved recipe contains only identifiers. Cards, audio cues and artwork are
/// regenerated deterministically, including when the child returns tomorrow.
public struct EnglishPlan: Codable, Equatable, Sendable {
    public let game: EnglishGame
    public let world: String
    public let focus: String?
    public let level: Int
    public let seed: Int
    public let familiar: [String]
    var variation: String?

    public init(_ game: EnglishGame, world: String = "animals", focus: String? = nil,
                level: Int = 0, seed: Int = 0, familiar: [String] = []) {
        self.game = game
        self.world = EnglishCatalog.worldIDs.contains(world) ? world : "animals"
        self.focus = focus
        self.level = min(max(level,0),4)
        self.seed = Int(seed.magnitude % 1000000)
        self.familiar = familiar
    }

    public init(from decoder: Decoder) throws {
        let data = try decoder.container(keyedBy:CodingKeys.self)
        let world = try data.decode(String.self,forKey:.world)
        let level = try data.decode(Int.self,forKey:.level)
        let seed = try data.decode(Int.self,forKey:.seed)
        self.init(try data.decode(EnglishGame.self,forKey:.game), world:world,
                  focus:try data.decodeIfPresent(String.self,forKey:.focus), level:level, seed:seed,
                  familiar:try data.decode([String].self,forKey:.familiar))
        // Normalizing a saved plan could replay persisted choices against a different round.
        guard self.world == world, self.level == level, self.seed == seed else {
            throw DecodingError.dataCorrupted(.init(codingPath:decoder.codingPath,
                debugDescription:"Invalid world, level or seed in stored English plan"))
        }
        variation = try data.decodeIfPresent(String.self,forKey:.variation)
    }

    public var exercise: EnglishRound {
        if let variation, let round = personalized(variation) { return round }
        switch game.skill {
        case .uppercase, .lowercase, .name, .sound: return letters()
        case .sentence: return sentences()
        case .meaning: return vocabulary()
        }
    }

    func shuffled<T>(_ input: [T], stream: UInt64 = 0) -> [T] {
        var value = UInt64(seed + 1) ^ stream
        var result = input
        for i in input.indices.dropFirst().reversed() {
            value = value &* 6364136223846793005 &+ 1442695040888963407
            result.swapAt(i, Int(value >> 32) % (i + 1))
        }
        return result
    }
}

public struct EnglishTile: Sendable, Equatable {
    public let key: String
    public let face: String
    public let voice: String
    public let arrangement: EnglishArrangement?

    init(_ key: String, _ face: String? = nil, _ voice: String? = nil, arrangement: EnglishArrangement? = nil) {
        self.arrangement = arrangement
        self.key = key
        self.face = face ?? key
        self.voice = voice ?? key
    }

    static func picture(_ id: String) -> Self { .init(id, EnglishCatalog.picture(id)) }
}

public struct EnglishRound: Sendable {
    public enum Mode: Sendable { case recognition, sequence, pairs, listenOnly }
    public let target: EnglishTarget
    public let world: String
    public let cue: String
    public let hint: String
    public let scene: String
    public let tiles: [EnglishTile]
    public let solution: [String]
    public let mode: Mode
    public let soundIndex: Int?

    public var prompt: EnglishPrompt {
        EnglishPrompt(target: target, world: world, cue: cue, hint: hint,
                      answer: solution.first ?? "", choices: tiles.map(\.key))
    }
}

extension EnglishPlan {
    func make(_ id: String, _ cue: String, _ hint: String, _ scene: String,
              _ tiles: [EnglishTile], _ solution: [String], mode: EnglishRound.Mode = .sequence,
              world: String? = nil, sound: Int? = nil) -> EnglishRound {
        EnglishRound(target: EnglishTarget(id,game.skill), world: world ?? self.world, cue: cue,
                     hint: hint, scene: scene, tiles: shuffled(tiles), solution: solution,
                     mode: mode, soundIndex: sound)
    }

    // Conservative exclusions for the sounds taught here, including vowel
    // variants. Use only these reviewed words as Sound Match distractors.
    static let soundDistractors: [(word:String, sounds:Set<String>)] = [
        ("ball",["b","ɑ","l"]), ("cat",["k","æ","t"]), ("dog",["d","ɑ","ɡ"]),
        ("egg",["ɛ","eɪ","ɡ"]), ("fish",["f","ɪ"]), ("goat",["ɡ","oʊ","t"]),
        ("hat",["h","æ","t"]), ("key",["k","iː"]), ("moon",["m","n"]),
        ("pen",["p","ɛ","ɪ","n"]), ("rain",["ɹ","eɪ","n"]), ("sun",["s","ʌ","n"]),
        ("van",["v","æ","n"]), ("nose",["n","oʊ","z"])
    ]

    func letters() -> EnglishRound {
        let all = EnglishCatalog.letters
        let index = all.firstIndex { $0.id == focus?.uppercased() } ?? seed % all.count
        let letter = all[index]
        let id = letter.id
        let other = shuffled(all.filter { $0.id != id })
        let similar = ["B","D","P","Q"].filter { $0 != id }
        let count = min(2 + level,5)
        let group = [id] + other.prefix(count-1).map(\.id)
        let names = group.map { EnglishTile($0,$0) }
        let run = (0..<min(level+2,5)).map { all[(index + $0) % 26].id }
        func letterRound(_ cue: String, _ hint: String, _ scene: String, _ tiles: [EnglishTile],
                         _ solution: [String], _ mode: EnglishRound.Mode = .recognition) -> EnglishRound {
            make(id,cue,hint,scene,tiles,solution,mode:mode,world:"abc")
        }
        switch game {
        case .twins:
            let ids = [letter] + other.prefix([2,3,4,6,8][level]-1)
            let tiles = ids.flatMap { item -> [EnglishTile] in
                let match = [item.id,item.lowercase,EnglishCatalog.picture(item.examples[0]),"🔊",
                             item.id == ids.first?.id ? item.lowercase : EnglishCatalog.picture(item.examples[0])][level]
                let spoken = level >= 2 ? item.id + ", " + item.examples[0] : item.id
                return [.init(item.id),.init(item.id,match,spoken)]
            }
            return letterRound("Find the twins.","מצאו זוגות של אותיות. הקשיבו לשמות שלהן.","👯",tiles,ids.map(\.id),.pairs)
        case .pop:
            return letterRound(group.joined(separator:", "),"פוצצו את הבועות לפי הסדר ששמעתם.","🫧",names,group,.sequence)
        case .uppercase:
            return letterRound("Find the capital letter.","בואו נחפש עם הפנס את האות הגדולה המתאימה.",letter.lowercase,names,[id])
        case .crocodile:
            return letterRound("I want the letter " + letter.name + ".","תנו לתנין את האות שביקש.","🐊",names,[id])
        case .rocket:
            let first = min(index,26-run.count)
            let series = all[first..<(first+run.count)].map(\.id)
            let anchor = first > 0 ? all[first-1].id : "🚀"
            return letterRound("Complete the alphabet.","השלימו את רצף האותיות.",anchor,
                               series.map { EnglishTile($0) },series,.sequence)
        case .lowercase:
            let ids = ["B","D","P","Q"].contains(id) ? [id] + similar.prefix(min(count-1,3)) : group
            return letterRound("Find the small letter.","חפשו את האות הקטנה המתאימה.",id,
                               ids.map { EnglishTile($0.lowercased(),$0.lowercased(),$0) },[letter.lowercase])
        case .disappearing:
            return letterRound("Which letter disappeared?","איזו אות נעלמה?",shuffled(group,stream:0x9E3779B97F4A7C15).joined(separator:" "),names,[id],.sequence)
        case .sound:
            let variants = letter.examples.indices.filter { EnglishCatalog.word(letter.examples[$0])?.isPictured == true }
            let variant = variants[seed % variants.count]
            let example = letter.examples[variant]
            var options = [example]
            var pictures = Set([EnglishCatalog.picture(example)])
            for candidate in shuffled(Self.soundDistractors) where options.count < count {
                guard !candidate.sounds.contains(letter.sounds[variant]),
                      pictures.insert(EnglishCatalog.picture(candidate.word)).inserted else { continue }
                options.append(candidate.word)
            }
            return make(id,letter.sounds[variant],"באיזו מילה שומעים את הצליל?","",options.map(EnglishTile.picture),
                        [example],mode:.recognition,world:"abc",sound:variant)
        default:
            return letterRound(letter.name,"מצאו את האות ששמעתם.","🫧",names,[id])
        }
    }
}

public struct EnglishSession: Codable, Equatable, Sendable {
    public let plan: EnglishPlan
    public private(set) var selected: [Int] = []
    public private(set) var mistakes = 0
    public private(set) var mismatch: [Int] = []
    public var exercise: EnglishRound { plan.exercise }
    public var reusable: Bool { [.robot,.treasure].contains(plan.game) }
    // Letter names are spellings for the voice ("why"); print the letter itself.
    public var printedCue: String {
        [.bubbles,.crocodile].contains(plan.game) ? exercise.target.id : exercise.cue
    }

    public init(_ plan: EnglishPlan) { self.plan = plan }

    public init(from decoder: Decoder) throws {
        let data = try decoder.container(keyedBy:CodingKeys.self)
        plan = try data.decode(EnglishPlan.self,forKey:.plan)
        let indices = try data.decode([Int].self,forKey:.selected)
        let errors = try data.decode(Int.self,forKey:.mistakes)
        let previousMismatch = try data.decode([Int].self,forKey:.mismatch)
        // A catalog correction can change the cards behind persisted indices.
        // Replay the choices without awarding anything or counting new mistakes.
        let round = exercise
        for index in indices {
            switch choose(index,in:round) {
            case .partial,.finished: continue
            case .invalid,.mistake:
                selected = []
                mismatch = []
                mistakes = errors
                return
            }
        }
        mistakes = errors
        if previousMismatch.allSatisfy(round.tiles.indices.contains) { mismatch = previousMismatch }
    }

    /// Fill a single gap in place, without adding a second row of answer slots.
    public func letterScene(preview: Bool) -> String {
        let round = exercise
        switch plan.game {
        case .missing:
            guard let index = selected.first else { return round.scene }
            return round.scene.replacingOccurrences(of:"＿", with:round.tiles[index].key)
        case .disappearing:
            if preview || !selected.isEmpty { return round.scene }
            return round.scene.replacingOccurrences(of:round.solution[0], with:"＿")
        default: return round.scene
        }
    }

    public var nextTile: Int? {
        let round = exercise
        if round.mode == .pairs {
            let first = selected.count.isMultiple(of:2) ? nil : selected.last
            return round.tiles.indices.first { i in
                !selected.contains(i) && (first.map { round.tiles[$0].key == round.tiles[i].key } ?? true)
            }
        }
        guard round.solution.indices.contains(selected.count) else { return nil }
        return round.tiles.indices.first { i in
            (reusable || !selected.contains(i)) && round.tiles[i].key == round.solution[selected.count]
        }
    }

    enum Result { case invalid, mistake, partial, finished }
    mutating func choose(_ index: Int, in round: EnglishRound) -> Result {
        guard round.tiles.indices.contains(index), reusable || !selected.contains(index) else { return .invalid }
        mismatch = []
        if round.mode == .pairs {
            if !selected.count.isMultiple(of:2), let previous = selected.last,
               round.tiles[previous].key != round.tiles[index].key {
                mismatch = [previous,index]
                selected.removeLast()
                mistakes += 1
                return .mistake
            }
            selected.append(index)
            return selected.count == round.tiles.count ? .finished : .partial
        }
        guard round.solution.indices.contains(selected.count) else { return .invalid }
        guard round.solution[selected.count] == round.tiles[index].key else {
            mistakes += 1
            mismatch = [index]
            return .mistake
        }
        selected.append(index)
        return selected.count == round.solution.count ? .finished : .partial
    }
}

public struct EnglishCompletion: Codable, Equatable, Sendable {
    public let round: UUID
    public let world: String
    public let game: EnglishGame
}
