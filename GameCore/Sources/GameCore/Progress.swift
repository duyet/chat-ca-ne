import Foundation

public struct Record: Codable, Equatable, Sendable {
    public var time: Double
    public var misses: Int
    public var score: Int
    /// The knife and the cook's level at that time.
    public var knife: KnifeStyle?
    public var cookLevel: Int?
    /// From build 1, when a level had one fish. The next win replaces it.
    public var isOld = false

    public init(time: Double, misses: Int, score: Int = 0, knife: KnifeStyle? = nil, cookLevel: Int? = nil) {
        self.time = time
        self.misses = misses
        self.score = score
        self.knife = knife
        self.cookLevel = cookLevel
    }

    public init(from decoder: Decoder) throws {
        let file = try decoder.container(keyedBy: CodingKeys.self)
        time = try file.decode(Double.self, forKey: .time)
        misses = try file.decode(Int.self, forKey: .misses)
        score = (try? file.decode(Int.self, forKey: .score)) ?? 0
        knife = try? file.decode(KnifeStyle.self, forKey: .knife)
        cookLevel = try? file.decode(Int.self, forKey: .cookLevel)
        isOld = (try? file.decode(Bool.self, forKey: .isOld)) ?? false
    }

    /// More points win, and with the same points less time.
    func beats(_ old: Record) -> Bool {
        old.isOld || score > old.score || (score == old.score && time < old.time)
    }

    var isPossible: Bool { time.isFinite && time > 0 && misses >= 0 && score >= 0 }
}

/// How a try ended. `run` is a number for this try, so it pays only once.
public struct Outcome: Sendable {
    public var run: UInt64
    public var level: Int
    public var isHard = false
    public var isWon = false
    public var isSpared = false
    public var record: Record
    public var techniques: [Technique: Int] = [:]
    public var chopped: [ToppingKind: Int] = [:]
    public var worstStreak = 0
    /// Nil when the level has no limit.
    public var chopsLeft: Int?
    public var caught: Guise?
    public var eaten = 0
    public var firstChop = 0.0
    public var isLeftOnly = false
    /// The customer got what they ordered.
    public var isServed = false
    public var trick: Trick?
    public var beaten: Trick?

    public init(run: UInt64, level: Int, record: Record) {
        self.run = run
        self.level = level
        self.record = record
    }

    public init(_ game: Game, run: UInt64) {
        self.init(
            run: run, level: game.level.id, record: Record(time: game.elapsed, misses: game.misses, score: game.score))
        isHard = game.isHard
        isWon = game.isWon
        isSpared = game.isSpared
        techniques = game.techniques
        chopped = game.chopped
        worstStreak = game.worstStreak
        chopsLeft = game.chopsLeft
        caught = game.caught
        eaten = game.eaten
        firstChop = game.firstChop ?? 0
        isLeftOnly = game.isLeftOnly
        isServed = game.orderState.isMet
        trick = game.trick
        beaten = game.beaten
    }
}

/// What a try earned.
public struct Reward: Equatable, Sendable {
    public var isBest = false
    public var isFirstWin = false
    public var stars = 0
    public var xp = 0
    public var scales = 0
    public var cookLevel = 1
    /// How many cook levels it brought.
    public var levelsUp = 0
    public var dish: Dish?
    public var isNewDish = false
    /// Beaten for the first time.
    public var newTrick: Trick?
    /// Opened by this win.
    public var newTool: Tool?
    /// Found for the first time.
    public var secrets: [Secret] = []

    public init() {}
}

/// Silly numbers for the player to be ashamed of.
public struct Tally: Codable, Equatable, Sendable {
    public var tries = 0
    public var losses = 0
    public var wins = 0
    public var misses = 0
    /// Losses in a row, now and at worst.
    public var losingStreak = 0
    public var worstLosingStreak = 0
    /// Misses in a row, at worst.
    public var worstMissStreak = 0

    public init() {}
}

public struct Progress: Codable, Equatable, Sendable {
    /// 2 has twenty levels. Build 1 had ten and saved no version.
    static let version = 2
    /// Where the levels of build 1 are now.
    static let oldLevels = [1: 1, 2: 2, 3: 5, 4: 6, 5: 9, 6: 10, 7: 13, 8: 14, 9: 17, 10: 20]

    /// The best run of each finished level, by level number.
    public private(set) var best: [Int: Record] = [:]
    /// The same for hard mode.
    public private(set) var hard: [Int: Record] = [:]
    /// The most stars one run of each finished level earned, 1 to 3.
    public private(set) var stars: [Int: Int] = [:]
    /// Losses since the last win, by level number.
    public private(set) var losses: [Int: Int] = [:]
    public private(set) var knife = KnifeStyle.thep
    public private(set) var cook = Cook()
    public private(set) var dishes: Set<String> = []
    /// Techniques that worked at least once.
    public private(set) var techniques: Set<String> = []
    public private(set) var tally = Tally()
    public private(set) var secrets: Set<String> = []
    /// Tricks that came, that the player beat, and the one of the last game.
    public private(set) var seenTricks: Set<Trick> = []
    public private(set) var beatenTricks: Set<Trick> = []
    public private(set) var lastTrick: Trick?
    /// Lessons that were shown.
    public private(set) var seenGuides: Set<Guide> = []
    /// The tools the cook takes along, two at most.
    public private(set) var tools: [Tool] = []
    /// What the game before this one was like. Some guests come because of it.
    private var wasFlawless = false
    private var perfectsBefore = 0
    private var lastRun: UInt64?
    private var version = Progress.version
    public var sass = Sass.cheeky
    public var soundOn = true
    public var musicOn = true
    public var hapticsOn = true
    public var voicesOn = true

    public init() {}

    /// Reads each part on its own. A file from another version of the app may
    /// lack one, and that must not cost the player the rest.
    public init(from decoder: Decoder) throws {
        let file = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, or standard: Value) -> Value {
            (try? file.decode(Value.self, forKey: key)) ?? standard
        }
        func records(_ key: CodingKeys) -> [Int: Record] {
            // One broken record must not take the others along.
            read(key, or: [Int: Lenient<Record>]()).compactMapValues(\.value).filter { $1.isPossible }
        }
        let known = Set((Level.all + Level.hidden).map(\.id))
        let saved = read(.stars, or: [Int: Int]())
        soundOn = read(.soundOn, or: true)
        musicOn = read(.musicOn, or: true)
        hapticsOn = read(.hapticsOn, or: true)
        voicesOn = read(.voicesOn, or: true)
        sass = read(.sass, or: .cheeky)

        if read(.version, or: 1) < 2 {
            convert(records(.best), stars: saved)
        } else {
            best = records(.best).filter { known.contains($0.key) }
            hard = records(.hard).filter { known.contains($0.key) }
            for id in best.keys { stars[id] = min(3, max(1, saved[id] ?? 1)) }
            losses = read(.losses, or: [:]).filter { known.contains($0.key) && $0.value > 0 }
            cook = read(.cook, or: Cook())
            dishes = Set(read(.dishes, or: [String]()).filter { Dish(id: $0) != nil })
            techniques = Set(read(.techniques, or: [String]()).filter { Technique(rawValue: $0) != nil })
            tally = read(.tally, or: Tally())
            secrets = Set(read(.secrets, or: [String]()).filter { Secret(rawValue: $0) != nil })
            seenTricks = Set(read(.seenTricks, or: [String]()).compactMap(Trick.init))
            beatenTricks = Set(read(.beatenTricks, or: [String]()).compactMap(Trick.init))
            lastTrick = read(.lastTrick, or: nil)
            seenGuides = Set(read(.seenGuides, or: [String]()).compactMap(Guide.init))
            for tool in read(.tools, or: [String]()).compactMap(Tool.init) where !tools.contains(tool) { take(tool) }
            wasFlawless = read(.wasFlawless, or: false)
            perfectsBefore = read(.perfectsBefore, or: 0)
            lastRun = read(.lastRun, or: nil)
        }
        choose(read(.knife, or: .thep))
    }

    /// Build 1: the levels moved, and there was no cook level. The player keeps
    /// the levels, the stars and the knives, and gets a fair start.
    private mutating func convert(_ old: [Int: Record], stars saved: [Int: Int]) {
        for (id, record) in old {
            guard let new = Self.oldLevels[id] else { continue }
            var record = record
            record.isOld = true
            best[new] = record
            stars[new] = min(3, max(1, saved[id] ?? 1))
        }
        cook.learn(old.count * 90)
        cook.earn(old.count * 12)
        if old.count >= 4 { cook.gift(.tre) }
        if old.count >= 10 { cook.gift(.vang) }
    }

    // MARK: Levels

    public var levelsDone: Int { best.keys.count { $0 <= Level.all.count } }
    private var highest: Int { best.keys.filter { $0 <= Level.all.count }.max() ?? 0 }
    /// Stars on the map, without the hidden levels.
    public var starCount: Int { stars.filter { $0.key <= Level.all.count }.values.reduce(0, +) }
    public var hasFinishedGame: Bool { best[Level.all.count] != nil }

    /// Everything up to one after the highest finished level is open.
    public func isUnlocked(level: Int) -> Bool {
        if let secret = Level.find(level)?.secret { return hasFound(secret) }
        return level <= highest + 1
    }

    /// The first open level that is not finished yet, or the last one.
    public var nextLevel: Int { Level.all.first { best[$0.id] == nil }?.id ?? Level.all.count }

    /// Books a finished try, once, and says what it earned.
    @discardableResult
    public mutating func finish(_ outcome: Outcome) -> Reward {
        var reward = Reward()
        reward.cookLevel = cook.level
        guard outcome.run != lastRun, let level = Level.find(outcome.level) else { return reward }
        lastRun = outcome.run
        count(outcome)
        let found = Secret.found(in: outcome, losses: losses[level.id] ?? 0)
        var record = outcome.record
        record.knife = outcome.isHard ? nil : knife
        record.cookLevel = cook.level
        let kinds = outcome.techniques.keys.count
        let perfects = outcome.techniques[.perfect] ?? 0
        for technique in outcome.techniques.keys { techniques.insert(technique.rawValue) }

        lastTrick = outcome.trick
        if let trick = outcome.trick { seenTricks.insert(trick) }
        if let trick = outcome.beaten, beatenTricks.insert(trick).inserted {
            reward.newTrick = trick
            cook.earn(Secret.scales)
        }

        var xp = 0.0
        if outcome.isWon {
            losses[level.id] = nil
            let old = outcome.isHard ? hard[level.id] : best[level.id]
            reward.isFirstWin = old == nil || old!.isOld
            reward.isBest = old.map(record.beats) ?? true
            if reward.isBest { if outcome.isHard { hard[level.id] = record } else { best[level.id] = record } }
            let earned = level.stars(score: record.score, isServed: outcome.isServed).count { $0 }
            let before = outcome.isHard ? 0 : stars[level.id] ?? 0
            if !outcome.isHard { stars[level.id] = max(before, earned) }
            reward.stars = earned
            if reward.isFirstWin, !outcome.isHard, let tool = Tool.allCases.first(where: { $0.level == level.id }) {
                reward.newTool = tool
                // It lies ready while there is room.
                if tools.count < Tool.most, !tools.contains(tool) { tools.append(tool) }
            }

            // Playing the same level again teaches less.
            let share = reward.isFirstWin ? 1 : 0.35
            xp = Double(60 + 10 * level.id) * share + Double(20 * max(0, earned - before)) * (outcome.isHard ? 0 : 1)
            xp += Double(kinds * 8 + min(perfects, 10) * 4) * share
            if outcome.isHard { xp *= 1.5 }
            reward.scales = Int(Double(10 + level.id / 2 + 4 * earned) * (reward.isFirstWin ? 1 : 0.5))
            if !outcome.isSpared, let last = level.fish.last {
                let dish = Dish.cooked(from: level.fish.contains { $0.kind == .ho } ? .ho : last.kind, with: outcome.chopped)
                reward.dish = dish
                reward.isNewDish = dishes.insert(dish.id).inserted
                if reward.isNewDish { xp += 40 }
            }
        } else {
            losses[level.id, default: 0] += 1
            xp = Double(min(4 + kinds * 2, 14))
            reward.scales = 1
        }
        reward.scales += 10 * (outcome.chopped[.golden] ?? 0)
        reward.xp = Int((xp * (1 + 0.06 * Double(cook.rank(.scholar)))).rounded())
        wasFlawless = outcome.isWon && outcome.record.misses == 0
        perfectsBefore = perfects
        cook.learn(reward.xp)
        cook.earn(reward.scales)
        for secret in found { reward.secrets += discover(secret) }
        reward.levelsUp = cook.level - reward.cookLevel
        reward.cookLevel = cook.level
        return reward
    }

    // MARK: Secrets

    public func hasFound(_ secret: Secret) -> Bool { secrets.contains(secret.rawValue) }

    /// Books a secret once, and says which ones are new: finding enough of them
    /// is one too.
    @discardableResult
    public mutating func discover(_ secret: Secret) -> [Secret] {
        guard secrets.insert(secret.rawValue).inserted else { return [] }
        cook.learn(Secret.xp)
        cook.earn(Secret.scales)
        if secret == .driedFish { cook.gift(.kho) }
        return [secret] + (secrets.count >= Secret.forMidnight ? discover(.midnight) : [])
    }

    /// The guest that comes to this level now. Always for a reason.
    public func guest(at level: Level, isHard: Bool) -> Guise? {
        guard level.id >= 3, level.secret == nil else { return nil }
        func lives(_ guise: Guise) -> Bool { level.fish.contains { $0.kind == guise.kind } }
        if isHard, level.setting == .river { return .punk }
        // It pities whoever keeps losing.
        if lives(.ghost), (losses[level.id] ?? 0) >= 5 { return .ghost }
        // Good knife work attracts the vain ones.
        if lives(.pearl), perfectsBefore >= 4 { return .pearl }
        if lives(.golden), wasFlawless { return .golden }
        return nil
    }

    private mutating func count(_ outcome: Outcome) {
        tally.tries += 1
        tally.misses += outcome.record.misses
        tally.worstMissStreak = max(tally.worstMissStreak, outcome.worstStreak)
        if outcome.isWon {
            tally.wins += 1
            tally.losingStreak = 0
        } else {
            tally.losses += 1
            tally.losingStreak += 1
            tally.worstLosingStreak = max(tally.worstLosingStreak, tally.losingStreak)
        }
    }

    /// A species is in the fish book once a level with it is finished.
    public func hasCaught(_ kind: FishKind) -> Bool {
        Level.all.contains { best[$0.id] != nil && $0.fish.contains { $0.kind == kind } }
    }

    /// Whether this lesson is new. It is only once.
    public mutating func learn(_ guide: Guide) -> Bool { seenGuides.insert(guide).inserted }

    // MARK: Tools

    public func owns(_ tool: Tool) -> Bool { best[tool.level] != nil }

    /// Takes a tool along, or puts it back. A third one takes the place of the first.
    public mutating func take(_ tool: Tool) {
        guard owns(tool) else { return }
        if let i = tools.firstIndex(of: tool) {
            tools.remove(at: i)
        } else {
            tools.append(tool)
            if tools.count > Tool.most { tools.removeFirst() }
        }
    }

    // MARK: The cook

    public mutating func choose(_ knife: KnifeStyle) {
        if cook.owns(knife) { self.knife = knife }
    }

    @discardableResult
    public mutating func upgrade(_ knife: KnifeStyle) -> Bool { cook.upgrade(knife) }

    @discardableResult
    public mutating func train(_ skill: Skill) -> Bool { cook.train(skill) }

    public mutating func forgetSkills() { cook.forgetSkills() }

    public var kit: Kit { cook.kit(with: knife) }
}

/// Nil for a value that does not decode, instead of an error for all of them.
private struct Lenient<Value: Decodable>: Decodable {
    var value: Value?
    init(from decoder: Decoder) throws { value = try? Value(from: decoder) }
}

/// Keeps the progress in one small file on the device.
public struct ProgressStore: Sendable {
    private let file: URL

    public init(file: URL) { self.file = file }

    /// A missing or broken file starts a new game.
    public func load() -> Progress {
        guard let data = try? Data(contentsOf: file) else { return Progress() }
        return (try? JSONDecoder().decode(Progress.self, from: data)) ?? Progress()
    }

    public func save(_ progress: Progress) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(progress).write(to: file, options: .atomic)
    }
}
