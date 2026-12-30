import Foundation

public enum EnglishSkill: String, Codable, Sendable {
    case uppercase, lowercase, name, sound, meaning, sentence
}

public struct EnglishTarget: Hashable, Codable, Sendable {
    public let id: String
    public let skill: EnglishSkill
    public init(_ id: String, _ skill: EnglishSkill) {
        self.id = id
        self.skill = skill
    }
}

public struct EnglishWord: Sendable {
    public let id: String
    public let hebrew: String
    public let picture: String
    public let world: String

    public var difficulty: Int { EnglishCatalog.stage(world) }
    public var isPictured: Bool { !EnglishCatalog.unpictured.contains(id) }
    // Variation selectors and skin tones do not distinguish meanings.
    var pictureKey: String {
        String(picture.unicodeScalars.filter { ![0xFE0E,0xFE0F].contains($0.value)
            && !(0x1F3FB...0x1F3FF).contains($0.value) })
    }

    public var pronunciation: String { id }
    public var letterIDs: [String] { id.uppercased().filter(\.isLetter).map(String.init) }
    public var patternIDs: [String] { EnglishCatalog.patternsByWord[id] ?? [] }

    public init(_ id: String, _ hebrew: String, _ picture: String, _ world: String) {
        self.id = id
        self.hebrew = hebrew
        self.picture = picture
        self.world = world
    }
}

public struct EnglishPrompt: Equatable, Sendable {
    public let target: EnglishTarget
    public let world: String
    public let cue: String
    public let hint: String
    public let answer: String
    public let choices: [String]

    public init(target: EnglishTarget, world: String, cue: String, hint: String, answer: String, choices: [String]) {
        self.target = target
        self.world = world
        self.cue = cue
        self.hint = hint
        self.answer = answer
        self.choices = choices
    }
}

public struct EnglishLetter: Sendable {
    public let id: String
    public var lowercase: String { id.lowercased() }
    public let name: String
    public let sounds: [String]
    public let examples: [String]

    init(_ id: String, _ name: String, _ pairs: (String, String)...) {
        self.id = id
        self.name = name
        sounds = pairs.map { $0.0 }
        examples = pairs.map { $0.1 }
    }
}

public enum EnglishCatalog {
    public static let letters: [EnglishLetter] = [
        .init("A", "A", ("æ","apple"), ("eɪ","cake")),
        .init("B", "bee", ("b","ball")),
        .init("C", "see", ("k","cat"), ("s","city")),
        .init("D", "dee", ("d","dog")),
        .init("E", "ee", ("ɛ","egg"), ("iː","eagle")),
        .init("F", "ef", ("f","fish")),
        .init("G", "gee", ("ɡ","goat"), ("dʒ","giraffe")),
        .init("H", "aitch", ("h","hat")),
        .init("I", "eye", ("ɪ","insect"), ("aɪ","ice")),
        .init("J", "jay", ("dʒ","juice")),
        .init("K", "kay", ("k","key")),
        .init("L", "el", ("l","lion")),
        .init("M", "em", ("m","moon")),
        .init("N", "en", ("n","nose")),
        .init("O", "oh", ("ɑ","octopus"), ("oʊ","ocean")),
        .init("P", "pee", ("p","pen")),
        .init("Q", "cue", ("kw","queen")),
        .init("R", "ar", ("ɹ","rain")),
        .init("S", "ess", ("s","sun")),
        .init("T", "tee", ("t","tree")),
        .init("U", "you", ("ʌ","umbrella"), ("juː","unicorn")),
        .init("V", "vee", ("v","van")),
        .init("W", "double you", ("w","water")),
        .init("X", "ex", ("ks","fox"), ("z","xylophone")),
        .init("Y", "why", ("j","yellow")),
        .init("Z", "zee", ("z","zebra"))
    ]

    public static let worldIDs = [
        "abc", "rainbow", "numbers", "animals", "family", "house", "toys", "fashion",
        "food", "body", "feelings", "school", "forest", "weather", "transport", "ocean",
        "sports", "time", "city", "shopping", "restaurant", "airport", "town", "story"
    ]
    public static let worlds = [
        "ABC Island", "Rainbow Land", "Number Kingdom", "Animal Friends",
        "My Family", "My House", "Toy Town", "Fashion Street",
        "Food Market", "My Body", "Feelings Garden", "School Adventure",
        "Magic Forest", "Weather Station", "Transport City", "Ocean Adventure",
        "Sports Park", "Time Machine", "Busy City", "Shopping Mall",
        "Restaurant", "Airport", "English Town", "Story Kingdom"
    ]
    public static let words: [EnglishWord] = [
        .init("dog","כלב","🐶","animals"), .init("cat","חתול","🐱","animals"),
        .init("sun","שמש","☀️","weather"), .init("ball","כדור","⚽️","toys"),
        .init("mother","אמא","👩","family"), .init("father","אבא","👨","family")
    ] + themedWords
    private static let byID = Dictionary(uniqueKeysWithValues: words.map { ($0.id, $0) })
    public static func word(_ id: String) -> EnglishWord? { byID[id] }

    // No bundled picture shows these words. They stay in the dictionary, outside picture games.
    static let unpictured: Set<String> = [
        "apron", "back", "clear", "cloth", "desk", "glue", "knight", "napkin",
        "path", "stamp", "toothpaste", "whole", "xylophone"
    ]

    // Exclude both directions, even when a familiar word comes from another world.
    // Categories exclude the headword against its members, not siblings against one another.
    static let confusable: [String:Set<String>] = {
        var index: [String:Set<String>] = [:]
        func exclude(_ id: String, _ others: [String]) {
            for other in others where id != other {
                index[id,default:[]].insert(other)
                index[other,default:[]].insert(id)
            }
        }
        let groups = [
            "sun son", "sea see", "flour flower", "pair pear", "right write", "read red",
            "hear here", "knight night", "week weak", "meat meet",
            "tail tale", "sale sail", "no know",
            "go walk", "hat cap", "child boy girl baby", "mother woman", "father man",
            "dog pet puppy", "cat pet kitten", "sheep lamb", "cow bull",
            "grandfather old", "young baby", "dress skirt", "coat jacket", "shirt sleeve",
            "pants jeans", "shoe sneaker boot sandal slipper", "glasses sunglasses",
            "ball soccer", "sea ocean", "boat ship canoe", "talk speak say tell",
            "clock watch", "job work", "story tale",
            "road street", "home house", "begin start", "finish end", "shop store",
            "smile happy", "laugh funny", "sad cry", "tired sleep nap", "blanket quilt",
            "tall high", "plate table", "drink water", "below under down", "trip journey travel",
            "chef apron bake", "teacher class teach", "wizard witch", "doctor nurse", "confused frown",
            "hand skin touch", "month year week calendar plan", "newspaper news", "mechanic engineer make",
            "computer screen", "tree forest park", "fish aquarium", "ball bounce basketball", "car drive",
            "book lesson read study story", "money cash coin dollar cost treasure change cheap", "face cheek",
            "night moon midnight late", "golf practice", "ship ferry port", "luggage suitcase pack trip visitor journey"
        ]
        for group in groups {
            let ids = group.split(separator:" ").map(String.init)
            for id in ids { exclude(id,ids) }
        }
        for (id,world) in [("animal","animals"),("food","food"),("toy","toys"),("clothes","fashion"),
                           ("sport","sports"),("number","numbers"),("feeling","feelings")] {
            exclude(id, words.filter { $0.world == world }.map(\.id))
        }
        for row in [
            "animal bear fox deer wolf bat squirrel hedgehog insect bee butterfly ant fish shark turtle whale dolphin",
            "food meal soup salad sandwich pizza burger fries pasta noodle sushi pancake waffle dessert cake cookie chocolate candy donut popcorn snack",
            "fruit apple banana pear peach plum cherry grape melon watermelon lemon lime strawberry blueberry pineapple mango kiwi coconut avocado",
            "vegetable carrot potato tomato cucumber pepper onion garlic corn lettuce broccoli eggplant pea bean",
            "bird parrot penguin peacock owl eagle chicken rooster chick duck goose turkey",
            "insect bee butterfly ant beetle mosquito ladybug caterpillar", "flower rose tulip sunflower",
            "parent mother father", "person man woman adult child boy girl mother father",
            "planet earth globe world travel", "medal winner gold silver first",
            "building office house home school hospital bank hotel factory store shop mall museum castle stadium field city street village town neighbor visit roof live wedding garage",
            "season spring summer autumn winter",
            "dessert cake cookie chocolate candy sugar donut pancake waffle sweet birthday",
            "woman grandmother aunt wife queen princess doctor teacher teach farmer dance stomach",
            "man grandfather old uncle husband king prince chef",
            // Two-picture cues also show each of their parts.
            "driver person car drive taxi", "captain person pilot driver ship ferry port boat",
            "starfish star sea ocean deep", "seahorse sea ocean deep horse", "garage car drive taxi home house",
            "waiter person man adult husband suit plate table dinner restaurant",
            "adult person man woman mother father parent grandmother grandfather old aunt uncle husband wife",
            "tool hammer mechanic ladder scissors shovel broom",
            "color red orange yellow green blue purple pink brown black white gray",
            "shape circle square triangle rectangle diamond oval", "tree pine", "finger thumb", "bag backpack purse suitcase"
        ] {
            let ids = row.split(separator:" ").map(String.init)
            exclude(ids[0],Array(ids.dropFirst()))
        }
        return index
    }()

    public static let practice = words.prefix(4).map {
        EnglishPrompt(target: .init($0.id,.meaning), world: $0.world, cue: $0.id, hint: $0.hebrew,
                      answer: $0.id, choices: ["cat","ball","dog","sun"])
    }
    public static let warmup: [EnglishPrompt] = [
        .init(target: .init("D",.lowercase), world: "abc", cue: "D", hint: "חפשו את האות דִי הקטנה",
              answer: "d", choices: ["b","d","p"]),
        practice[0],
        .init(target: .init("give",.sentence), world: "animals", cue: "Give the dog the ball.",
              hint: "תנו לכלב את הכדור", answer: "dog-ball", choices: ["cat-ball","dog-bone","dog-ball"])
    ]
    public static func picture(_ id: String) -> String {
        switch id {
        case "dog-ball": return "🐶⚽️"
        case "cat-ball": return "🐱⚽️"
        case "dog-bone": return "🐶🦴"
        case _ where id.count == 1 && id.first?.isASCII == true && id.first?.isLetter == true: return id
        default: return word(id)?.picture ?? ""
        }
    }
}
