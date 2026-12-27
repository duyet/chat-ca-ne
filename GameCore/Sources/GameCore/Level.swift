/// Where the cutting board is. Two levels each.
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

public struct Level: Identifiable, Sendable {
    public struct Spawn: Sendable {
        public let kind: FishKind
        public let position: Vec
    }

    public let id: Int
    public let title: String
    public let hint: String
    public let setting: Setting
    public let fish: [Spawn]
    /// Slides go further.
    public let oily: Bool
    /// Steam drifts over the board. It only hides things.
    public let steamy: Bool
    /// How fast the fish move. 1 is normal.
    public let speed: Double
    /// Seconds a fish stays dizzy after it lands, before any miss.
    public let window: Double
    /// Makes the middle line easier to hit. 1 is normal.
    public let aimHelp: Double

    static let windowGrowth = 0.025
    static let windowCap = 1.0
    static let missesBeforeHelp = 5
    static let helpBonus = 0.15

    /// The dizzy window grows a little with each miss, and once more when the
    /// player is stuck, up to a cap.
    public func dizzyWindow(misses: Int) -> Double {
        let help = misses >= Level.missesBeforeHelp ? Level.helpBonus : 0
        return min(Level.windowCap, window + Level.windowGrowth * Double(misses) + help)
    }

    /// Misses allowed for the second star. Every hit costs one: the chop that
    /// scares the fish.
    public var missGoal: Int { fish.reduce(0) { $0 + $1.kind.hits } + 2 }

    /// Seconds for the third star.
    public var timeGoal: Double {
        switch id {
        case ...2: 6
        case ...4: 7
        case ...8: 8
        case 9: 12
        default: 16
        }
    }

    /// What a run earned: winning, few misses, and speed.
    public func stars(for record: Record) -> [Bool] {
        [true, record.misses <= missGoal, record.time <= timeGoal]
    }

    public func tolerance(for kind: FishKind) -> Double { kind.middleTolerance * aimHelp }

    init(
        id: Int, title: String, hint: String, setting: Setting, fish: [Spawn], oily: Bool = false, steamy: Bool = false,
        speed: Double = 1, window: Double = 0.40, aimHelp: Double = 1
    ) {
        self.id = id
        self.title = title
        self.hint = hint
        self.setting = setting
        self.fish = fish
        self.oily = oily
        self.steamy = steamy
        self.speed = speed
        self.window = window
        self.aimHelp = aimHelp
    }

    public static let all: [Level] = [
        Level(
            id: 1, title: "Cá rô tập nhảy", hint: "Chờ cá choáng rồi chặt giữa thân!", setting: .home,
            fish: [.init(kind: .ro, position: Vec(500, 230))], window: 0.80, aimHelp: 1.5),
        Level(
            id: 2, title: "Cá rô nhanh chân", hint: "Cá rô luôn nhảy ra xa lưỡi dao.", setting: .home,
            fish: [.init(kind: .ro, position: Vec(650, 180))], window: 0.70, aimHelp: 1.4),
        Level(
            id: 3, title: "Cá lóc trượt dài", hint: "Đầu cá chỉ đâu, nó trượt tới đó.", setting: .river,
            fish: [.init(kind: .loc, position: Vec(300, 230))], window: 0.70, aimHelp: 1.7),
        Level(
            id: 4, title: "Thớt đổ dầu", hint: "Dính dầu, cá trượt xa hơn nhiều.", setting: .river,
            fish: [.init(kind: .loc, position: Vec(700, 260))], oily: true, window: 0.58, aimHelp: 1.3),
        Level(
            id: 5, title: "Cá trê nhảy đôi", hint: "Nó nhảy ra rồi nhảy về chỗ cũ.", setting: .stall,
            fish: [.init(kind: .tre, position: Vec(420, 200))], window: 0.55, aimHelp: 1.2),
        Level(
            id: 6, title: "Quán mù khói", hint: "Nhìn bóng cá qua làn khói.", setting: .stall,
            fish: [.init(kind: .tre, position: Vec(560, 270))], steamy: true, speed: 1.08, window: 0.50,
            aimHelp: 1.1),
        Level(
            id: 7, title: "Cá chép bật cao", hint: "Nó rơi đúng chỗ cũ. Đừng vội!", setting: .tet,
            fish: [.init(kind: .chep, position: Vec(500, 230))], window: 0.47),
        Level(
            id: 8, title: "Cá chép ướp dầu", hint: "Nhanh hơn rồi! Canh lúc nó đáp.", setting: .tet,
            fish: [.init(kind: .chep, position: Vec(360, 210))], oily: true, speed: 1.15, window: 0.42),
        Level(
            id: 9, title: "Hai đứa hợp sức", hint: "Chặt từng đứa một!", setting: .restaurant,
            fish: [
                .init(kind: .ro, position: Vec(320, 330)),
                .init(kind: .loc, position: Vec(660, 120)),
            ], speed: 1.1, window: 0.44),
        Level(
            id: 10, title: "Trùm cá hô", hint: "Đủ mọi chiêu. Chặt trúng ba nhát!", setting: .restaurant,
            fish: [.init(kind: .ho, position: Vec(500, 230))], window: 0.42),
    ]
}
