/// A strange guest in a normal level: a known fish that looks different.
public enum Guise: String, CaseIterable, Codable, Sendable {
    /// A perch of pure gold.
    case golden
    /// The ghost of a catfish that nobody ever caught.
    case ghost
    /// A carp with pearls for scales.
    case pearl
    /// A snakehead with sunglasses.
    case punk

    public var kind: FishKind {
        switch self {
        case .golden: .ro
        case .ghost: .tre
        case .pearl: .chep
        case .punk: .loc
        }
    }

    /// The secret of catching it.
    public var secret: Secret {
        switch self {
        case .golden: .golden
        case .ghost: .ghost
        case .pearl: .pearl
        case .punk: .punk
        }
    }
}

/// Things nobody tells the player about. None is needed to finish the game,
/// and none depends on luck, money or the date. docs/secrets.md says how each
/// one is found.
public enum Secret: String, CaseIterable, Codable, Sendable {
    // Guests
    case golden, ghost, pearl, punk
    // Endings
    case mercy, bossMercy
    // Hidden levels
    case midnight, feast
    // The dried-fish knife
    case driedFish
    // Recipes
    case hotSour, dipping
    // Odd behaviour
    case salad, lumberjack, lastChop, flawless, lightning, showman, spiller, lefty, monk, comeback
    // Things to poke
    case duck, bottle, tickle, knock

    /// How many others open the midnight kitchen.
    public static let forMidnight = 8
    public static let xp = 40
    public static let scales = 8

    /// What a finished try reveals. `losses` is the row of losses before it.
    static func found(in run: Outcome, losses: Int) -> [Secret] {
        var found: [Secret] = []
        if let guise = run.caught { found.append(guise.secret) }
        if (run.chopped[.sauce] ?? 0) >= 3 { found.append(.spiller) }
        guard run.isWon else { return found }
        guard !run.isSpared else { return found + [run.level == Level.all.count ? .bossMercy : .mercy] }
        func has(_ kinds: ToppingKind...) -> Bool { kinds.allSatisfy { run.chopped[$0] != nil } }
        // The first levels are for learning, and stay quiet.
        guard run.level >= 3 else { return found }
        let vegetables = run.chopped.filter { !$0.key.isTrap && $0.key != .golden }.values.reduce(0, +)
        let tests: [(Secret, Bool)] = [
            (.hotSour, has(.tomato, .lime, .chilli)),
            (.dipping, has(.sauce, .onion, .herbs)),
            (.salad, vegetables >= 6),
            (.lumberjack, run.worstStreak >= 8),
            (.lastChop, run.chopsLeft == 0),
            (.flawless, run.level >= 10 && run.record.misses == 0),
            (.lightning, run.level >= 9 && run.record.time < 9),
            (.showman, run.techniques.count >= 5),
            (.lefty, run.isLeftOnly),
            (.monk, run.firstChop >= 30),
            (.comeback, losses >= 10),
            (.driedFish, run.eaten >= 3),
            (.feast, run.isHard && run.level == Level.all.count),
        ]
        return found + tests.filter(\.1).map(\.0)
    }
}

extension Level {
    /// Not on the map until they are found.
    public static let hidden: [Level] = [
        // Everything is dark but for the light around the knife.
        Level(101, .home, "t r t r t2 r t r2 t") {
            $0.atOnce = 2
            $0.aimHelp = 0.95
            $0.window = 0.44
            $0.smart = 0.7
            $0.bluff = 0.15
            $0.moves = [.chain, .dart, .dive]
            $0.toppings = [.tomato, .herbs, .mushroom]
            $0.isDark = true
            $0.order = .cut(.mushroom, 2)
            $0.scoreGoal = 2600
            $0.chopLimit = 19
            $0.hardLimit = 15
        },
        // Two champions who cannot stand each other.
        Level(102, .restaurant, "h4 h4 r l r") {
            $0.atOnce = 2
            $0.aimHelp = 0.95
            $0.window = 0.44
            $0.bluff = 0.15
            $0.smart = 0.9
            $0.moves = [.dive, .dart, .vault, .skid, .chain]
            $0.toppings = [.pineapple, .chilli, .ice, .herbs]
            $0.order = .cut(.pineapple, 1)
            $0.scoreGoal = 3200
            $0.chopLimit = 19
            $0.hardLimit = 16
        },
    ]

    public static func find(_ id: Int) -> Level? { (all + hidden).first { $0.id == id } }

    /// The secret that puts a hidden level on the map.
    public var secret: Secret? {
        switch id {
        case 101: .midnight
        case 102: .feast
        default: nil
        }
    }
}
