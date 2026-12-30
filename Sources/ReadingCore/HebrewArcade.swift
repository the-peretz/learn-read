import Foundation

public enum HebrewMiniGame: String, CaseIterable, Sendable {
    case names, initial, finals, listen, missing, spell, pairs, rhyme, sentence

    public var instruction: String {
        switch self {
        case .names: "אֵיזוֹ אוֹת שְׁמַעְתֶּם?"
        case .initial: "בְּאֵיזוֹ אוֹת מַתְחִילָה הַמִּלָּה?"
        case .finals: "אֵיךְ כּוֹתְבִים אֶת הָאוֹת בְּסוֹף מִלָּה?"
        case .listen: "הַקְשִׁיבוּ וּבַחֲרוּ תְּמוּנָה."
        case .missing: "אֵיזוֹ אוֹת חֲסֵרָה בַּמִּלָּה?"
        case .spell: "הַרְכִּיבוּ אֶת הַמִּלָּה מִיָּמִין לִשְׂמֹאל."
        case .pairs: "חַבְּרוּ כָּל מִלָּה לַתְּמוּנָה שֶׁלָּהּ."
        case .rhyme: "מָה מִתְחָרֵז עִם הַמִּלָּה?"
        case .sentence: "סַדְּרוּ אֶת הַמִּלִּים לְפִי הַמִּשְׁפָּט."
        }
    }

    public var count: Int {
        switch self {
        case .names: HebrewBoard.alphabet.count
        case .finals: HebrewBoard.finals.count
        case .rhyme: HebrewBoard.rhymes.count * 2
        case .sentence: HebrewBoard.sentences.count
        default: HebrewBoard.words.count
        }
    }
}

public struct HebrewBoard: Sendable {
    public struct Tile: Sendable {
        public let key: String
        public let text: String
        public let picture: String
        public let spoken: String

        init(_ key: String, text: String? = nil, picture: String = "", spoken: String? = nil) {
            self.key = key
            self.text = text ?? key
            self.picture = picture
            self.spoken = spoken ?? key
        }
    }

    static let alphabet = "אבגדהוזחטיכלמנסעפצקרשת".map(String.init)
    static let finals = [("כ","ך"),("מ","ם"),("נ","ן"),("פ","ף"),("צ","ץ")]
    private static let letterNames = [
        "אָלֶף","בֵּית","גִּימֶל","דָּלֶת","הֵא","וָו","זַיִן","חֵית","טֵית","יוּד","כַּף",
        "לָמֶד","מֵם","נוּן","סָמֶךְ","עַיִן","פֵּא","צָדִי","קוֹף","רֵישׁ","שִׁין","תָּו"
    ]
    static let words = [
        ("אַרְיֵה","🦁"),("בָּלוֹן","🎈"),("גֶּזֶר","🥕"),("דָּג","🐟"),
        ("הַר","⛰️"),("וֶרֶד","🌹"),("זֶבְּרָה","🦓"),("חָתוּל","🐱"),
        ("טִירָה","🏰"),("יָד","✋"),("כֶּלֶב","🐶"),("לֵב","❤️"),
        ("מַיִם","💧"),("נֵר","🕯️"),("סַל","🧺"),("עֵץ","🌳"),
        ("פַּרְפַּר","🦋"),("צָב","🐢"),("קוֹף","🐵"),("רַכֶּבֶת","🚂"),
        ("שֶׁמֶשׁ","☀️"),("תַּפּוּחַ","🍎"),("דֶּגֶל","🚩"),("כַּדּוּר","⚽️"),
        ("כּוֹכָב","⭐"),("מָטוֹס","✈️"),("גַּלִּידָה","🍦"),("בַּיִת","🏠"),
        ("מֶלֶךְ","🤴"),("סֵפֶר","📖"),("שָׁעוֹן","⏰"),("פִּיל","🐘"),
        ("כּוֹבַע","👒"),("אַרְנָב","🐰"),("סוּס","🐴"),("עִפָּרוֹן","✏️")
    ]
    // One rhyme family per row. Distractors always come from other rows.
    static let rhymes = [
        ("דָּג","חַג"),("חָתוּל","תַּעֲלוּל"),("אַרְנָב","זָנָב"),("בָּלוֹן","חַלּוֹן"),
        ("סַל","גַּל"),("כַּדּוּר","סִפּוּר"),("נֵר","זֵר"),("פִּיל","מְעִיל"),
        ("תּוּת","חֲנוּת"),("קוֹף","חוֹף")
    ]
    static let sentences = [
        ("הַכֶּלֶב רָץ בַּגַּן","🐶🌳"),("הַחָתוּל יָשֵׁן עַל הַסַּפָּה","🐱🛋️"),
        ("הַדָּג שׂוֹחֶה בַּמַּיִם","🐟💧"),("הַשֶּׁמֶשׁ זוֹרַחַת בַּשָּׁמַיִם","☀️☁️"),
        ("הָאַרְנָב אוֹכֵל גֶּזֶר","🐰🥕"),("הַקּוֹף מְטַפֵּס עַל הָעֵץ","🐵🌳"),
        ("הַכַּדּוּר נָפַל לַמַּיִם","⚽️💧"),("הַפַּרְפַּר נָח עַל הַוֶּרֶד","🦋🌹"),
        ("הַבָּלוֹן עָף גָּבוֹהַּ","🎈☁️"),("הַפִּיל שׁוֹתֶה מַיִם","🐘💧")
    ]

    public let game: HebrewMiniGame
    public let cue: String
    public let picture: String
    public let solution: String
    public let answer: [String]
    public let tiles: [Tile]
    public let gap: Int?
    public private(set) var selected: [Int] = []
    public private(set) var mismatch: [Int] = []
    public var complete: Bool { selected.count == answer.count }
    public var narration: [String] { [game.instruction, cue].filter { !$0.isEmpty } }

    public init(_ game: HebrewMiniGame, index: Int, hard: Bool = false) {
        self.game = game
        let i = Int(index.magnitude % UInt(game.count))
        let size = hard ? 5 : 3
        var cards: [Tile]
        var hole: Int?
        var image = ""
        var question = ""
        var result: String
        var keys: [String]
        func options(_ target: String, _ pool: [String]) -> [String] {
            [target] + pool.filter { $0 != target }.shuffled().prefix(size-1)
        }
        // The child only hears the word, so no two choices may sound alike, with or without dagesh.
        func initialOptions(_ target: String) -> [String] {
            var choices = [target]
            for letter in Self.alphabet.shuffled() where choices.count < size && !choices.contains(where: { other in
                other == letter || ["אע","חכ","טת","כק","סש","וב"].contains { $0.contains(other) && $0.contains(letter) }
            }) { choices.append(letter) }
            return choices
        }
        switch game {
        case .names:
            result = Self.alphabet[i]
            question = Self.letterNames[i]
            keys = [result]
            cards = options(result,Self.alphabet).map { Tile($0) }
        case .finals:
            (image,result) = Self.finals[i]
            question = Self.letterNames[Self.alphabet.firstIndex(of:image)!]
            keys = [result]
            cards = options(result,Self.finals.map(\.1)).map { Tile($0) }
        case .rhyme:
            let family = Self.rhymes[i/2]
            (question,result) = i.isMultiple(of:2) ? family : (family.1,family.0)
            keys = [result]
            let others = Self.rhymes.enumerated().filter { $0.offset != i/2 }.map { $0.element.1 }
            cards = options(result,others).map { Tile($0) }
        case .sentence:
            (question,image) = Self.sentences[i]
            result = question
            keys = result.split(separator:" ").map(String.init)
            cards = keys.map { Tile($0) }
            if hard {
                let extra = Self.sentences.filter { $0.0 != result }.randomElement()!.0
                cards.append(Tile(String(extra.split(separator:" ")[0])))
            }
        case .initial, .missing, .spell, .listen, .pairs:
            let word = Self.words[i]
            question = word.0
            result = word.0
            let letters = word.0.map(String.init)
            // Swift Characters keep each letter and its vowel marks together.
            let plain = letters.map { String($0.unicodeScalars.first!) }
            if game == .listen || game == .pairs {
                let group = [word] + Self.words.filter { $0.0 != word.0 }.shuffled().prefix(size-1)
                cards = group.map { Tile($0.0,text:"",picture:$0.1) }
                if game == .pairs {
                    question = ""
                    result = ""
                    cards += group.map { Tile($0.0) }
                    keys = cards.map(\.key)
                } else { keys = [word.0] }
            } else {
                image = word.1
                if game == .spell {
                    keys = letters
                    cards = letters.map { Tile($0) }
                    if hard {
                        let extra = Self.alphabet.filter { !plain.contains($0) }.randomElement()!
                        cards.append(Tile(extra))
                    }
                } else {
                    let position = game == .initial ? 0 : Int.random(in:letters.indices)
                    if game == .missing { hole = position }
                    let target = plain[position]
                    keys = [target]
                    let letters = game == .initial ? initialOptions(target) : options(target,Self.alphabet)
                    cards = letters.map { Tile($0) }
                }
            }
        }
        cards.shuffle()
        if keys.count > 1 && game != .pairs && cards.prefix(keys.count).map(\.key) == keys {
            cards.append(cards.removeFirst())
        }
        picture = image
        cue = question
        solution = result
        gap = hole
        answer = keys
        tiles = cards
    }

    public func fits(_ index: Int) -> Bool {
        guard !complete, tiles.indices.contains(index), !selected.contains(index) else { return false }
        if game == .pairs {
            return selected.count.isMultiple(of:2) || tiles[selected.last!].key == tiles[index].key
        }
        return tiles[index].key == answer[selected.count]
    }

    @discardableResult public mutating func pick(_ index: Int) -> Bool {
        guard !complete, tiles.indices.contains(index), !selected.contains(index) else { return false }
        mismatch.removeAll()
        guard fits(index) else {
            if game == .pairs { mismatch = [selected.removeLast(),index] }
            else { mismatch = [index] }
            return false
        }
        selected.append(index)
        return true
    }
}
