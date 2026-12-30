import Foundation

public struct EnglishReport {
    public struct Day {
        public let date: Date
        public let seconds: Double
        public let voiced: Int
    }
    public struct Category {
        public let name: String
        public let discovered: Int
        public let mastered: Int
    }

    public let uppercase, lowercase, sounds, correct, attempts: Int
    public let days: [Day]
    public let categories: [Category]
    public let confusions: [String]
    public let due: [EnglishTarget]
    public let recommended: [EnglishPlan]
}

extension EnglishProgress {
    public func report(now: Date = Date(), calendar: Calendar = .current) -> EnglishReport {
        func day(_ date: Date) -> Int { Self.localDay(date,calendar:calendar) ?? 0 }
        let today = day(now)
        let start = calendar.dateInterval(of:.weekOfYear,for:now)?.start ?? now
        let days: [EnglishReport.Day] = (-7..<7).compactMap { offset in
            guard let date = calendar.date(byAdding:.day,value:offset,to:start) else { return nil }
            let data = daily[day(date)]
            return .init(date:date,seconds:data?.seconds ?? 0,voiced:data?.voiced ?? 0)
        }
        func mastered(_ skill: EnglishSkill) -> Int {
            EnglishCatalog.letters.filter { items[.init($0.id,skill)]?.mastered == true }.count
        }
        let grouped = Dictionary(grouping:EnglishCatalog.words,by:\.world)
        let categories: [EnglishReport.Category] = zip(EnglishCatalog.worldIDs,EnglishCatalog.worlds).map { id,name in
            let words = (grouped[id] ?? []).compactMap { items[.init($0.id,.meaning)] }
            return .init(name:name,discovered:words.count,mastered:words.filter(\.mastered).count)
        }
        let sentences = items.filter { $0.key.skill == .sentence }.values
        let correct = sentences.reduce(0) { $0 + $1.successes }
        let attempts = correct + sentences.reduce(0) { $0 + $1.misses }
        // A meaning review needs a picture, so an unpictured word could never leave the list.
        let due = items.filter { ($0.value.dueDay ?? Int.max) <= today && everMasteredIDs.contains($0.key)
                && ($0.key.skill != .meaning || EnglishCatalog.word($0.key.id)?.isPictured == true) }
            .keys.sorted { ($0.id,$0.skill.rawValue) < ($1.id,$1.skill.rawValue) }
        return EnglishReport(uppercase:mastered(.uppercase),lowercase:mastered(.lowercase),sounds:mastered(.sound),
                             correct:correct,attempts:attempts,days:days,categories:categories,
                             confusions:recentConfusions ?? [],due:due,recommended:recommendations(day:today,count:3))
    }
}
