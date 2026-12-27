import Foundation

/// Enumerate entire permitted tuples before inference. Nothing parsed from
/// the model is ever interpolated into a prompt or saved in the profile.
public struct EnglishProposal {
    public let options: [String]
    public let level: Int
    public let game: EnglishGame
    public let world: String
    private let plans: [EnglishPlan]

    fileprivate struct Theme {
        let id: String
        let words: [String]
        let scenes: [String]
        let stories: [String]

        func frames(_ game: EnglishGame) -> [String] {
            switch game {
            case .listen: ["find","point"]
            case .detective: id == "animals" ? ["see","beside"] : ["see","near"]
            case .stories: stories
            default: []
            }
        }
    }

    // Curated singular nouns. The animal frames also require masculine Hebrew verbs.
    fileprivate static let themes = [
        Theme(id:"animals",words:["dog","cat","rabbit","horse","bear","fox","mouse","duck","pig","lion","tiger","monkey"],
              scenes:["🌳 🌿","🌲 🌤️"],stories:["hid","found"]),
        Theme(id:"food",words:["apple","banana","pear","peach","carrot","tomato","cucumber","lemon","egg","strawberry"],
              scenes:["🧺 🌳","🍽️ ☀️"],stories:["packed","ate"]),
        Theme(id:"toys",words:["ball","robot","doll","train","kite","balloon","puzzle","block","truck","yo-yo"],
              scenes:["🎁 🎀","📦 🧸"],stories:["gift","kept"]),
        Theme(id:"house",words:["bed","chair","sofa","door","window","clock","mirror","television","rug","table"],
              scenes:["🏠 🎨","🏠 🌙"],stories:["painted","lost"]),
        Theme(id:"school",words:["book","pencil","pen","ruler","notebook","crayon","map"],
              scenes:["🏫 🎒","🏫 🔔"],stories:["borrowed","returned"])
    ]

    static func minimumLevel(for frame: String) -> Int {
        ["beside","near","found","ate","kept","lost","returned"].contains(frame) ? 2 : 0
    }

    public init?(_ game: EnglishGame, known: [String], level: Int, seed: Int, world: String? = nil) {
        guard (0...4).contains(level) else { return nil }
        let familiar = Set(known)
        let pools = Self.themes.compactMap { theme -> (Theme,[String])? in
            guard world == nil || world == theme.id else { return nil }
            let pool = theme.words.filter { familiar.contains($0) && EnglishCatalog.word($0)?.picture.isEmpty == false }
            return pool.count >= 2 ? (theme,pool) : nil
        }
        guard !pools.isEmpty else { return nil }
        let (theme,pool) = pools[Int(seed.magnitude % UInt(pools.count))]
        let target = pool[Int(seed.magnitude / UInt(pools.count) % UInt(pool.count))]
        self.game = game
        self.level = level
        self.world = theme.id
        var choices: [String] = []
        var rounds: [EnglishPlan] = []
        for other in pool.filter({ $0 != target }).prefix(6) {
            for frame in theme.frames(game) {
                var plan = EnglishPlan(game,world:theme.id,focus:target,level:level,seed:seed,familiar:[target,other])
                guard plan.personalized(frame) != nil else { continue }
                plan.variation = frame
                rounds.append(plan)
                choices.append(#"["\#(frame)","\#(target)","\#(other)"]"#)
            }
        }
        guard !choices.isEmpty else { return nil }
        options = choices
        plans = rounds
    }

    static func review(_ target: EnglishTarget, known: [String], level: Int, seed: Int) -> EnglishPlan? {
        guard let theme = themes.first(where: { target.id.hasPrefix($0.id + "-") }) else { return nil }
        let frame = String(target.id.dropFirst(theme.id.count + 1))
        let game: EnglishGame = theme.stories.contains(frame) ? .stories : .detective
        guard theme.frames(game).contains(frame) else { return nil }
        let proposal = Self(game,known:known,level:max(level,minimumLevel(for:frame)),seed:seed,world:theme.id)
        return proposal?.plans.first { $0.exercise.target == target }
    }

    public func accept(_ output: String) -> EnglishPlan? {
        guard let index = options.firstIndex(of:output) else { return nil }
        return plans[index]
    }
}

extension EnglishPlan {
    // Revalidate the entire combination when resuming a saved plan.
    func personalized(_ frame: String) -> EnglishRound? {
        guard let theme = EnglishProposal.themes.first(where: { $0.id == world }),
              theme.frames(game).contains(frame), (EnglishProposal.minimumLevel(for:frame)...4).contains(level),
              familiar.count == 2, familiar.allSatisfy(theme.words.contains),
              let a = EnglishCatalog.word(familiar[0]), let b = EnglishCatalog.word(familiar[1]),
              !a.picture.isEmpty, !b.picture.isEmpty, a.picture != b.picture, a.id == focus else { return nil }
        let tiles = familiar.map(EnglishTile.picture)
        let scene = theme.scenes[frame == theme.frames(game).first ? 0 : 1]
        let cue: String
        let hint: String
        switch frame {
        case "find":
            cue = a.id
            hint = a.hebrew
        case "point":
            cue = "Can you point to the \(a.id)?"
            hint = "איפה \(a.definiteHebrew)?"
        case "see":
            let article = ["apple","egg"].contains(a.id) ? "an" : "a"
            cue = "I see \(article) \(a.id). " + (world == "animals" ? "Which animal do I see?" : "What do I see?")
            hint = "ראיתי \(a.hebrew). " + (world == "animals" ? "איזו חיה ראיתי?" : "מה ראיתי?")
        case "beside":
            cue = "A \(a.id) sits beside a \(b.id). Who sits beside the \(b.id)?"
            hint = "\(a.definiteHebrew) יושב ליד \(b.definiteHebrew). מי יושב ליד \(b.definiteHebrew)?"
        case "near":
            cue = "The \(a.id) is near the \(b.id). What is near the \(b.id)?"
            hint = "\(a.definiteHebrew) ליד \(b.definiteHebrew). מה ליד \(b.definiteHebrew)?"
        case "hid","found":
            let hidden = frame == "hid" ? a : b
            let seeker = frame == "hid" ? b : a
            cue = "The \(hidden.id) hid. The \(seeker.id) found the \(hidden.id)! " +
                (frame == "hid" ? "Who hid?" : "Who found the \(hidden.id)?")
            hint = "\(hidden.definiteHebrew) התחבא. \(seeker.definiteHebrew) מצא את \(hidden.definiteHebrew)! " +
                (frame == "hid" ? "מי התחבא?" : "מי מצא את \(hidden.definiteHebrew)?")
        case "packed":
            cue = "I packed the \(a.id). I left the \(b.id) at home. What did I pack?"
            hint = "ארזתי את \(a.definiteHebrew). השארתי את \(b.definiteHebrew) בבית. מה ארזתי?"
        case "ate":
            cue = "I saved the \(b.id) for later. I ate the \(a.id) for lunch. What did I eat?"
            hint = "שמרתי את \(b.definiteHebrew) לאחר כך. אכלתי את \(a.definiteHebrew) בצהריים. מה אכלתי?"
        case "gift":
            cue = "I got the \(a.id) for my birthday. I already had the \(b.id). What was my gift?"
            hint = "קיבלתי את \(a.definiteHebrew) ליום ההולדת. את \(b.definiteHebrew) כבר קיבלתי קודם. מה קיבלתי ליום ההולדת?"
        case "kept":
            cue = "I gave my friend the \(b.id). I kept the \(a.id). What did I keep?"
            hint = "נתתי לחבר את \(b.definiteHebrew). שמרתי לעצמי את \(a.definiteHebrew). מה שמרתי לעצמי?"
        case "painted":
            cue = "I drew the \(a.id) in blue. I drew the \(b.id) in red. What was blue?"
            hint = "ציירתי את \(a.definiteHebrew) בכחול. ציירתי את \(b.definiteHebrew) באדום. מה ציירתי בכחול?"
        case "lost":
            cue = "I lost my key. I looked near the \(b.id) first. I found it near the \(a.id). Where was the key?"
            hint = "איבדתי מפתח. חיפשתי קודם ליד \(b.definiteHebrew). מצאתי אותו ליד \(a.definiteHebrew). איפה היה המפתח?"
        case "borrowed":
            cue = "I brought the \(b.id) to school. I borrowed the \(a.id). What did I borrow?"
            hint = "הבאתי את \(b.definiteHebrew) לבית הספר. שאלתי את \(a.definiteHebrew) מחבר. מה שאלתי מחבר?"
        case "returned":
            cue = "I gave the \(a.id) back to my teacher. I put the \(b.id) in my bag. What did I give back?"
            hint = "החזרתי למורה את \(a.definiteHebrew). הכנסתי את \(b.definiteHebrew) לתיק. מה החזרתי למורה?"
        default: return nil
        }
        return make(game == .listen ? a.id : world + "-" + frame,cue,hint,scene,tiles,[a.id],mode:.recognition)
    }
}

private extension EnglishWord {
    var definiteHebrew: String {
        switch id {
        case "block": "קוביית הבנייה"
        case "crayon": "צבע השעווה"
        case "strawberry": "תות השדה"
        case "yo-yo": "היו־יו"
        default: "ה" + hebrew
        }
    }
}
