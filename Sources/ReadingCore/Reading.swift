public enum Evidence: Equatable {
    case match, mismatch, unknown
}

public enum Verdict: String, Codable {
    case pass, retry, unsure
}

public func judge(_ words: Evidence, _ sounds: Evidence) -> Verdict {
    if words == .mismatch || sounds == .mismatch {
        return .retry
    }
    return words == .match && sounds == .match ? .pass : .unsure
}

/// Quality is independent of whether the transcript matches the lesson.
public enum InputCheck: String, Codable, CaseIterable, Sendable {
    case ok, silence, quiet, short, noise, clipped, invalid

    public init(_ message: [String:String]) {
        guard let code = message["quality"], let value = Self(rawValue:code),
              message["voice"] == (value == .ok ? "yes" : "no") else {
            self = .invalid
            return
        }
        self = value
    }

    public var label: String {
        switch self {
        case .ok: return "קלט תקין"
        case .silence: return "שקט"
        case .quiet: return "חלש"
        case .short: return "קצר מדי"
        case .noise: return "רעש"
        case .clipped: return "עיוות"
        case .invalid: return "תקלה"
        }
    }

    public var instruction: String {
        switch self {
        case .ok: return ""
        case .silence: return "לא שמענו. נלחץ שוב על המיקרופון, וננסה יחד."
        case .quiet: return "שָׁמַעְנוּ קוֹל חַלָּשׁ. נִתְקָרֵב קְצָת לַמִּיקְרוֹפוֹן."
        case .short: return "שָׁמַעְנוּ רַק רֶגַע קָצָר. נְנַסֶּה שׁוּב בְּנַחַת."
        case .noise: return "יֵשׁ רַעַשׁ בָּרֶקַע. נְנַסֶּה בְּמָקוֹם שָׁקֵט."
        case .clipped: return "הַקּוֹל חָזָק מִדַּי. נִתְרַחֵק קְצָת מֵהַמִּיקְרוֹפוֹן."
        case .invalid: return "נִבְדֹּק אֶת הַמִּיקְרוֹפוֹן וּנְנַסֶּה שׁוּב."
        }
    }
}

/// Incomplete sentences only. Units are 20 ms, bounded to 3.5–5.5 s.
public enum ReadingPace {
    public static func limit(previous: Int?, retrying: Bool) -> Int {
        let baseline = min(275,max(175,previous ?? 175))
        return min(275,baseline + (retrying ? 50 : 0))
    }

    public static func updated(previous: Int?, observed: Int) -> Int {
        let baseline = limit(previous:previous,retrying:false)
        return max(175,baseline - 5,min(225,max(0,observed)) + 50)
    }
}
