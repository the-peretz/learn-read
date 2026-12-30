import Foundation

public struct Journey: Codable {
    public private(set) var story: Int
    public private(set) var game: Game
    public private(set) var unit = 0
    public init(story: Int = 0, game: Game = .chest) {
        self.story = story
        self.game = game
    }
    @discardableResult
    public mutating func complete(_ index: Int, _ mission: Game, read: Bool, solved: Bool, count: Int) -> Bool {
        guard index == story, mission == game, read, solved, unit < count else { return false }
        unit += 1
        if unit == count {
            unit = 0
            switch game {
            case .chest: game = .train
            case .train: game = .pictures
            case .pictures: game = .chest; story += 1
            }
        }
        return true
    }
}

public enum Alignment {
    private struct Letter {
        let base: Unicode.Scalar
        var marks = Set<Unicode.Scalar>()
    }
    private static func letters(_ text: String) -> [[Letter]] {
        text.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation }).compactMap { token in
            var word = [Letter]()
            for s in token.unicodeScalars where s.properties.generalCategory != .format {
                if !CharacterSet.nonBaseCharacters.contains(s) { word.append(Letter(base:s)) }
                else if !word.isEmpty { word[word.count-1].marks.insert(s) }
            }
            return word.isEmpty ? nil : word
        }
    }
    public static func words(_ text: String) -> [String] {
        letters(text).map { String(String.UnicodeScalarView($0.map(\.base))) }
    }
    /// Letters that everyday spelling, which recognizers write, may add after a
    /// lesson letter. Only the lesson's own vowel points authorize them.
    private static func extras(_ word: [Letter], _ i: Int) -> [Unicode.Scalar] {
        let letter = word[i], marks = letter.marks
        let next = i+1 < word.count ? word[i+1].base : nil
        // Sheva through qubuts, holam haser on vav and qamats qatan. A plain holam
        // makes a vav or yod a consonant only when the letter before has a vowel.
        func voweled(_ marks: Set<Unicode.Scalar>) -> Bool {
            marks.contains { (0x5b0...0x5bb).contains($0.value) && $0.value != 0x5b9 || $0.value == 0x5c7 }
        }
        var extras = [Unicode.Scalar]()
        // A consonantal vav or yod in the middle of a word may be doubled.
        if letter.base == "ו" || letter.base == "י", i > 0, let next, next != letter.base,
           word[i-1].base != letter.base,
           voweled(marks) || marks.contains("\u{05B9}") && voweled(word[i-1].marks) {
            extras.append(letter.base)
        }
        // Hiriq may add a yod. Holam and qubuts may add a vav.
        var mater: Unicode.Scalar?
        if marks.contains("\u{05B4}") { mater = "י" }
        else if letter.base != "ו", !marks.isDisjoint(with:["\u{05B9}","\u{05BA}","\u{05BB}"]) { mater = "ו" }
        if let mater, mater != next, !extras.contains(mater) { extras.append(mater) }
        return extras
    }
    private static func reads(_ word: [Letter], _ heard: String) -> Bool {
        var rest = Substring(heard).unicodeScalars
        for (i,letter) in word.enumerated() {
            guard let first = rest.popFirst() else { return false }
            // Recognizers can spell the /s/ in an explicitly dotted sin as samekh.
            // Only the lesson's left dot authorizes this, never an unpointed shin.
            guard first == letter.base ||
                  first == "ס" && letter.base == "ש" && letter.marks.contains("\u{05C2}") else { return false }
            // No extra letter equals the one the lesson requires next.
            for extra in extras(word,i) where rest.first == extra { rest.removeFirst() }
        }
        return rest.isEmpty
    }
    private static func match(_ target: String, _ spoken: String) -> (Int,Bool) {
        let expected = letters(target), heard = words(spoken)
        func matches(_ index:Int, _ word:String) -> Bool { reads(expected[index],word) }
        var i = 0, j = 0
        while i < expected.count, j < heard.count {
            if matches(i,heard[j]) { i += 1 }
            else if i > 0 && matches(i-1,heard[j]) { /* repetition */ }
            else { break }
            j += 1
        }
        return (i, i > 0 && i == expected.count && j == heard.count)
    }
    public static func prefix(_ target: String, _ spoken: String) -> Int { match(target,spoken).0 }
    public static func full(_ target: String, _ spoken: String) -> Bool { match(target,spoken).1 }
}
public struct Unit: Codable, Hashable, Sendable {
    public let text: String
    public let icon: String
    public init(_ text: String, _ icon: String) { self.text = text; self.icon = icon }
}
public struct Tale: Codable, Sendable {
    public let name: String
    public let world: Int
    public let units: [Unit]
    public init(_ name: String, _ world: Int, _ units: [Unit]) {
        self.name = name; self.world = world; self.units = units
    }
}

extension Review {
    /// Known homographs and isolated sounds need a witness. A similarity
    /// score for an entire recording cannot disambiguate individual vowels.
    public mutating func assess(_ text: String, first: String, second: String?, comparable: Bool) {
        guard state != .accepted, state != .secondModel else { return }
        let risky: Set<String> = ["ספר","ספור","שם","עם","ברכה","דוד","דרך","שמן","חלב","בקר","שבת","רגל","שיר","עוד","בין","שער","אור","חול","שנה","חיה","עבר","גר","גזר","שוק","גל","כדור","מלך","יפה","דבר","שמש","אכל","היה","צבע","עין","ראה","בית","ישב"]
        let target = Alignment.words(text)
        let sensitive = target.contains { word in
            risky.contains(word) || ("והבכלמש".contains(word.first ?? " ") && risky.contains(String(word.dropFirst())))
        }
        let sound: Evidence = comparable && !sensitive && text.count > 1 ? .match : .unknown
        let exact = Alignment.full(text,first)
        if state == .listening {
            // Use fallback only when the primary supplied no words. A conflicting
            // transcript, ambiguous vowel or missing acoustic match stays unresolved.
            let recovered = first.isEmpty && second.map { Alignment.full(text,$0) } == true
            read(judge(exact || recovered ? .match : .unknown,sound))
            return
        }
        read(.unsure)
        guard let second else { resolve(.unsure,conflict:false); return }
        let verified = Alignment.full(text,second)
        let same = Alignment.words(first) == Alignment.words(second)
        if target.first?.count == 1 && target.count == 1 {
            resolve(.unsure,conflict:false)
        } else if !exact && same && Alignment.words(first).count > target.count {
            // An insertion and a self-correction can yield the same words.
            // Only the listener can distinguish these without timing evidence.
            resolve(.unsure,conflict:false)
        } else if !first.isEmpty && !exact && same {
            resolve(.retry,conflict:false)
        } else {
            resolve(judge(verified ? .match : .unknown,sound),conflict: !first.isEmpty && exact != verified)
        }
    }
}

/// Alternate listening rounds with ordering rounds. Never replace a saved partial train.
public struct MissingWord {
    public let answer: String
    public let clue: String
    public let options: [String]
    public func accepts(_ word: String) -> Bool { word == answer }

    public init?(_ train: Tale, position: Int, pieces: [Int]) {
        guard train.units.indices.contains(position), !position.isMultiple(of:2), pieces.isEmpty else { return nil }
        let words = train.units[position].text.split(separator:" ").map(String.init)
        guard words.count >= 2 else { return nil }
        func clean(_ word:String) -> String { word.trimmingCharacters(in:.punctuationCharacters) }
        let keys = words.map(Alignment.words)
        let unique = words.indices.filter { i in
            keys[i].count == 1 && keys.filter { $0 == keys[i] }.count == 1
        }
        guard let gap = unique.max(by:{ clean(words[$0]).count < clean(words[$1]).count }) else { return nil }
        let correct = clean(words[gap])
        // Keep punctuation from giving away the correct tile.
        var seen = Set(keys)
        var choices = [correct]
        for unit in train.units {
            let candidates = unit.text.split(separator:" ").map { clean(String($0)) }
            if let other = candidates.sorted(by:{ $0.count > $1.count }).first(where:{
                $0.count > 1 && Alignment.words($0).count == 1 && !seen.contains(Alignment.words($0))
            }) {
                seen.insert(Alignment.words(other))
                choices.append(other)
            }
            if choices.count == 3 { break }
        }
        // Very short stories sometimes share a word across several clues.
        for other in ["סִירָה", "פִּיל", "קֶשֶׁת"] where choices.count < 3 {
            if seen.insert(Alignment.words(other)).inserted { choices.append(other) }
        }
        var display = words
        display[gap] = words[gap].replacingOccurrences(of:correct,with:"___")
        clue = display.joined(separator:" ")
        answer = correct
        options = choices.shuffled()
    }
}
