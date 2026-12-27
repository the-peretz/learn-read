import Foundation

/// Limited to the 22 isolated prompts in the introductory game.
/// Stores only a bounded category from a fixed vocabulary, never free text.
public struct LetterEval {
    private static let names = [
        "אַ":"אָלֶף", "בָּ":"בֵּית", "גֶּ":"גִּימֶל", "דָּ":"דָּלֶת",
        "הַ":"הֵי", "וֶ":"וָו", "זֶ":"זַיִן", "חָ":"חֵית",
        "טָ":"טֵית", "יֶ":"יוֹד", "כֶּ":"כַּף", "לֵ":"לָמֶד",
        "מַ":"מֵם", "נֵ":"נוּן", "סַ":"סָמֶךְ", "עֵ":"עַיִן",
        "פַּ":"פֵּא", "צָ":"צָדִי", "קִ":"קוֹף", "רַ":"רֵישׁ",
        "שֶׁ":"שִׁין", "תַּ":"תָּו"
    ]
    public static func name(_ target: String) -> String? { names[target] }
    // Only short phonetic spellings. A spelling by itself never authorizes progress.
    private static let sounds: [String:[String]] = [
        "אַ":["אה","אהה","אא","אאה"], "בָּ":["בא","בה"], "גֶּ":["גה"],
        "דָּ":["דה","דא"], "זֶ":["זה"], "חָ":["חה","חא"], "טָ":["טה","טא"],
        "יֶ":["יה"], "כֶּ":["כה"], "לֵ":["לה"], "מַ":["מה","מא"], "נֵ":["נה"],
        "סַ":["סה","סא","סע"], "פַּ":["פא"], "צָ":["צא","צה"],
        "קִ":["קי","כי"], "רַ":["רה","רא","רע"], "שֶׁ":["שה"]
    ]
    private static let alternativeNames: [String:[String]] = [
        "גֶּ":["גימל"], "הַ":["הא","היי"], "וֶ":["ואו"], "חָ":["חת"], "טָ":["טת"],
        "יֶ":["יוד"], "פַּ":["פה"], "צָ":["צדיק"], "רַ":["רש"], "תַּ":["תיו"]
    ]

    public static func phrase(_ target:String) -> String? {
        name(target).map { "זֹאת הָאוֹת " + $0 }
    }

    private static let phraseTargets = Dictionary(uniqueKeysWithValues:
        names.map { ("זֹאת הָאוֹת " + $0.value, $0.key) })

    // Used by the live highlight, the pause detector and both final transcripts.
    // Only these fixed prompts allow a letter abbreviation instead of its name.
    public static func matchesPhrase(_ prompt:String, spoken:String) -> Bool {
        guard let target = phraseTargets[prompt], let name = names[target] else { return false }
        let cleaned = String(spoken.unicodeScalars.filter { $0 != "״" && $0.value != 34 })
        let words = Alignment.words(cleaned)
        guard words.count == 3, words.starts(with:["זאת","האות"]) else { return false }
        let last = words[2]
        if target == "חָ" && last == "חטא" { return true }
        return last == Alignment.words(target).first || last == Alignment.words(name).first
            || alternativeNames[target]?.contains(last) == true
    }

    public static func phrasePasses(_ target:String, first:String, second:String, sound:String) -> Bool {
        guard sound == "match", let prompt = phrase(target) else { return false }
        return matchesPhrase(prompt,spoken:first) && matchesPhrase(prompt,spoken:second)
    }

    public let candidate: String?
    private let direct: Bool

    public init(_ target:String, first:String, second:String, sound:String, nameSound:String) {
        self.init(direct:false,key:nil)
        guard let name = Self.name(target), let letter = Alignment.words(target).first,
              let fullName = Alignment.words(name).first else { return }
        var needsName = false, needsSound = false
        var categories = [String]()
        var abbreviatedName = false
        for answer in [first,second] {
            // Strip directional controls and Hebrew initialism marks, not word boundaries.
            let cleaned = String(answer.unicodeScalars.filter {
                $0.properties.generalCategory != .format && $0 != "״" && $0.value != 34
            })
            var tokens = Alignment.words(cleaned)
            if tokens.isEmpty { categories.append("-"); continue }
            // Natural introductions are allowed only before a single letter name.
            if tokens.starts(with:["זאת","האות"]) { tokens.removeFirst(2); needsName = true }
            else if tokens.first == "האות" { tokens.removeFirst(); needsName = true }
            guard tokens.count == 1 else { return }
            var token = tokens[0]
            // Whisper sometimes extends a single /a/ to hundreds of he letters
            // after leading silence. Require an acoustic match for this variant.
            if target == "אַ", token.count > 3, token.first == "א",
               token.dropFirst().allSatisfy({ $0 == "ה" }) {
                guard sound == "match" else { return }
                token = "אהה"
            }
            if token == letter {
                let vowels = cleaned.unicodeScalars.filter { (0x5b0...0x5bb).contains($0.value) || $0.value == 0x5c7 }
                guard vowels.allSatisfy({target.unicodeScalars.contains($0)}) else { return }
                if !vowels.isEmpty { needsSound = true }
                if cleaned.contains(letter + "׳") || cleaned.contains(letter + "'") {
                    abbreviatedName = true
                }
                categories.append("L")
            } else if target == "חָ" && token == "חטא" {
                // A homophone, usable only with a matching name reference.
                guard nameSound == "match" else { return }
                needsName = true
                categories.append("N")
            } else if token == fullName || Self.alternativeNames[target]?.contains(token) == true {
                needsName = true
                categories.append("N")
            } else if let i = Self.sounds[target]?.firstIndex(of:token) {
                needsSound = true
                categories.append("S" + String(i))
            } else { return }
        }
        guard categories != ["-","-"], !(needsName && needsSound) else { return }
        let soundOK = !needsName && sound == "match"
        let nameOK = !needsSound && nameSound == "match"
        // Two independent name readings can agree even when the child's voice
        // differs from the synthesized reference. Bare vowel spellings still need audio evidence.
        let agreement = !needsSound && !categories.contains("-") &&
            (categories.contains("N") || abbreviatedName)
        if soundOK || nameOK || agreement {
            self = Self(direct:true,key:nil)
            return
        }
        let soundNear = !needsName && sound == "near"
        let nameNear = !needsSound && nameSound == "near"
        guard soundNear != nameNear else { return }
        let key = "v2:" + target + (nameNear ? ":name:" : ":sound:") + categories.joined(separator:"/")
        self = Self(direct:false,key:key)
    }

    private init(direct:Bool,key:String?) {
        self.direct = direct
        self.candidate = key
    }

    public func passes(_ counts:[String:Int]) -> Bool {
        direct || candidate.map { counts[$0,default:0] >= 2 } == true
    }
}
