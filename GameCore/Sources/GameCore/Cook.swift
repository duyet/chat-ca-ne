/// The knives. The raw values are the ones build 1 saved.
public enum KnifeStyle: String, CaseIterable, Codable, Sendable {
    /// The kitchen knife: good at everything, best for perfect chops.
    case thep
    /// The cleaver: slow, wide and heavy. Breaks bowls.
    case tre
    /// The fruit knife: quick and narrow. Fools fish.
    case vang
    /// A dried fish, hard as wood. A secret: no cook level opens it, and the
    /// fish cannot stop laughing.
    case kho

    public static let mostUpgrades = 5
    /// Scales for each upgrade.
    static let prices = [30, 60, 100, 150, 220]

    /// The cook level that opens it.
    public var cookLevel: Int {
        switch self {
        case .thep: 1
        case .tre: 3
        case .vang: 6
        case .kho: .max
        }
    }

    /// The knife's own numbers after some upgrades, before any skill.
    public func kit(upgrades: Int) -> Kit {
        let share = Double(min(max(upgrades, 0), Self.mostUpgrades)) / Double(Self.mostUpgrades)
        func grow(_ from: Double, _ to: Double) -> Double { from + (to - from) * share }
        var kit = Kit()
        switch self {
        case .thep:
            kit.fallTime = grow(0.090, 0.080)
            kit.recoverTime = grow(0.180, 0.160)
            kit.aim = grow(1, 1.08)
            kit.perfect = grow(0.10, 0.12)
        case .tre:
            kit.fallTime = grow(0.110, 0.098)
            kit.recoverTime = grow(0.210, 0.185)
            kit.aim = grow(1.08, 1.18)
            kit.strength = grow(1.4, 2)
            kit.breaks = true
            kit.blade = 66
        case .vang:
            kit.blade = 53
            kit.fallTime = grow(0.075, 0.066)
            kit.recoverTime = grow(0.155, 0.135)
            kit.aim = grow(0.94, 1.0)
            kit.feints = 3 + Int(share * 2)
        case .kho:
            kit.fallTime = grow(0.088, 0.078)
            kit.recoverTime = grow(0.175, 0.155)
            kit.aim = grow(1.0, 1.1)
            kit.strength = grow(1.1, 1.5)
            kit.charm = grow(0.2, 0.5)
        }
        return kit
    }
}

public enum SkillBranch: String, CaseIterable, Sendable {
    case hands, eyes, kitchen
}

/// Small helps the cook learns, three ranks each.
public enum Skill: String, CaseIterable, Codable, Sendable {
    // Hands
    case quick, steady, strong, nimble, spare
    // Eyes
    case focus, patience, stagger, trickster, glimpse
    // Kitchen
    case flavour, saver, scholar, luck, charm

    public static let mostRanks = 3

    public var branch: SkillBranch {
        switch self {
        case .quick, .steady, .strong, .nimble, .spare: .hands
        case .focus, .patience, .stagger, .trickster, .glimpse: .eyes
        case .flavour, .saver, .scholar, .luck, .charm: .kitchen
        }
    }

    func apply(_ rank: Int, to kit: inout Kit) {
        let rank = Double(rank)
        switch self {
        case .quick: kit.fallTime *= 1 - 0.02 * rank
        case .steady: kit.aim += 0.03 * rank
        case .strong: kit.strength += 0.15 * rank
        case .nimble: kit.recoverTime *= 1 - 0.04 * rank
        case .spare: kit.extraChops += Int(rank)
        case .focus: kit.perfect += 0.01 * rank
        case .patience: kit.patience += 0.7 * rank
        case .stagger: kit.stagger += 0.03 * rank
        case .trickster: kit.feints += Int(rank)
        case .glimpse: kit.glimpse = rank / 3
        case .flavour: kit.bonus += 0.04 * rank
        case .luck: kit.luck += 0.02 * rank
        case .charm: kit.charm += 0.02 * rank
        case .saver, .scholar: break
        }
    }
}

/// What the cook has learned and owns.
public struct Cook: Codable, Equatable, Sendable {
    public static let mostLevel = 30

    public private(set) var xp = 0
    /// Fish scales, the only money. They come from playing and nowhere else.
    public private(set) var scales = 0
    public private(set) var upgrades: [KnifeStyle: Int] = [:]
    public private(set) var skills: [Skill: Int] = [:]
    /// Knives opened before cook levels existed.
    public private(set) var gifts: Set<KnifeStyle> = []

    public init() {}

    enum CodingKeys: CodingKey { case xp, scales, upgrades, skills, gifts }

    /// Reads each part on its own, and puts every number back in its limits.
    public init(from decoder: Decoder) throws {
        let file = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, or standard: Value) -> Value {
            (try? file.decode(Value.self, forKey: key)) ?? standard
        }
        xp = min(max(0, read(.xp, or: 0)), 1_000_000)
        scales = min(max(0, read(.scales, or: 0)), 1_000_000)
        gifts = Set(read(.gifts, or: [String]()).compactMap(KnifeStyle.init))
        for (name, count) in read(.upgrades, or: [String: Int]()) {
            if let knife = KnifeStyle(rawValue: name), count > 0 { upgrades[knife] = min(count, KnifeStyle.mostUpgrades) }
        }
        // Never more ranks than points: a strange file loses the extra ones.
        var points = level - 1
        for (name, rank) in read(.skills, or: [String: Int]()).sorted(by: { $0.key < $1.key }) {
            guard let skill = Skill(rawValue: name) else { continue }
            let fair = min(max(0, rank), Skill.mostRanks, points)
            if fair > 0 { skills[skill] = fair }
            points -= fair
        }
    }

    public func encode(to encoder: Encoder) throws {
        var file = encoder.container(keyedBy: CodingKeys.self)
        try file.encode(xp, forKey: .xp)
        try file.encode(scales, forKey: .scales)
        try file.encode(Dictionary(uniqueKeysWithValues: upgrades.map { ($0.rawValue, $1) }), forKey: .upgrades)
        try file.encode(Dictionary(uniqueKeysWithValues: skills.map { ($0.rawValue, $1) }), forKey: .skills)
        try file.encode(gifts.map(\.rawValue).sorted(), forKey: .gifts)
    }

    // MARK: Levels

    /// All the XP a level needs from the start.
    public static func xp(for level: Int) -> Int {
        let steps = min(max(level, 1), mostLevel) - 1
        return steps * 60 + 10 * steps * (steps + 1)
    }

    public var level: Int { (1...Self.mostLevel).last { Self.xp(for: $0) <= xp } ?? 1 }

    /// 0 to 1 on the way to the next level.
    public var towardsNext: Double {
        guard level < Self.mostLevel else { return 1 }
        let start = Self.xp(for: level)
        return Double(xp - start) / Double(Self.xp(for: level + 1) - start)
    }

    mutating func learn(_ amount: Int) { xp += max(0, amount) }
    mutating func earn(_ amount: Int) { scales += max(0, amount) }
    mutating func gift(_ knife: KnifeStyle) { gifts.insert(knife) }

    // MARK: Skills

    public var pointsLeft: Int { level - 1 - skills.values.reduce(0, +) }

    public func rank(_ skill: Skill) -> Int { skills[skill] ?? 0 }

    public func canTrain(_ skill: Skill) -> Bool { pointsLeft > 0 && rank(skill) < Skill.mostRanks }

    @discardableResult
    public mutating func train(_ skill: Skill) -> Bool {
        guard canTrain(skill) else { return false }
        skills[skill, default: 0] += 1
        return true
    }

    /// Free, at any time.
    public mutating func forgetSkills() { skills = [:] }

    // MARK: Knives

    public func owns(_ knife: KnifeStyle) -> Bool { level >= knife.cookLevel || gifts.contains(knife) }

    public func upgrades(of knife: KnifeStyle) -> Int { upgrades[knife] ?? 0 }

    /// Nil when there is nothing left to improve.
    public func price(of knife: KnifeStyle) -> Int? {
        let count = upgrades(of: knife)
        guard count < KnifeStyle.mostUpgrades else { return nil }
        let full = Double(KnifeStyle.prices[count])
        return Int((full * (1 - 0.06 * Double(rank(.saver)))).rounded())
    }

    public func canUpgrade(_ knife: KnifeStyle) -> Bool {
        guard owns(knife), let price = price(of: knife) else { return false }
        return scales >= price
    }

    @discardableResult
    public mutating func upgrade(_ knife: KnifeStyle) -> Bool {
        guard canUpgrade(knife), let price = price(of: knife) else { return false }
        scales -= price
        upgrades[knife, default: 0] += 1
        return true
    }

    /// The numbers the rules use for this cook with this knife.
    public func kit(with knife: KnifeStyle) -> Kit {
        var kit = knife.kit(upgrades: upgrades(of: knife))
        for (skill, rank) in skills { skill.apply(rank, to: &kit) }
        return kit
    }
}

/// A dish from a cut fish and what was chopped with it.
public struct Dish: Hashable, Codable, Sendable {
    public enum Flavour: String, CaseIterable, Codable, Sendable {
        case plain, hot, sour, fresh, rich
        /// Only for some fish, see `Dish.special`.
        case crisp, noodle
    }

    public var kind: FishKind
    public var flavour: Flavour

    public init(kind: FishKind, flavour: Flavour) {
        self.kind = kind
        self.flavour = flavour
    }

    public var id: String { "\(kind.rawValue)-\(flavour.rawValue)" }

    public init?(id: String) {
        let parts = id.split(separator: "-").map(String.init)
        guard parts.count == 2, let kind = FishKind(rawValue: parts[0]), let flavour = Flavour(rawValue: parts[1])
        else { return nil }
        self.init(kind: kind, flavour: flavour)
    }

    /// Only fish that meet the food for it: the album has no page that cannot be filled.
    static let special = [
        Dish(kind: .ro, flavour: .crisp), Dish(kind: .loc, flavour: .crisp), Dish(kind: .chep, flavour: .crisp),
        Dish(kind: .tre, flavour: .noodle), Dish(kind: .chep, flavour: .noodle), Dish(kind: .ho, flavour: .noodle),
    ]
    public static let all = FishKind.allCases.flatMap { kind in
        Flavour.allCases.map { Dish(kind: kind, flavour: $0) }.filter { ![.crisp, .noodle].contains($0.flavour) || special.contains($0) }
    }

    /// The last fish of the level, with the taste of what was chopped most.
    public static func cooked(from kind: FishKind, with toppings: [ToppingKind: Int]) -> Dish {
        var tastes: [Flavour: Int] = [:]
        for (topping, count) in toppings {
            if let taste = topping.traits.flavour { tastes[taste, default: 0] += count }
        }
        let best = Flavour.allCases.filter { tastes[$0] != nil && all.contains(Dish(kind: kind, flavour: $0)) }.max { tastes[$0]! < tastes[$1]! }
        return Dish(kind: kind, flavour: best ?? .plain)
    }
}
