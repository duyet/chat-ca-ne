/// Where the cutting board is. Four levels each.
public enum Setting: String, CaseIterable, Sendable {
    /// A home kitchen in the morning.
    case home
    /// A boat at the floating market.
    case river
    /// A street-food stall at night.
    case stall
    /// A kitchen at Tết.
    case tet
    case restaurant
}

/// The names and hints are in Strings/, under "level.<id>".
public struct Level: Identifiable, Sendable {
    public struct Spawn: Sendable {
        public let kind: FishKind
        public let hits: Int

        init(_ kind: FishKind, hits: Int = 1) {
            self.kind = kind
            self.hits = hits
        }
    }

    public let id: Int
    public let setting: Setting
    /// All fish of the level, in the order they come.
    public let fish: [Spawn]
    /// How many are on the board together.
    public var atOnce = 1
    /// Seconds a fish stays dizzy after it lands, before any help.
    public var window = 0.5
    /// Makes the middle line easier to hit. 1 is normal.
    public var aimHelp = 1.0
    /// How clever the fish are, from 0 to 1.
    public var smart = 0.0
    /// The moves open to the fish beside each one's own.
    public var moves: Set<DodgeStyle> = []
    /// How often a fish starts with a wrong tell.
    public var bluff = 0.0
    /// How often a fish plays dizzy.
    public var lure = 0.0
    public var toppings: [ToppingKind] = []
    /// Bowls slide to and fro.
    public var movingBowl = false
    /// Slides go further.
    public var oily = false
    /// Only the light around the knife shows the board. It hides things too.
    public var isDark = false
    /// Steam drifts over the board. It only hides things.
    public var steamy = false
    /// How fast the fish move. 1 is normal.
    public var speed = 1.0
    /// The technique this level shows.
    public var teaches: Technique?
    /// Never ends: the practice board.
    public var isPractice = false
    /// What only comes in hard mode.
    public var hardToppings: [ToppingKind] = []
    /// The tricks that may come here, and the one that comes here first.
    public var tricks: [Trick] = []
    var debut: Trick?
    /// What some fish do for the others, by their place in the row.
    public var roles: [Int: Role] = [:]
    /// What the customer wants, for the second star.
    public var order = Order.misses(0)
    /// Points for the third star.
    public var scoreGoal = 0
    /// Chops allowed. 0 is no limit: the first two levels only teach.
    public var chopLimit = 0
    /// Chops allowed in hard mode.
    public var hardLimit = 0

    /// This level with one trick that comes for sure, for pictures and tests.
    public func only(_ trick: Trick) -> Level {
        var level = self
        level.tricks = [trick]
        level.debut = trick
        return level
    }

    public var totalHits: Int { fish.reduce(0) { $0 + $1.hits } }

    /// After this many misses without a hit, the window grows step by step.
    static let missesBeforeHelp = 4
    static let helpStep = 0.02
    static let mostHelp = 0.16
    /// Hard mode: the windows are shorter and never grow.
    static let hardWindow = 0.8
    /// The quiet help a player may take after many losses.
    static let assistWindow = 0.10
    static let assistChops = 1.4
    /// Losses in a row on one level before that help is offered.
    public static let lossesBeforeAssist = 8

    /// `streak` is the number of misses since the last hit.
    public func dizzyWindow(streak: Int, isHard: Bool = false) -> Double {
        if isHard { return window * Level.hardWindow }
        return window + min(Level.mostHelp, Level.helpStep * Double(max(0, streak - Level.missesBeforeHelp + 1)))
    }

    /// What a run earned: winning, the customer's order, and points.
    public func stars(score: Int, isServed: Bool) -> [Bool] { [true, isServed, score >= scoreGoal] }

    public func tolerance(for kind: FishKind) -> Double { kind.middleTolerance * aimHelp }

    /// `fish` is a line such as "r l2": a cá rô, then a cá lóc that takes two hits.
    init(_ id: Int, _ setting: Setting, _ fish: String, _ change: (inout Level) -> Void = { _ in }) {
        let kinds: [Character: FishKind] = ["r": .ro, "l": .loc, "t": .tre, "c": .chep, "h": .ho]
        self.init(
            id, setting,
            fish.split(separator: " ").map { Spawn(kinds[$0.first!]!, hits: Int($0.dropFirst()) ?? 1) }, change)
    }

    init(_ id: Int, _ setting: Setting, _ fish: [Spawn], _ change: (inout Level) -> Void = { _ in }) {
        self.id = id
        self.setting = setting
        self.fish = fish
        change(&self)
    }

    /// A board to try a technique on. Fish keep coming and nothing is counted.
    public static func practice(_ technique: Technique) -> Level {
        let kind: FishKind =
            switch technique {
            case .double: .tre
            case .feint: .loc
            case .angled: .chep
            default: .ro
            }
        return Level(0, .home, Array(repeating: Spawn(kind, hits: technique == .heavy ? 2 : 1), count: 200)) {
            $0.window = 0.75
            $0.aimHelp = 1.2
            $0.isPractice = true
            $0.teaches = technique
            $0.atOnce = technique == .slice ? 3 : 1
            if technique == .angled {
                $0.moves = [.spin, .roll]
                $0.smart = 0.6
            }
            if technique == .heavy { $0.toppings = [.bowl] }
            if technique == .slice { $0.toppings = [.tomato, .herbs] }
        }
    }

    public static let all: [Level] = [
        // Home: how to chop. Cá rô.
        Level(1, .home, "r r") {
            $0.window = 0.90
            $0.aimHelp = 1.5
        },
        Level(2, .home, "r r r") {
            $0.window = 0.80
            $0.aimHelp = 1.4
            $0.teaches = .perfect
        },
        Level(3, .home, "r r r r2") {
            $0.window = 0.68
            $0.aimHelp = 1.2
            $0.smart = 0.2
            $0.moves = [.dive, .dart]
            $0.toppings = [.tomato, .herbs]
        },
        Level(4, .home, "r r r r r2 r") {
            $0.atOnce = 2
            $0.window = 0.62
            $0.aimHelp = 1.1
            $0.smart = 0.3
            $0.moves = [.dive, .dart, .vault]
            $0.toppings = [.tomato, .herbs, .cucumber]
            $0.hardToppings = [.shallot]
        },
        // River: cá lóc slides.
        Level(5, .river, "l l l l") {
            $0.window = 0.62
            $0.aimHelp = 1.25
            $0.smart = 0.3
            $0.moves = [.dive]
            $0.teaches = .feint
            $0.tricks = [.parry]
            $0.debut = .parry
        },
        Level(6, .river, "l l l2 l l") {
            $0.window = 0.58
            $0.aimHelp = 1.15
            $0.smart = 0.35
            $0.moves = [.dive, .skid]
            $0.oily = true
            $0.toppings = [.tomato, .herbs, .sauce]
        },
        Level(7, .river, "l l2 l l2 l") {
            $0.window = 0.56
            $0.aimHelp = 1.1
            $0.smart = 0.4
            $0.moves = [.skid, .hide]
            $0.toppings = [.tomato, .bowl]
            $0.hardToppings = [.okra]
            $0.teaches = .heavy
        },
        Level(8, .river, "l r l2 r l r l2 r") {
            $0.atOnce = 2
            $0.window = 0.54
            $0.aimHelp = 1.1
            $0.smart = 0.45
            $0.moves = [.skid, .hide, .bounce, .dive]
            $0.toppings = [.cucumber, .bowl, .sauce, .taro]
            $0.roles = [2: .lookout]
            $0.tricks = [.umbrella, .parry]
            $0.debut = .umbrella
        },
        // Stall: cá trê hops twice.
        Level(9, .stall, "t t t t2 t") {
            $0.window = 0.48
            $0.aimHelp = 1.1
            $0.smart = 0.45
            $0.moves = [.chain]
            $0.teaches = .double
            $0.toppings = [.noodles]
        },
        Level(10, .stall, "t t t2 t t t2") {
            $0.window = 0.48
            $0.smart = 0.5
            $0.moves = [.chain, .skid]
            $0.steamy = true
            $0.toppings = [.tomato, .pepper, .noodles]
            $0.tricks = [.lid, .umbrella, .whistle]
            $0.debut = .lid
        },
        Level(11, .stall, "t t2 t t t2 t") {
            $0.window = 0.48
            $0.smart = 0.55
            $0.moves = [.chain, .skid, .dart]
            $0.lure = 0.4
            $0.toppings = [.tomato, .chilli, .noodles]
            $0.hardToppings = [.lemongrass]
        },
        Level(12, .stall, "t r t2 r t r2 t r t") {
            $0.atOnce = 2
            $0.window = 0.48
            $0.smart = 0.6
            $0.moves = [.chain, .dart, .dive, .grab]
            $0.lure = 0.15
            $0.toppings = [.tomato, .lime, .pepper, .chilli]
            $0.roles = [1: .coward, 5: .coward]
            $0.tricks = [.decoy, .parry, .phone]
            $0.debut = .decoy
        },
        // Tết: cá chép shows off and lies at a slant.
        Level(13, .tet, "c c c2 c c c") {
            $0.window = 0.48
            $0.smart = 0.55
            $0.moves = [.spin]
            $0.teaches = .angled
            $0.toppings = [.carrot, .tomato]
            $0.tricks = [.boat, .lid]
            $0.debut = .boat
        },
        Level(14, .tet, "c c2 c c c2 c c") {
            $0.window = 0.46
            $0.smart = 0.65
            $0.moves = [.spin, .vault]
            $0.bluff = 0.45
            $0.toppings = [.carrot, .ice]
            $0.hardToppings = [.lotus]
        },
        Level(15, .tet, "c c2 c c2 c c2 c") {
            $0.aimHelp = 0.95
            $0.window = 0.45
            $0.smart = 0.7
            $0.moves = [.spin, .vault, .roll, .dart]
            $0.bluff = 0.2
            $0.toppings = [.tomato, .chopsticks, .ice]
            $0.teaches = .corner
            $0.tricks = [.clamp, .parry, .banner]
            $0.debut = .clamp
        },
        Level(16, .tet, "c l c l2 c l c2 l c") {
            $0.atOnce = 2
            $0.aimHelp = 0.95
            $0.window = 0.44
            $0.smart = 0.75
            $0.moves = [.spin, .roll, .dart, .skid, .hide, .dive]
            $0.bluff = 0.2
            $0.lure = 0.1
            $0.toppings = [.carrot, .bowl, .ice, .shrimp]
            $0.movingBowl = true
            $0.roles = [1: .bully, 4: .lookout]
            $0.tricks = [.thief, .boat, .whistle]
            $0.debut = .thief
        },
        // Restaurant: everybody, and the boss.
        Level(17, .restaurant, "r l r2 l r l2 r l r l") {
            $0.atOnce = 2
            $0.aimHelp = 0.95
            $0.window = 0.43
            $0.smart = 0.8
            $0.moves = [.dive, .dart, .vault, .chain, .bounce, .skid, .roll]
            $0.bluff = 0.2
            $0.lure = 0.1
            $0.toppings = [.cucumber, .onion, .sauce, .herbs]
            $0.hardToppings = [.egg]
            $0.speed = 1.05
            $0.teaches = .slice
            $0.roles = [1: .lookout, 4: .coward]
        },
        Level(18, .restaurant, "c t c t2 c2 t c t c2 t") {
            $0.atOnce = 2
            $0.aimHelp = 0.92
            $0.window = 0.42
            $0.smart = 0.85
            $0.moves = [.spin, .roll, .chain, .vault, .hide, .dart, .grab]
            $0.bluff = 0.2
            $0.lure = 0.2
            $0.toppings = [.shrimp, .bowl, .pepper, .garlic, .noodles]
            $0.speed = 1.05
            $0.roles = [1: .healer, 5: .coward]
            $0.tricks = [.rope, .decoy, .clamp, .phone]
            $0.debut = .rope
        },
        Level(19, .restaurant, "r t l c r t2 l c2 r l t c") {
            $0.atOnce = 3
            $0.aimHelp = 0.92
            $0.window = 0.42
            $0.smart = 0.9
            $0.moves = [.dive, .dart, .vault, .spin, .roll, .chain, .skid, .bounce, .grab]
            $0.bluff = 0.2
            $0.lure = 0.15
            $0.toppings = [.tofu, .chilli, .onion, .garlic, .sauce, .shrimp]
            $0.speed = 1.05
            $0.roles = [1: .lookout, 3: .healer, 6: .bully, 9: .coward]
            $0.tricks = [.parry, .lid, .thief, .rope, .whistle, .banner]
        },
        Level(20, .restaurant, "h6 r r l r t r l") {
            $0.aimHelp = 0.95
            $0.atOnce = 2
            $0.moves = [.dive, .dart, .vault, .skid, .chain]
            $0.window = 0.42
            $0.smart = 0.95
            $0.toppings = [.coconut, .herbs, .chilli, .pepper, .noodles]
            $0.bluff = 0.15
            $0.roles = [1: .healer, 3: .lookout, 5: .bully]
            $0.tricks = [.duel]
            $0.debut = .duel
        },
    ].map { level in
        var level = level
        let goals = goals[level.id - 1]
        level.order = goals.order
        level.scoreGoal = goals.score
        level.chopLimit = goals.chops
        level.hardLimit = goals.hard
        return level
    }

    /// Set from the simulated players in BalanceTests.
    private static let goals: [(order: Order, score: Int, chops: Int, hard: Int)] = [
        (.misses(3), 700, 0, 3), (.slices(5), 1100, 0, 5), (.cut(.herbs, 1), 1800, 18, 6), (.cut(.cucumber, 1), 2900, 11, 9),
        (.chops(7), 1550, 9, 6), (.avoid(.sauce), 2400, 9, 8), (.neat(4), 2200, 10, 8), (.cut(.taro, 1), 3700, 14, 13),
        (.time(20), 2200, 10, 10), (.slices(6), 3200, 13, 12), (.cut(.chilli, 2), 3500, 13, 12), (.avoid(.lime), 5000, 16, 15),
        (.neat(6), 3000, 11, 10), (.chops(11), 3800, 13, 12), (.time(30), 3800, 14, 13), (.cut(.shrimp, 1), 4800, 19, 18),
        (.neat(8), 5100, 21, 19), (.avoid(.garlic), 5200, 22, 20), (.cut(.tofu, 1), 6600, 25, 24), (.time(30), 5700, 21, 18),
    ]
}
