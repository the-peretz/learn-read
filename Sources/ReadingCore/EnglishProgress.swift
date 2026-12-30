import Foundation

public struct EnglishItem: Codable, Equatable, Sendable {
    public private(set) var successes = 0
    public private(set) var misses = 0
    public private(set) var assisted = 0
    public private(set) var dueDay: Int?
    public private(set) var mastered = false
    public private(set) var confusions: [String:Int] = [:]
    private var streak = 0
    private var consecutiveMisses = 0
    private var firstSuccessDay: Int?
    private var recoveryDay: Int?

    mutating func record(_ response: EnglishResponse, day: Int, recovering: Bool) {
        switch response {
        case .correct:
            successes += 1
            consecutiveMisses = 0
            firstSuccessDay = firstSuccessDay ?? day
            if recovering {
                recoveryDay = recoveryDay ?? day
                mastered = recoveryDay != day
            } else if successes >= 3 && firstSuccessDay != day {
                mastered = true
            }
            dueDay = day + [1,3,7,14][min(streak,3)]
            streak += 1
        case .miss(let choice):
            misses += 1
            consecutiveMisses += 1
            confusions[choice, default: 0] += 1
            if consecutiveMisses >= 2 { mastered = false }
            recoveryDay = nil
            streak = 0
            dueDay = day
        case .assisted:
            assisted += 1
            dueDay = day
        case .visual: break
        }
    }
}

public enum EnglishResponse: Codable, Equatable, Sendable {
    case correct, miss(String), assisted, visual
}

public struct EnglishCheckpoint: Codable, Equatable, Sendable {
    public let round: UUID
    public let target: EnglishTarget
    public let placement: Bool
    public fileprivate(set) var first: EnglishResponse?
    public fileprivate(set) var helped = false
    public fileprivate(set) var visual = false
    public fileprivate(set) var complete = false

    public fileprivate(set) var voicedIDs: Set<UUID>?
    public fileprivate(set) var session: EnglishSession?
    public fileprivate(set) var extraClue: Bool?
    public fileprivate(set) var dailyChallenge: Bool?
    public var scoringGame: EnglishGame? { dailyChallenge == true ? .daily : session?.plan.game }
    public fileprivate(set) var remaining: [EnglishPlan]?

    public var prompt: EnglishPrompt {
        if let session { return session.exercise.prompt }
        let prompts = placement ? EnglishCatalog.warmup : EnglishCatalog.practice
        return prompts.first { $0.target == target } ?? prompts[0]
    }

    init(_ prompt: EnglishPrompt, placement: Bool = false) {
        round = UUID()
        target = prompt.target
        self.placement = placement
    }
}

public enum EnglishAction: Sendable {
    case voiced(UUID)
    case discover(String), study(String, Int)
    case start(EnglishPlan), choose(Int), daily
    case answer(String), help, extraClue, visual, memoryMiss, skipWarmup, next
}

public struct EnglishDay: Codable, Sendable {
    public fileprivate(set) var voiced: Int?
    public fileprivate(set) var seconds: Double?
    public fileprivate(set) var correct = 0
    public fileprivate(set) var missed = 0
    public fileprivate(set) var assisted = 0
}

public struct EnglishProgress: Codable, Sendable {
    var preferences: EnglishSettings?
    var awards: EnglishCollection?
    public private(set) var recentConfusions: [String]?
    public private(set) var version = 3
    public private(set) var lastCompletion: EnglishCompletion?
    public private(set) var memoryLevels: [EnglishGame:Int]?
    public private(set) var completedCount: Int?
    public private(set) var history: [EnglishCompletion]?
    public private(set) var checkpoint = EnglishCheckpoint(EnglishCatalog.warmup[0], placement: true)
    public private(set) var support: [EnglishSkill:Int] = [:]
    public private(set) var items: [EnglishTarget:EnglishItem] = [:]
    public private(set) var daily: [Int:EnglishDay] = [:]
    public private(set) var completedWorldIDs: Set<String> = []
    public private(set) var everMasteredIDs: Set<EnglishTarget> = []

    public init() {}

    public static func localDay(_ date: Date, calendar: Calendar = .current) -> Int? {
        calendar.ordinality(of:.day,in:.era,for:calendar.startOfDay(for:date))
    }

    public mutating func begin(_ prompt: EnglishPrompt) {
        checkpoint = EnglishCheckpoint(prompt)
        if items[prompt.target] == nil { items[prompt.target] = EnglishItem() }
    }

    public func suggestion(day: Int) -> EnglishPrompt {
        // Break ties in circular catalog order so visual-only practice keeps rotating.
        let prompts = EnglishCatalog.practice
        let start = prompts.firstIndex { $0.target == checkpoint.target }.map { $0 + 1 } ?? 0
        let options = (prompts.dropFirst(start) + prompts.prefix(start)).filter { $0.target != checkpoint.target }
        func priority(_ prompt: EnglishPrompt) -> Int {
            guard let item = items[prompt.target] else { return 0 }
            guard let due = item.dueDay else { return 1 }
            return due <= day ? -1 - (item.confusions.values.max() ?? 0) : due - day
        }
        return options.min { priority($0) < priority($1) } ?? EnglishCatalog.practice[0]
    }

    @discardableResult public mutating func apply(_ action: EnglishAction, at expected: EnglishCheckpoint,
                                                  now: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard checkpoint == expected, let day = Self.localDay(now,calendar:calendar) else { return false }
        let prompt = checkpoint.prompt
        switch action {
        case .voiced(let id):
            guard settings.captureEnabled, checkpoint.session?.plan.game == .repeatAfterMe,
                  !checkpoint.complete, !checkpoint.visual, checkpoint.voicedIDs?.contains(id) != true else { return false }
            checkpoint.voicedIDs = (checkpoint.voicedIDs ?? []).union([id])
            let count = daily[day]?.voiced ?? 0
            daily[day,default:EnglishDay()].voiced = count + 1
        case .discover(let id):
            let target = EnglishTarget(id,.meaning)
            guard !checkpoint.placement, EnglishCatalog.word(id) != nil, items[target] == nil else { return false }
            items[target] = EnglishItem()
        case .study(let id,let seed):
            guard !checkpoint.placement, let word = EnglishCatalog.word(id), word.isPictured else { return false }
            let target = plan(.listen,world:word.world,focus:id,seed:seed)
            let contrast = EnglishCatalog.words.first {
                $0.world == word.world && $0.picture != word.picture && $0.isPictured
            }
            guard let contrast else { return false }
            start(plan(.listen,world:word.world,focus:contrast.id,seed:seed ^ 3),remaining:[target])
        case .start(let plan):
            guard !checkpoint.placement else { return false }
            if plan.game == .daily {
                return apply(.daily,at:expected,now:now,calendar:calendar)
            }
            start(plan)
        case .daily:
            guard !checkpoint.placement else { return false }
            let plans = recommendations(day: day, count: 5)
            start(plans[0], remaining: Array(plans.dropFirst()), daily: true)
        case .choose(let index):
            guard !checkpoint.complete, var session = checkpoint.session else { return false }
            let round = session.exercise
            let result = session.choose(index, in: round)
            guard result != .invalid else { return false }
            checkpoint.session = session
            let correct = result != .mistake
            if round.mode == .recognition && checkpoint.first == nil {
                let response: EnglishResponse = checkpoint.visual ? .visual : checkpoint.helped ? .assisted :
                    correct ? .correct : .miss(round.tiles[index].key)
                checkpoint.first = response
                observe(response,prompt:prompt,day:day)
            }
            if !correct && round.mode == .recognition { checkpoint.helped = true }
            checkpoint.complete = result == .finished
            if checkpoint.complete && !checkpoint.visual && round.mode != .listenOnly {
                finish(world:round.world, game:session.plan.game)
                if round.mode != .recognition {
                    if memoryLevels == nil { memoryLevels = [:] }
                    let delta = session.mistakes > 1 || checkpoint.helped ? -1 : session.mistakes == 0 ? 1 : 0
                    memoryLevels?[session.plan.game] = min(4,max(0,session.plan.level + delta))
                }
            }
        case .memoryMiss: return false
        case .skipWarmup:
            guard checkpoint.placement else { return false }
            support.removeAll()
            begin(EnglishCatalog.practice[0])
        case .next:
            guard checkpoint.complete else { return false }
            if checkpoint.session != nil {
                guard let plans = checkpoint.remaining, let next = plans.first else { return false }
                start(next,remaining:Array(plans.dropFirst()),daily:checkpoint.dailyChallenge == true)
            } else if checkpoint.placement, let i = EnglishCatalog.warmup.firstIndex(of: prompt), i+1 < EnglishCatalog.warmup.count {
                checkpoint = EnglishCheckpoint(EnglishCatalog.warmup[i+1], placement: true)
            } else if checkpoint.placement && support[.meaning] == 1 {
                begin(EnglishCatalog.practice[1])
            } else {
                begin(suggestion(day: day))
            }
        case .extraClue:
            guard !checkpoint.complete, checkpoint.extraClue != true, let game = checkpoint.session?.plan.game,
                  [.wheel,.frozen,.mystery].contains(game) else { return false }
            checkpoint.extraClue = true
        case .help:
            guard !checkpoint.complete, !checkpoint.helped else { return false }
            checkpoint.helped = true
        case .visual:
            guard !checkpoint.complete, !checkpoint.visual else { return false }
            checkpoint.visual = true
        case .answer(let choice):
            guard checkpoint.session == nil, !checkpoint.complete, prompt.choices.contains(choice) else { return false }
            let correct = choice == prompt.answer
            if checkpoint.first == nil {
                let response: EnglishResponse = checkpoint.visual ? .visual : checkpoint.helped ? .assisted :
                    correct ? .correct : .miss(choice)
                checkpoint.first = response
                observe(response, prompt: prompt, day: day)
            } else if !correct { return false }
            checkpoint.complete = correct
            if !correct { checkpoint.helped = true }
            if correct && !checkpoint.placement && !checkpoint.visual { finish(world:prompt.world,game:.listen) }
        }
        return true
    }

    private mutating func finish(world: String, game: EnglishGame) {
        let completion = EnglishCompletion(round:checkpoint.round,world:world,game:game)
        lastCompletion = completion
        completedCount = (completedCount ?? 0) + 1
        history = Array(((history ?? []) + [completion]).suffix(30))
        completedWorldIDs.insert(world)
    }

    public mutating func recordPractice(from start: Date, to lastEvent: Date, calendar: Calendar = .current) {
        // Apply the idle cap before splitting a single interval across local dates.
        let end = min(lastEvent,start.addingTimeInterval(45))
        guard end > start,
              let day = Self.localDay(start,calendar:calendar),
              let midnight = calendar.dateInterval(of:.day,for:start)?.end else { return }
        let seconds = (daily[day]?.seconds ?? 0) + min(end,midnight).timeIntervalSince(start)
        daily[day,default:EnglishDay()].seconds = seconds
        if end > midnight { recordPractice(from:midnight,to:end,calendar:calendar) }
    }

    private mutating func observe(_ response: EnglishResponse, prompt: EnglishPrompt, day: Int) {
        guard response != .visual else { return }
        let target = prompt.target
        let level = support[target.skill, default: 0]
        support[target.skill] = response == .correct ? min(3, level + 1) : max(0, level - 1)
        guard !checkpoint.placement else { return }
        let recovering = everMasteredIDs.contains(target) && items[target]?.mastered != true
        items[target,default: EnglishItem()].record(response, day: day, recovering: recovering)
        if items[target]?.mastered == true { everMasteredIDs.insert(target) }
        switch response {
        case .correct: daily[day,default: EnglishDay()].correct += 1
        case .miss(let other):
            daily[day,default: EnglishDay()].missed += 1
            recentConfusions = Array(([target.id + " → " + other] + (recentConfusions ?? [])).prefix(8))
        case .assisted: daily[day,default: EnglishDay()].assisted += 1
        case .visual: break
        }
    }
}

extension EnglishProgress {
    private mutating func start(_ plan: EnglishPlan, remaining: [EnglishPlan] = [], daily: Bool = false) {
        let round = plan.exercise
        checkpoint = EnglishCheckpoint(round.prompt)
        checkpoint.session = EnglishSession(plan)
        checkpoint.remaining = remaining
        checkpoint.dailyChallenge = daily ? true : nil
        version = 3
        if round.mode == .recognition, items[round.target] == nil { items[round.target] = EnglishItem() }
        if plan.game.skill == .meaning {
            for id in round.solution where EnglishCatalog.word(id) != nil {
                let target = EnglishTarget(id,.meaning)
                if items[target] == nil { items[target] = EnglishItem() }
            }
        }
    }

    public func plan(_ game: EnglishGame, world: String = "animals", focus: String? = nil, seed: Int) -> EnglishPlan {
        let level: Int
        switch settings.difficulty {
        case .adaptive: level = memoryLevels?[game] ?? support[game.skill,default:0]
        case .beginner: level = 0
        case .advanced: level = 3
        }
        let known = items.keys.filter { $0.skill == .meaning && EnglishCatalog.word($0.id)?.isPictured == true }
            .map(\.id).sorted()
        let familiar = Array(known.prefix(20))
        var chosen = focus
        if chosen == nil, [.memory,.spell,.pairs,.suitcase,.monkey,.catchObjects,.repeatAfterMe,.missing].contains(game) {
            let local = known.filter { EnglishCatalog.word($0)?.world == world }
            if !local.isEmpty { chosen = local[Int(seed.magnitude % UInt(local.count))] }
        }
        return EnglishPlan(game,world:world,focus:chosen,level:level,seed:seed,familiar:familiar)
    }

    public func recommendation(day: Int) -> EnglishPlan { recommendations(day: day,count:1)[0] }

    public func recommendations(day: Int, count: Int) -> [EnglishPlan] {
        let last = checkpoint.target
        guard count > 0 else { return [] }
        let seed = items.count + (completedCount ?? 0) + day
        func review(_ target: EnglishTarget) -> EnglishPlan? {
            let id = target.id
            switch target.skill {
            case .meaning:
                guard let word = EnglishCatalog.word(id), word.isPictured else { return nil }
                return plan(lastCompletion?.game == .listen ? .hidden : .listen,world:word.world,focus:id,seed:seed)
            case .sentence:
                guard let frame = EnglishCatalog.patterns.first(where: { $0.id == id }) else {
                    let known = items.keys.filter { $0.skill == .meaning }.map(\.id)
                    if let generated = EnglishProposal.review(target,known:known,level:plan(.detective,seed:seed).level,seed:seed) {
                        return generated
                    }
                    if id.hasPrefix("reply-") || id.hasPrefix("story-") {
                        for i in 0..<3 {
                            let option = plan(id.hasPrefix("reply-") ? .conversation : .stories,seed:i)
                            if option.exercise.target == target { return option }
                        }
                    }
                    return nil
                }
                return plan(.detective,world:frame.world,focus:id,seed:seed)
            default:
                guard EnglishCatalog.letters.contains(where: { $0.id == id }) else { return nil }
                let game: EnglishGame = target.skill == .sound ? .sound : target.skill == .uppercase ? .uppercase :
                    target.skill == .lowercase ? .lowercase : lastCompletion?.game == .bubbles ? .crocodile : .bubbles
                return plan(game,world:"abc",focus:id,seed:seed)
            }
        }
        let due = items.filter { $0.key != last && ($0.value.dueDay ?? Int.max) <= day }.sorted {
            let a = $0.value.confusions.values.max() ?? 0, b = $1.value.confusions.values.max() ?? 0
            if a != b { return a > b }
            if $0.value.dueDay != $1.value.dueDay { return ($0.value.dueDay ?? day) < ($1.value.dueDay ?? day) }
            return ($0.key.id,$0.key.skill.rawValue) < ($1.key.id,$1.key.skill.rawValue)
        }
        var result: [EnglishPlan] = []
        for entry in due {
            if let option = review(entry.key) { result.append(option) }
            if result.count == count { return result }
        }
        if [.uppercase,.lowercase,.name].contains(last.skill), checkpoint.first != nil, checkpoint.helped {
            result.append(plan(last.skill == .lowercase ? .lowercase : .uppercase,world:"abc",
                               focus:last.id == "A" ? "T" : "A",seed:seed))
        }
        let skills: [EnglishSkill] = [.meaning,.name,.meaning,.lowercase,.sentence,.meaning,.sound,.uppercase,.sentence,.meaning]
        let offset = completedCount ?? (support[.meaning,default:0] > 0 ? 1 : 0)
        let worlds = EnglishCatalog.worldIDs
        for i in 0..<max(count,skills.count) where result.count < count {
            let skill = skills[(offset + i) % skills.count]
            let stage = min(6,1 + items.count / 35)
            let world = worlds[(offset + i + 3) % (stage * 4)]
            let ids: [String]
            switch skill {
            case .meaning: ids = EnglishCatalog.words.filter { $0.world == world && $0.isPictured }.map(\.id)
            case .sentence: ids = EnglishCatalog.patterns.filter { $0.world == world }.map(\.id)
            default: ids = EnglishCatalog.letters.map(\.id)
            }
            let targets = ids.map { EnglishTarget($0,skill) }.filter { $0 != last }
            if let target = targets.first(where: { items[$0] == nil }) ?? targets.first,
               let option = review(target) { result.append(option) }
        }
        return result
    }
}
