import Foundation

extension EnglishPlan {
    private var length: Int { min(2 + level,5) }

    func vocabulary() -> EnglishRound {
        let colors = ["red","yellow","blue","green","purple","orange"]
        let food = ["apple","banana","pear","carrot","egg","milk","bread","cheese","lemon","tomato","grape","cherry"]
        let known = familiar.compactMap(EnglishCatalog.word).filter(\.isPictured)
        let pool: [EnglishWord]
        switch game {
        case .color: pool = colors.compactMap(EnglishCatalog.word)
        case .monster, .shopping: pool = food.compactMap(EnglishCatalog.word)
        default: pool = EnglishCatalog.words.filter { $0.world == world && $0.isPictured }
        }
        let word = pool.first { $0.id == focus } ?? pool[seed % pool.count]
        let id = word.id
        let n = game == .hidden ? 12 : length + 1
        var pictures = Set([word.pictureKey])
        var options = [word]
        let candidates = game == .color || game == .monster || game == .shopping ? shuffled(pool) : shuffled(known) + shuffled(pool)
        func addOptions(_ pool: [EnglishWord]) {
            for candidate in pool {
                if options.count == n { break }
                guard !options.contains(where: { $0.hebrew == candidate.hebrew ||
                    EnglishCatalog.confusable[$0.id]?.contains(candidate.id) == true }),
                    pictures.insert(candidate.pictureKey).inserted else { continue }
                options.append(candidate)
            }
        }
        addOptions(candidates)
        // Broad terms such as "animal" cannot compete against their own members.
        if options.count < n {
            addOptions(shuffled(EnglishCatalog.words.filter { $0.world == "abc" && $0.isPictured }))
        }
        let ids = options.map(\.id)
        let tiles = ids.map(EnglishTile.picture)
        let list = Array(ids.prefix(length))
        let cue = list.joined(separator:", ")
        func serving(_ food: String) -> String {
            switch food {
            case "milk","bread","cheese": return "some " + food
            case "apple","egg": return "an " + food
            default: return "a " + food
            }
        }
        let hint = options.prefix(length).map(\.hebrew).joined(separator:", ")
        switch game {
        case .memory, .pairs:
            let keys = Array(ids.prefix(length))
            let cards = keys.flatMap { [EnglishTile.picture($0), EnglishTile($0,game == .pairs ? "🔊" : $0)] }
            return make(id,"Find the pairs.","חברו כל תמונה לשם שלה.","🃏",cards,keys,mode:.pairs)
        case .spell:
            let letters = word.letterIDs
            return make(id,id,word.hebrew,word.picture,letters.map { EnglishTile($0) },letters)
        case .color:
            let shape = ["heart","star","circle"][seed % 3]
            return make(id,"Paint the \(shape) \(id).","צבעו את הצורה בצבע " + word.hebrew,shape,tiles,[id],
                        mode:.recognition,world:"rainbow")
        case .shopping:
            let items = list.map(serving)
            let order = items.dropLast().joined(separator:", ") + " and " + items.last!
            return make(id,"Please buy " + order + ".", "הכניסו לסל לפי הסדר " + hint,"🛒",tiles,list,world:"food")
        case .monster:
            return make(id,"Feed me! I want " + serving(id) + ".", "המפלצת רוצה " + word.hebrew,"👾",tiles,[id],
                        mode:.recognition,world:"food")
        case .repeatAfterMe:
            return make(id,"Can you say \(id)?",word.hebrew,word.picture,[.picture(id)],[id],mode:.listenOnly)
        case .missing:
            let letters = word.letterIDs
            let gap = seed % letters.count
            var spaces = letters
            spaces[gap] = "＿"
            let choices = [letters[gap]] + shuffled(EnglishCatalog.letters.map(\.id).filter { $0 != letters[gap] }).prefix(length)
            return make(id,id,word.hebrew,word.picture + " " + spaces.joined(),choices.map { EnglishTile($0) },[letters[gap]])
        case .suitcase: return make(id,"Pack these in order. " + cue,hint,"🧳",tiles,list)
        case .monkey: return make(id,cue,hint,"🐒",tiles,list)
        case .catchObjects: return make(id,"Catch these in order. " + cue,hint,"🥅",tiles,list)
        case .wheel, .mystery, .frozen:
            return riddle()
        case .hidden:
            return make(id,"Find the picture for the word " + id + ".",word.hebrew,"🌳   🏡   🌲   🏕️",tiles,[id],mode:.recognition)
        default:
            return make(id,id,word.hebrew,"",Array(tiles.prefix(length)),[id],mode:.recognition)
        }
    }

    private func riddle() -> EnglishRound {
        let clues = [
            ("dog","I bark. I wag my tail. I have four legs.","יש לי ארבע רגליים. אני מכשכש בזנב ונובח.","cat horse rabbit"),
            ("cat","I say meow. I purr. I have whiskers.","יש לי שפם. אני מגרגר ומיילל.","dog mouse goat"),
            ("banana","I am long, curved and yellow. I grow in bunches. Peel me to eat me.","אני צהובה ומעוקלת. קלפו אותי כדי לאכול אותי.","apple lemon pear"),
            ("carrot","I am an orange root. I grow underground. Rabbits like me.","אני כתום וגדל באדמה. ארנבים אוהבים אותי.","tomato potato lemon"),
            ("plane","I have wings. I fly. I carry passengers.","יש לי כנפיים ואני מטיס נוסעים.","car bus ship"),
            ("sun","I give Earth heat and light. I shine. You see me in the daytime.","אני חמה ומאירה בשעות היום.","moon rain snow")
        ]
        let familiarClues = clues.filter { familiar.contains($0.0) }
        let pool = familiarClues.isEmpty ? clues : familiarClues
        let (id,cue,hint,others) = pool[seed % pool.count]
        let word = EnglishCatalog.word(id)!
        let options = [id] + others.split(separator:" ").prefix(length).map(String.init)
        let topic = EnglishCatalog.worlds[EnglishCatalog.worldIDs.firstIndex(of:word.world)!]
        return make(id,cue,hint,topic,options.map(EnglishTile.picture),[id],world:word.world)
    }

    func sentences() -> EnglishRound {
        let pool = EnglishCatalog.patterns.filter { $0.world == world }
        let pattern = pool.first { $0.id == focus } ?? pool[seed % pool.count]
        let answer = pattern.answer
        let scene = EnglishCatalog.picture(answer)
        switch game {
        case .train:
            let words = pattern.english.split(separator:" ").map(String.init)
            let tiles = words.map { EnglishTile($0) }
            return make(pattern.id,pattern.english,pattern.hebrew,"🚂 " + scene,tiles,words)
        case .place:
            let position = ["on","under","beside"][seed % 3]
            let hint = ["על ה","מתחת ל","ליד ה"][seed % 3]
            let furniture = ["chair","bed","sofa"][seed / 3 % 3]
            let object = ["ball","book","bear"][seed / 9 % 3]
            let objects = ["ball","book","bear"].map(EnglishTile.picture)
            let positions = [EnglishTile("on","⬆️"),EnglishTile("under","⬇️"),EnglishTile("beside","➡️")]
            return make("place-" + position,"Put the \(object) \(position) the \(furniture).",
                        "הניחו את ה" + meaning(object) + " " + hint + meaning(furniture),EnglishCatalog.picture(furniture),
                        objects + positions,[object,position],world:"house")
        case .stories:
            let stories = [
                ("A frog met a fairy. She waved her wand. The frog turned into a prince! Who was he now?",
                 "צפרדע פגשה פיה. היא נופפה בשרביט והצפרדע הפכה לנסיך. למי היא הפכה?","🐸 🧚 🪄","prince pirate dragon"),
                ("A pirate found a map. He sailed to an island. He dug up treasure! What did he find on the island?",
                 "פיראט מצא מפה, הפליג לאי וחפר עד שמצא אוצר. מה מצא באי?","🏴‍☠️ ⛵ 🏝️","treasure key map"),
                ("The queen lost her crown. A bird found it in a tree. What did the bird find?",
                 "המלכה איבדה כתר. ציפור מצאה אותו על עץ. מה מצאה הציפור?","👸 🐦 🌳","crown ring wand")
            ]
            let (cue,hint,art,choices) = stories[seed % stories.count]
            let ids = choices.split(separator:" ").map(String.init)
            return make("story-" + ids[0],cue,hint,art,ids.map(EnglishTile.picture),[ids[0]],mode:.recognition,world:"story")
        case .conversation:
            let dialogue = [
                ("I'm thirsty. Can I have a drink?","אני צמא. אפשר לשתות?","🥵","water","Here is some water."),
                ("It's cold outside. What should I wear?","קר בחוץ. מה ללבוש?","🥶","coat","Put on a coat."),
                ("I'm hungry. Can I have a snack?","אני רעב. אפשר משהו לאכול?","😋","apple","Have an apple.")
            ]
            let (cue,hint,art,id,_) = dialogue[seed % dialogue.count]
            let choices = dialogue.map { EnglishTile($0.3,EnglishCatalog.picture($0.3),$0.4) }
            return make("reply-" + id,cue,hint,art,choices,[id],mode:.recognition,world:"town")
        case .robot, .treasure:
            let paths = [["right","down","down","right"],["down","right","right","down"],
                         ["right","right","down","down"],["down","down","right","right"]]
            let directions = Array(paths[seed % paths.count].prefix(min(4,length)))
            let cue = directions.map { "Go " + $0 + "." }.joined(separator:" ")
            return make("directions-grid",cue,directions.map(meaning).joined(separator:", "),game == .robot ? "🤖" : "🏴‍☠️",
                        ["up","down","left","right"].map(EnglishTile.picture),directions,world:"transport")
        case .simon:
            let parts = ["nose","ear","hand","foot","mouth"]
            let part = parts[seed % parts.count]
            let go = (seed / parts.count).isMultiple(of:2)
            return make("simon","\(go ? "Simon says, touch" : "Touch") your \(part).",
                        go ? "געו ב" + meaning(part) + " שלכם" : "סיימון לא אמר! לחצו על עצור.","🙋",
                        parts.map(EnglishTile.picture) + [.init("wait","🛑")],[go ? part : "wait"],world:"body")
        case .scene, .telephone:
            let options = [["dog","cat","rabbit"],["ball","book","hat"],["tree","house","car"]]
            let props = options.enumerated().map { $1[(seed / [1,3,9][$0]) % 3] }
            let cue = "A \(props[0]) has a \(props[1]) near a \(props[2])."
            return make("near-scene",cue,"ל" + meaning(props[0]) + " יש " + meaning(props[1]) + " ליד " + meaning(props[2]),
                        game == .scene ? "🏞️" : "☎️",options.flatMap { $0 }.map(EnglishTile.picture),props)
        case .chef:
            let recipes = [
                ("Add milk, then flour. Mix and bake.","הוסיפו חלב ואז קמח. ערבבו ואפו.","milk flour mix bake"),
                ("Add an egg, then butter. Mix and cook.","הוסיפו ביצה ואז חמאה. ערבבו ובשלו.","egg butter mix cook")
            ]
            let (cue,hint,steps) = recipes[seed % 2]
            let ids = steps.split(separator:" ").map(String.init)
            return make("recipe",cue,hint,"🧑‍🍳",ids.map { $0 == "mix" ? .init("mix","🥣") : .picture($0) },ids,world:"food")
        default:
            if let arrangement = EnglishArrangement.forPattern(pattern.id) {
                return make(pattern.id,pattern.english,pattern.hebrew,"",arrangement.choices,
                            [arrangement.position.rawValue],mode:.recognition)
            }
            return make(pattern.id,pattern.english,pattern.hebrew,"",pattern.choices.map(EnglishTile.picture),[answer],mode:.recognition)
        }
    }

    private func meaning(_ id: String) -> String { EnglishCatalog.word(id)?.hebrew ?? id }
}

/// Keep both nouns fixed. Only the location changes across the three pictures.
public struct EnglishArrangement: Sendable, Equatable {
    public enum Position: String, Sendable { case on, under, beside, behind, inside, between, above }
    public let object: String
    public let landmark: String
    public let position: Position
    public let twoLandmarks: Bool

    private init(_ object: String, _ landmark: String, _ position: Position, pair: Bool = false) {
        self.object = object
        self.landmark = landmark
        self.position = position
        twoLandmarks = pair
    }

    static func forPattern(_ id: String) -> Self? {
        switch id {
        case "location": return Self("⚽️","🪑",.under)
        case "put-on": return Self("📕","🍽️",.on)
        case "beside": return Self("💡","🛏️",.beside)
        case "there-are": return Self("🐱🐱","🛋️",.on)
        case "behind": return Self("👀","🚪",.behind)
        case "put-in": return Self("🧸","📦",.inside)
        case "in-tree": return Self("🐿️","🌳",.inside)
        case "between": return Self("🦊","🌳",.between,pair:true)
        case "under-boat": return Self("🐟","⛵",.under)
        case "inside": return Self("⚪","🦪",.inside)
        case "next-to": return Self("🏦","⛲",.beside)
        default: return nil
        }
    }

    var choices: [EnglishTile] {
        let positions: [Position]
        switch position {
        case .inside, .behind: positions = [position,.above,.beside]
        case .between: positions = [.between,.above,.beside]
        default: positions = [.on,.under,.beside]
        }
        return positions.map { option in
            let scene = Self(object,landmark,option,pair:twoLandmarks)
            let key = option.rawValue
            let props = object + String(repeating:landmark,count:twoLandmarks ? 2 : 1)
            return EnglishTile(key,props + " " + key,key,arrangement:scene)
        }
    }
}
