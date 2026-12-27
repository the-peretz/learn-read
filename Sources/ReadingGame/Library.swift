import SQLite3
import CoreData
import SwiftUI
import SwiftData
import Security
import LocalAuthentication
import CommonCrypto
import ReadingCore

@Model final class Shelf {
    var data: Data
    init(data: Data) { self.data = data }
}
struct LogEntry: Codable {
    var date = Date()
    var seconds: Double
    var words: Int
    var status: String
    var first: Bool
    var target: String
}
enum GameTable: Hashable {
    case hebrew(HebrewMiniGame), english(EnglishGame), reading(Game)

    var key: String {
        switch self {
        case .hebrew(let game): "he." + game.rawValue
        case .english(let game): "en." + game.rawValue
        case .reading(let game): "reading." + game.rawValue
        }
    }

    static func award(assisted: Bool) -> Int { assisted ? 5 : 10 }
}

extension EnglishCheckpoint {
    var gameAward: Int {
        guard complete, let session else { return 0 }
        return GameTable.award(assisted: helped || extraClue == true || session.mistakes > 0)
    }
}

struct Child: Identifiable, Codable {
    var id = UUID()
    var name: String
    var girl: Bool
    var avatar: String
    var animal: String
    var color: Int
    var start: Int
    var journey: Journey
    var english: EnglishProgress?
    var read = false
    var solved = false
    var arrangement: [Int] = []
    var distinctMissions: Bool? = true

    mutating func migrateMission() {
        guard distinctMissions != true else { return }
        distinctMissions = true
        // A legacy checkpoint in these games refers to a different reading.
        // Keep the story, game, unit and all rewards, but never credit the new text.
        guard journey.game != .chest else { return }
        arrangement = []
        solved = false
        read = false
        evaluated = false
        tried = false
    }
    private(set) var gameScores: [String:Int]?
    func score(_ table: GameTable) -> Int { gameScores?[table.key] ?? 0 }
    mutating func credit(_ table: GameTable, _ amount: Int) {
        if gameScores == nil { gameScores = [:] }
        gameScores?[table.key,default:0] += amount
    }

    var points = 0
    // Purchases are permanent and unique, including in existing profiles.
    static let shopItems = ["🎀","🎩","👑","🧢","🪴","🧸","🎏"]
    static let itemCost = 10
    var totalPoints: Int {
        points + Self.itemCost * Self.shopItems.filter { rewards.contains($0) }.count
    }
    var font = 54.0
    var goal = 10
    var sounds = true
    var music = false
    var automaticGuide: Bool?
    var guidesEnabled: Bool { automaticGuide ?? true }
    var rewards: [String] = []
    var worn = ""
    var log: [LogEntry] = []
    var personal: [Tale] = []
    var customPosition: [Int:Int] = [:]
    var stickers: [String] = []
    // Bounded signal diagnostics. Never persist audio, transcripts or device IDs.
    var sentencePauseFrames: Int?
    var inputChecks: [InputCheck]?
    mutating func rememberInput(_ value: InputCheck) {
        inputChecks = Array(((inputChecks ?? []) + [value]).suffix(20))
    }
    var letterFeedback: [String:Int]?
    mutating func teachLetter(_ key:String) {
        var counts = letterFeedback ?? [:]
        counts[key] = min(2,counts[key,default:0]+1)
        letterFeedback = counts
    }
    var evaluated: Bool?
    var tried = false
    var perfect = true
    var best: [Int:Int] = [:]
    var cleanUnits = 0
    var improved: [Int] = []
    var mistakes: [String:Int] = [:]
    var daily = Date.distantPast
    var treats = 0

    mutating func awardTreat(now: Date) {
        guard !Calendar.current.isDate(daily,inSameDayAs:now) else { return }
        daily = now
        treats += 1
    }

    var englishNarration: Bool { guidesEnabled && (english?.settings.narration ?? true) }

    mutating func collectEnglish(_ progress: inout EnglishProgress) {
        let previous = progress.collection
        progress.collection.unlock(progress.everMasteredIDs,worlds:progress.completedWorldIDs)
        for (index,world) in EnglishCatalog.worldIDs.enumerated()
            where progress.collection.stamps.contains(world) && !previous.stamps.contains(world) {
            stickers.append(EnglishArt.stamps[index])
        }
        for gift in EnglishGift.allCases where progress.collection.owns(gift) && !rewards.contains(gift.id) {
            rewards.append(gift.id)
        }
    }

    /// Apply to a copy. Library.save publishes the new checkpoint and awards together.
    mutating func advanceMission(story index:Int, game:Game, unit:Int) -> Bool {
        guard Book.all.indices.contains(index), journey.unit == unit else { return false }
        let story = Book.all[index]
        guard journey.complete(index,game,read:read,solved:solved,count:story.units.count) else { return false }
        read = false
        solved = false
        arrangement = []
        tried = false
        evaluated = false
        if journey.story != index {
            points += perfect ? 15 : 10
            stickers.append(story.units[unit].icon)
            best[index] = cleanUnits
            cleanUnits = 0
            perfect = true
            if journey.story == Book.all.count || Book.all[journey.story].world != story.world {
                points += 100
                rewards.append(symbols[story.world])
            }
        }
        return true
    }
}
struct Standing: Identifiable {
    let id: UUID
    let name: String
    let avatar: String
    let score: Int
    let rank: Int

    static func table(_ children: [Child], game: GameTable? = nil) -> [Standing] {
        let sorted = children.map { child in (child, game.map { child.score($0) } ?? child.totalPoints) }
            .filter { game == nil || $0.1 > 0 }.sorted { $0.1 > $1.1 }
        var rows: [Standing] = []
        for (child, score) in sorted {
            let rank = rows.last.flatMap { $0.score == score ? $0.rank : nil } ?? (rows.count + 1)
            rows.append(Standing(id:child.id,name:child.name,avatar:child.avatar,score:score,rank:rank))
        }
        return rows
    }
}

struct Gate {
    static let shared = Gate(directory: URL.applicationSupportDirectory
        .appendingPathComponent("local.learnread.game/ParentAccess"))
    let directory: URL
    var file: URL { directory.appendingPathComponent("PIN.v1") }
    var readLegacy: () -> Data? = {
        var query = legacyQuery
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    private static let legacyQuery: [String:Any] = [
        kSecClass as String:kSecClassGenericPassword,
        kSecAttrService as String:"local.learnread.game",
        kSecAttrAccount as String:"parent"
    ]

    // Only first-run setup needs to distinguish a new installation from a
    // cancelled profile setup. Request metadata only, never the secret here.
    func status() -> OSStatus {
        if FileManager.default.fileExists(atPath:directory.path) { return errSecSuccess }
        return SecItemCopyMatching(Self.legacyQuery as CFDictionary, nil)
    }

    enum Failure: Error { case unavailable, invalid, authentication }
    static func valid(_ pin: String) -> Bool {
        pin.count == 4 && pin.allSatisfy { $0.isASCII && $0.isNumber }
    }

    private func verifier(_ pin: String, salt: [UInt8]) throws -> Data {
        guard Self.valid(pin) else { throw Failure.invalid }
        var hash = [UInt8](repeating:0, count:32)
        let result = pin.withCString {
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), $0, pin.utf8.count,
                                  salt, salt.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                                  600_000, &hash, 32)
        }
        guard result == kCCSuccess else { throw Failure.unavailable }
        return Data(salt + hash)
    }

    func store(_ pin: String, replacing: Bool = false) throws {
        var salt = [UInt8](repeating:0, count:16)
        guard SecRandomCopyBytes(kSecRandomDefault, 16, &salt) == errSecSuccess else { throw Failure.unavailable }
        let data = try verifier(pin, salt:salt)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true,
                                                attributes:[.posixPermissions:0o700])
        try data.write(to:file, options:replacing ? .atomic : .withoutOverwriting)
    }

    func verify(_ pin: String) throws -> Bool {
        guard Self.valid(pin) else { return false }
        let data: Data
        do {
            data = try Data(contentsOf:file)
        } catch CocoaError.fileReadNoSuchFile {
            // Migrate the stored secret even on a typo, so retries stay local.
            guard !FileManager.default.fileExists(atPath:directory.path),
                  let old = readLegacy(), let code = String(data:old,encoding:.utf8) else {
                throw Failure.unavailable
            }
            try store(code)
            return code == pin
        }
        guard data.count == 48 else { throw Failure.unavailable }
        return try verifier(pin,salt:Array(data.prefix(16))) == data
    }

    func reset(_ pin: String, authenticate: () async throws -> Bool) async throws {
        guard Self.valid(pin) else { throw Failure.invalid }
        guard try await authenticate() else { throw Failure.authentication }
        try Task.checkCancellation()
        try store(pin,replacing:true)
    }
}
@MainActor final class Library: ObservableObject {
    @Published var children: [Child] = []
    @Published var selected = 0
    @Published var error = ""
    let db: ModelContainer?
    private var record: Shelf?
    private(set) var canSave = false
    init(memory:Bool = false, directory: URL? = nil) {
        do {
            let configuration: ModelConfiguration
            if memory {
                configuration = ModelConfiguration(isStoredInMemoryOnly:true)
            } else {
                let folder = directory ?? URL.applicationSupportDirectory.appending(path:"local.learnread.game")
                configuration = try Self.profileConfiguration(in:folder)
            }
            let container = try ModelContainer(for:Shelf.self,configurations:configuration)
            let (shelf, profiles) = try Self.load(container)
            db = container
            record = shelf
            children = profiles
            for index in children.indices { children[index].migrateMission() }
            canSave = true
        } catch {
            db = nil
            self.error = "לא הצלחנו לטעון את ההתקדמות. יש לפתוח מחדש את המשחק."
        }
    }

    private static func load(_ container: ModelContainer) throws -> (Shelf?, [Child]) {
        let shelves = try container.mainContext.fetch(FetchDescriptor<Shelf>())
        guard shelves.count <= 1 else { throw CocoaError(.fileReadCorruptFile) }
        guard let shelf = shelves.first else { return (nil, []) }
        return (shelf, try JSONDecoder().decode([Child].self,from:shelf.data))
    }

    private static func profileConfiguration(in folder: URL) throws -> ModelConfiguration {
        let files = FileManager.default
        try files.createDirectory(at:folder,withIntermediateDirectories:true)
        let entries = try files.contentsOfDirectory(atPath:folder.path)
        let destination = folder.appending(path:"Profiles-v2")
        let name = "Profiles.store"
        // The directory itself commits the import, even for a family with no profiles.
        if !entries.contains(destination.lastPathComponent) {
            let staging = folder.appending(path:".import-\(UUID())")
            try files.createDirectory(at:staging,withIntermediateDirectories:false)
            defer { try? files.removeItem(at:staging) }
            let copy = staging.appending(path:name)
            if entries.contains(name) {
                try snapshot(folder.appending(path:name),to:copy)
                try validateStore(at:copy)
            } else if entries.contains(where:{ $0.hasPrefix(name + "-") }) {
                throw CocoaError(.fileReadCorruptFile)
            }
            try autoreleasepool {
                let config = ModelConfiguration(url:copy,cloudKitDatabase:.none)
                let staged = try ModelContainer(for:Shelf.self,configurations:config)
                _ = try load(staged)
            }
            // Never replace a destination created by a simultaneous launch.
            guard renamex_np(staging.path,destination.path,UInt32(RENAME_EXCL)) == 0 else {
                throw CocoaError(.fileWriteUnknown)
            }
        }
        let url = destination.appending(path:name)
        try validateStore(at:url)
        return ModelConfiguration(url:url,cloudKitDatabase:.none)
    }

    // SwiftData can initialize an empty file. Require existing store metadata first.
    private static func validateStore(at url: URL) throws {
        _ = try NSPersistentStoreCoordinator.metadataForPersistentStore(
            ofType:NSSQLiteStoreType, at:url, options:[NSReadOnlyPersistentStoreOption:true])
    }

    // SQLite's online backup includes committed WAL pages without checkpointing the old app.
    private static func snapshot(_ source: URL, to target: URL) throws {
        var reader, writer: OpaquePointer?
        defer { sqlite3_close(reader); sqlite3_close(writer) }
        guard sqlite3_open_v2(source.path,&reader,SQLITE_OPEN_READONLY,nil) == SQLITE_OK,
              sqlite3_open(target.path,&writer) == SQLITE_OK,
              let backup = sqlite3_backup_init(writer,"main",reader,"main") else {
            throw CocoaError(.fileReadUnknown)
        }
        let result = sqlite3_backup_step(backup,-1)
        guard sqlite3_backup_finish(backup) == SQLITE_OK, result == SQLITE_DONE else {
            throw CocoaError(.fileWriteUnknown)
        }
    }
    var child: Child { children[selected] }
    @discardableResult func save(_ next: [Child]) -> Bool {
        guard let db, canSave else { error = "לא ניתן לשמור. יש לבדוק את ספריית הפרופילים."; return false }
        do {
            let data = try JSONEncoder().encode(next)
            let item = record ?? Shelf(data: data)
            if record == nil { db.mainContext.insert(item) }
            item.data = data
            try db.mainContext.save()
            record = item
            children = next
            return true
        } catch {
            db.mainContext.rollback()
            self.error = "השמירה נכשלה. ההתקדמות נשארה בנקודה הקודמת. כדאי לבדוק שטח פנוי ולנסות שוב."
            return false
        }
    }
    private var practiceStart: (child: UUID, date: Date)?
    func practiceActive(_ active: Bool, now: Date = Date()) {
        if active {
            guard children.indices.contains(selected), practiceStart?.child != child.id else { return }
            practiceStart = (child.id,now)
            return
        }
        guard let start = practiceStart else { return }
        practiceStart = nil
        guard now > start.date, let index = children.firstIndex(where: { $0.id == start.child }),
              var progress = children[index].english,
              !progress.checkpoint.placement, !progress.checkpoint.complete else { return }
        progress.recordPractice(from:start.date,to:now)
        var updated = children
        updated[index].english = progress
        save(updated)
    }

    func openEnglish() -> Bool {
        var updated = child
        var progress = updated.english ?? EnglishProgress()
        updated.collectEnglish(&progress)
        guard child.english?.collection != progress.collection || updated.rewards != child.rewards else { return true }
        updated.english = progress
        return change { $0 = updated }
    }

    @discardableResult func updateEnglish(_ id: UUID, _ action: EnglishAction, at boundary: EnglishCheckpoint,
                                          now: Date = Date()) -> Bool {
        guard children.indices.contains(selected), child.id == id, var progress = child.english,
              progress.apply(action,at:boundary,now:now) else { return false }
        let completed = progress.lastCompletion?.round != child.english?.lastCompletion?.round
        if let start = practiceStart, start.child == id, !boundary.placement && !boundary.complete {
            progress.recordPractice(from:start.date,to:now)
        }
        let saved = change {
            let step = progress.checkpoint
            if !boundary.complete, step.complete, let game = step.scoringGame {
                $0.credit(.english(game),step.gameAward)
            }
            if completed {
                if boundary.session == nil { $0.points += 1 }
                $0.awardTreat(now:now)
                $0.collectEnglish(&progress)
            }
            $0.english = progress
        }
        if saved && practiceStart?.child == id { practiceStart = (id,now) }
        return saved
    }

    @discardableResult func change(_ body: (inout Child)->Void) -> Bool {
        var updated = children
        body(&updated[selected])
        return save(updated)
    }
}

struct GateView: View {
    var create = false
    var witness = ""
    var teachable = false
    var approved: (Bool)->Void
    @Environment(\.dismiss) var dismiss
    @State private var pin = ""
    @State private var repeatPIN = ""
    @State private var notice = ""
    @State private var witnessed = false
    @State private var teach = false
    @AppStorage("until") private var until = 0.0
    @AppStorage("failures") private var failures = 0
    @State private var resetting = false
    @State private var busy = false
    @State private var unavailable = false
    @State private var updated = false
    private var choosing: Bool { create || resetting }

    private func switchMode() {
        resetting.toggle()
        updated = false
        pin = ""
        repeatPIN = ""
        notice = ""
    }

    @MainActor private func submit() async {
        updated = false
        let now = Date().timeIntervalSince1970
        guard choosing || now >= until else { notice = "אפשר לנסות שוב בעוד \(Int(until-now)+1) שניות"; return }
        guard Gate.valid(pin) else { notice = "יש להקליד ארבע ספרות"; return }
        if choosing && pin != repeatPIN { notice = "הקודים שונים"; return }
        do {
            if resetting {
                try await Gate.shared.reset(pin) {
                    try await LAContext().evaluatePolicy(.deviceOwnerAuthentication,
                        localizedReason:"אישור איפוס קוד ההורים במשחק המסע לקריאה")
                }
                failures = 0
                until = 0
                unavailable = false
                switchMode()
                updated = true
                notice = "הקוד עודכן. הזינו את הקוד החדש לכניסה."
                return
            }
            if create {
                try Gate.shared.store(pin)
            } else if try !Gate.shared.verify(pin) {
                failures += 1
                until = now + min(60, pow(2.0, Double(min(failures,6))))
                pin = ""
                notice = "הקוד שגוי. נמתין מעט וננסה שוב."
                return
            }
        } catch {
            if resetting {
                notice = "האיפוס לא הושלם. הקוד לא השתנה."
            } else if create {
                notice = "לא ניתן לשמור את הקוד. יש לסגור את החלון ולנסות שוב."
            } else {
                unavailable = true
                notice = "הקוד אינו זמין. אפשר לאפס אותו באמצעות אימות במק."
            }
            return
        }
        failures = 0
        until = 0
        dismiss()
        approved(teachable && teach && witnessed)
    }

    var body: some View {
        VStack(spacing:18) {
            Image(systemName:"lock.shield").font(.largeTitle)
            Text(resetting ? "איפוס קוד הורים" : create ? "בחירת קוד הורים" : "כניסת הורים").font(.title.bold())
            if resetting {
                Text("בחרו קוד חדש ואשרו באמצעות Touch ID או סיסמת המק. הפרופילים וההתקדמות יישמרו.")
                    .multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true)
            } else if !witness.isEmpty {
                Text(witness).font(.title)
                Toggle("שמעתי את כל הקטע והוא נקרא נכון", isOn:$witnessed)
                if teachable {
                    Toggle("שמעתי גם את הניסיון האחרון במיקרופון והוא היה נכון. להשתמש בו להתאמה אישית",isOn:$teach)
                        .fixedSize(horizontal:false,vertical:true)
                }
            }
            if !unavailable || resetting {
                SecureField("ארבע ספרות", text:$pin).textFieldStyle(.roundedBorder)
                if choosing { SecureField("הקלדה חוזרת",text:$repeatPIN).textFieldStyle(.roundedBorder) }
            }
            if !create {
                Button(resetting ? "חזרה לכניסה" : "שכחתם את הקוד?") { switchMode() }.buttonStyle(.link)
            }
            Text(notice).foregroundStyle(updated ? Color.green : Color.red)
                .fixedSize(horizontal:false,vertical:true)
            HStack {
                Button("ביטול") { dismiss() }
                if !unavailable || resetting {
                    Button(resetting ? "אימות ואיפוס" : create ? "שמירת קוד" : "אישור") {
                        guard !busy else { return }
                        busy = true
                        Task { await submit(); busy = false }
                    }.keyboardShortcut(.defaultAction).disabled(!resetting && !witness.isEmpty && !witnessed)
                }
            }
        }.padding(32).frame(width:440).disabled(busy).interactiveDismissDisabled(busy)
    }
}
