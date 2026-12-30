import SwiftUI
import ReadingCore

extension Mission {
    func initialize() {
        if practice {
            drill = child.mistakes.filter { $0.value > 0 }.keys.sorted().map { ReadingCore.Unit($0,"⭐") }
        }
        let path = child.journey
        if !free {
            guard index >= child.start, index <= path.story,
                  index < path.story || (games.firstIndex(of:replayGame) ?? 3) <= (games.firstIndex(of:path.game) ?? -1)
            else { back(); return }
        }
        normal = !free && index == path.story && replayGame == path.game
        game = free ? .chest : replayGame
        position = normal ? path.unit : personal ? max(0,child.customPosition[index,default:0]) : 0
        reset()
    }
    func reset() {
        voice.stop()
        review = Review()
        read = normal && child.read
        solved = free || normal && child.solved
        pieces = normal ? child.arrangement : []
        missing = game == .train && !solved ? MissingWord(tale,position:position,pieces:pieces) : nil
        order = tiles.indices.shuffled()
        if order == Array(tiles.indices) { order.reverse() }
        choices = tale.units.map(\.icon).shuffled()
        attempts = 0
        phraseMode = false
        learningKey = nil
        usedHelp = normal && child.tried
        reported = normal && child.evaluated == true
        feedback = ""
        focus = nil
        earned = 0
        explain()
    }
    func checkpoint() {
        guard normal else { return }
        if !library.change({ c in
            c.solved = solved; c.arrangement = pieces
        }) { solved = child.solved; pieces = child.arrangement }
    }
    func pick(_ i:Int) {
        let correct = sentence.count == 1 ? sentence : tiles[pieces.count]
        if tiles[i] == correct {
            pieces.append(i)
            solved = sentence.count == 1 || pieces.count == tiles.count
            feedback = ""
            checkpoint()
        } else {
            feedback = "נַקְשִׁיב וּנְנַסֶּה שׁוּב"
            explain(["בואו נקשיב שוב לסדר המילים.",sentence])
        }
    }
    func help(_ step:Int) {
        guard !words.isEmpty else { return }
        usedHelp = true
        if normal { library.change { $0.tried = true; $0.perfect = false } }
        let word = words[min(focus ?? 0,words.count-1)]
        var parts = [String]()
        for ch in word where !ch.isPunctuation {
            let vowel = ch.unicodeScalars.contains { (0x5b1...0x5bb).contains($0.value) || $0.value == 0x5c7 }
            if parts.isEmpty || vowel { parts.append(String(ch)) }
            else { parts[parts.count-1].append(ch) }
        }
        if step == 3 { feedback = parts.joined(separator:"  ·  ") }
        if step == 4 && game == .train && !free {
            voice.guide([sentence])
            return
        }
        voice.speak(step == 4 ? [sentence] : step == 3 ? parts : [word])
    }
    func listen() {
        feedback = ""
        focus = nil
        duration = 0
        learningKey = nil
        started = Date()
        voice.start(prompt,second:letterName != nil || review.state == .listenAgain || review.state == .parent,
                    sentencePause:ReadingPace.limit(previous:child.sentencePauseFrames,retrying:attempts > 0)) { message in
            let check = InputCheck(message)
            guard check == .ok else {
                library.change { $0.rememberInput(check) }
                feedback = check.instruction
                explain([check.instruction])
                return
            }
            let first = message["final"] ?? ""
            let firstReview = review
            if letterName != nil {
                let evaluation = LetterEval(sentence,first:first,second:message["second"] ?? "",
                                            sound:message["sound"] ?? "",nameSound:message["nameSound"] ?? "")
                let pass = phraseMode
                    ? LetterEval.phrasePasses(sentence,first:first,second:message["second"] ?? "",sound:message["sound"] ?? "")
                    : evaluation.passes(child.letterFeedback ?? [:])
                if pass {
                    review.read(.pass)
                } else {
                    review.read(.unsure)
                    if review.state == .secondModel {
                        review.resolve(.unsure,conflict:false)
                        learningKey = phraseMode ? nil : evaluation.candidate
                    }
                }
            } else {
                review.assess(sentence, first:first, second:message["second"], comparable:message["sound"] == "match")
            }
            let heard = [first,message["second"] ?? ""].filter { !$0.isEmpty }
            let matched = heard.map { transcript in
                LetterEval.matchesPhrase(prompt,spoken:transcript) ? 3 : ReadingCore.Alignment.prefix(prompt,transcript)
            }.max()
            if let matched, matched < ReadingCore.Alignment.words(prompt).count { focus = matched }
            // A repeated mistake asks for a parent but still counts as a mistake.
            let mistaken = review.state == .listening || review.mistakes > firstReview.mistakes
            let status = review.state == .accepted ? "pass" : mistaken ? "retry" : "unsure"
            if !record(status,seconds:duration > 0 ? duration : Date().timeIntervalSince(started)) { review = firstReview; return }
            if !read {
                attempts += 1
                feedback = review.state == .parent ? "נִקְרָא שׁוּב אוֹ נַזְמִין הוֹרֶה לְהַקְשִׁיב" :
                    status == "retry" ? "נְנַסֶּה שׁוּב אֶת כָּל הַקֶּטַע" : "אֶפְשָׁר לִשְׁמֹעַ שׁוּב?"
                if heard.isEmpty && letterName == nil {
                    feedback = "שָׁמַעְנוּ קוֹל, אֲבָל לֹא זִהִינוּ מִלִּים. " + feedback
                    explain(["שמענו קול, אבל לא זיהינו מילים. ננסה שוב יחד."])
                } else if letterName != nil {
                    let answers = heard.map {
                        $0.count > 30 ? String($0.prefix(30)) + "…" : $0
                    }
                    let description = answers.isEmpty ? "שָׁמַעְנוּ קוֹל אַךְ לֹא זִהִינוּ מִלָּה" :
                        "הַמַּחְשֵׁב זִהָה ״" + answers.joined(separator:" / ") + "״"
                    if review.state == .listenAgain && !phraseMode {
                        feedback = "אֶפְשָׁר לְנַסּוֹת גַּם אֶת הַמִּשְׁפָּט"
                    }
                    feedback = description + "\n" + feedback
                    explain()
                } else if attempts >= 2 && sentence.count > 1 { help(min(attempts,4)) }
                else if tale.world <= 1 { help(2) }
                else { explain() }
            }
        }
    }
    @discardableResult func record(_ status:String, seconds:Double, teach:Bool = false) -> Bool {
        let success = status == "pass" || status == "parent"
        let first = !reported
        let accurate = status == "pass" && attempts == 0 && !usedHelp
        let ok = library.change { p in
            if status != "parent" { p.rememberInput(.ok) }
            if status == "pass" && words.count > 1 {
                p.sentencePauseFrames = ReadingPace.updated(previous:p.sentencePauseFrames, observed:voice.lastPause)
            }
            p.log.append(LogEntry(seconds:seconds,words:prompt.split(separator:" ").count,status:status,first:first,target:prompt))
            if teach, status == "parent", let key = learningKey, letterName != nil {
                p.teachLetter(key)
            }
            if normal {
                p.read = success
                if status == "pass" || status == "retry" { p.evaluated = true }
                if !accurate { p.perfect = false; p.tried = true }
                if accurate { p.cleanUnits += 1 }
            }
            if status == "retry", let focus, words.indices.contains(focus) {
                p.mistakes[words[focus],default:0] += 1
            }
            if success && practice { p.mistakes[sentence] = 0 }
            if success { p.awardTreat(now:Date()) }
        }
        guard ok else { return false }
        if status == "pass" || status == "retry" { reported = true }
        if success {
            if accurate { clean += 1 }
            read = true
            feedback = (child.girl ? "אַתְּ נֶהֱדֶרֶת, " : "אַתָּה נֶהֱדָר, ")+child.name+"!"
            if child.sounds { NSSound(named:"Pop")?.play() }
        }
        return true
    }
    func advance() {
        guard read, solved, !done else { return }
        let count = tale.units.count
        let last = position == count-1
        let before = child.points
        var p = child
        if normal {
            guard p.advanceMission(story:index,game:game,unit:position) else { return }
        } else if personal {
            let wasDone = p.customPosition[index] == -1
            if !wasDone {
                p.customPosition[index] = last ? -1 : position+1
                if last { p.points += 10; p.stickers.append("📖") }
            }
        } else if !practice && last && index < p.journey.story && !p.improved.contains(index),
                  let old = p.best[index], clean * 3 > old {
            p.points += 5
            p.improved.append(index)
        }
        if !free { p.credit(.reading(game), GameTable.award(assisted:false)) }
        guard library.save(library.children.enumerated().map { $0.offset == library.selected ? p : $0.element }) else { return }
        if last {
            earned = p.points-before
            done = true
            explain()
            if child.sounds { NSSound(named:"Glass")?.play() }
        } else { position += 1; reset() }
    }
}

extension Mission {
    var directions: [String] {
        if done { return ["כל הכבוד! סיימנו. בואו נחזור למפה."] }
        if read {
            if !solved && game == .pictures {
                return ["איזה יופי! עכשיו נבחר את התמונה המתאימה."]
            }
            if game == .chest && !free && position == tale.units.count-1 {
                return ["הצלחתם! לחצו על המפתח ונפתח את התיבה."]
            }
            return ["כל הכבוד! נמשיך עם החץ למטה."]
        }
        if !solved && !free {
            if game == .chest {
                let numbers = ["אחת","שתיים","שלוש","ארבע","חמש","שש","שבע","שמונה"]
                let number = numbers.indices.contains(position) ? numbers[position] : String(position+1)
                return ["בואו נגלה מה מסתתר בתחנה מספר " + number + "."]
            }
            if game == .train {
                if missing != nil {
                    return ["איזו מילה חסרה? בואו נקשיב.",sentence,
                            "לחצו על הרמקולים, ואז בחרו את המילה החסרה."]
                }
                return ["בואו נבנה רכבת! הקשיבו.",sentence,"עכשיו נבחר את הקרונות לפי הסדר."]
            }
        }
        if attempts > 0 && letterName != nil && !phraseMode, let phrase = LetterEval.phrase(sentence) {
            return ["אפשר גם לנסות במשפט. למשל,", phrase, "כדי לנסות, נלחץ על קריאת המשפט."]
        }
        if attempts > 0 { return ["ננסה יחד? נשמע דוגמה, ואז נלחץ על המיקרופון ונקרא."] }
        if letterName != nil && !phraseMode {
            return ["איך קוראים לאות הזאת? לחצו על המיקרופון. אפשר גם להגיד איזה צליל היא עושה."]
        }
        return ["רוצים לשמוע דוגמה? לחצו על הרמקול. כדי לקרוא, לחצו על המיקרופון."]
    }

    func explain(_ words: [String]? = nil) {
        guard child.guidesEnabled else { return }
        voice.guide(words ?? directions)
    }

    func chooseWord(_ word:String) {
        guard let missing, !solved, !active else { return }
        if missing.accepts(word) {
            solved = true
            feedback = "מְצֻיָּן! עַכְשָׁו נִקְרָא בְּקוֹל"
            checkpoint()
        } else {
            feedback = "כִּמְעַט! נַקְשִׁיב שׁוּב"
            explain(["כמעט! איזו מילה שמעתם?",sentence])
        }
    }
}
