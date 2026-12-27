public struct Level: Identifiable, Sendable {
    public struct Spawn: Sendable {
        public let kind: FishKind
        public let position: Vec
    }

    public let id: Int
    public let title: String
    public let hint: String
    public let fish: [Spawn]
    /// Slides go further.
    public let oily: Bool
    /// Steam drifts over the board. It only hides things.
    public let steamy: Bool
    /// How fast the fish move. 1 is normal.
    public let speed: Double
    /// Seconds a fish stays dizzy after it lands, before any miss.
    public let window: Double

    static let windowGrowth = 0.025
    static let windowCap = 0.80

    /// The dizzy window grows a little with each miss, up to a cap.
    public func dizzyWindow(misses: Int) -> Double {
        min(Level.windowCap, window + Level.windowGrowth * Double(misses))
    }

    /// One fish for the menu picture. Nobody plays this.
    public init(menuFish kind: FishKind, at position: Vec) {
        self.init(id: 0, title: "", hint: "", fish: [.init(kind: kind, position: position)])
    }

    init(
        id: Int, title: String, hint: String, fish: [Spawn], oily: Bool = false, steamy: Bool = false,
        speed: Double = 1, window: Double = 0.40
    ) {
        self.id = id
        self.title = title
        self.hint = hint
        self.fish = fish
        self.oily = oily
        self.steamy = steamy
        self.speed = speed
        self.window = window
    }

    public static let all: [Level] = [
        Level(
            id: 1, title: "Cá rô tập nhảy",
            hint: "Nhát đầu cá luôn né. Chờ cá đáp xuống choáng váng rồi chặt vào giữa thân!",
            fish: [.init(kind: .ro, position: Vec(500, 230))], window: 0.50),
        Level(
            id: 2, title: "Cá rô nhanh chân",
            hint: "Cá rô luôn nhảy ra xa lưỡi dao.",
            fish: [.init(kind: .ro, position: Vec(650, 180))], speed: 1.15, window: 0.40),
        Level(
            id: 3, title: "Cá lóc trượt dài",
            hint: "Đầu cá lóc chỉ hướng nào, nó trượt hướng đó.",
            fish: [.init(kind: .loc, position: Vec(300, 230))], window: 0.44),
        Level(
            id: 4, title: "Thớt đổ dầu",
            hint: "Thớt dính dầu, cá trượt xa hơn nhiều.",
            fish: [.init(kind: .loc, position: Vec(700, 260))], oily: true, speed: 1.05, window: 0.40),
        Level(
            id: 5, title: "Cá trê nhảy đôi",
            hint: "Cá trê nhảy ra rồi nhảy về chỗ cũ.",
            fish: [.init(kind: .tre, position: Vec(420, 200))], window: 0.42),
        Level(
            id: 6, title: "Bếp mù hơi nước",
            hint: "Nhìn cái bóng của cá qua làn hơi nước.",
            fish: [.init(kind: .tre, position: Vec(560, 270))], steamy: true, speed: 1.1, window: 0.40),
        Level(
            id: 7, title: "Cá chép bật cao",
            hint: "Cá chép rơi xuống đúng chỗ cũ. Đừng vội!",
            fish: [.init(kind: .chep, position: Vec(500, 230))], window: 0.38),
        Level(
            id: 8, title: "Cá chép ướp dầu",
            hint: "Cá chép nhảy nhanh hơn. Canh đúng lúc nó đáp.",
            fish: [.init(kind: .chep, position: Vec(360, 210))], oily: true, speed: 1.15, window: 0.34),
        Level(
            id: 9, title: "Hai đứa hợp sức",
            hint: "Cá rô và cá lóc cùng lên thớt. Chặt từng đứa một!",
            fish: [
                .init(kind: .ro, position: Vec(320, 330)),
                .init(kind: .loc, position: Vec(660, 120)),
            ], speed: 1.1, window: 0.40),
        Level(
            id: 10, title: "Trùm cá hô",
            hint: "Cá hô biết đủ mọi chiêu. Phải chặt trúng ba nhát!",
            fish: [.init(kind: .ho, position: Vec(500, 230))], window: 0.42),
    ]
}
