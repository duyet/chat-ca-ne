import Foundation

/// What may lie on the board beside the fish. The player chooses to chop it,
/// for its effect, a few points and the dish. A miss never touches it.
public enum ToppingKind: String, CaseIterable, Codable, Sendable {
    /// Fish go wild, points double.
    case chilli
    /// Squirts: a blurred spot.
    case lime
    /// Fish slow down.
    case ice
    /// Tears at the edge of the screen.
    case onion
    /// The one to leave alone: a jar that spills, and then slides go far.
    case sauce
    /// One more step of combo.
    case herbs
    /// Fish close to it sneeze and stay dizzy longer.
    case pepper
    /// Blocks the blade and stops a sliding fish. A heavy chop breaks it.
    case bowl
    /// The same as a bowl, long and thin.
    case chopsticks
    /// Rare, and gone soon.
    case golden
    /// Only tasty.
    case tomato

    // Only tasty, each in its own way.
    /// Rolls away from a blade beside it, and so do its slices.
    case cucumber
    /// Hard: one plain chop only gets stuck in it.
    case carrot
    /// Hard too, and every further slice pays.
    case lotus
    /// Slimy: slides go far, but a fish needs longer to get up.
    case okra
    /// The stem of elephant ear, a sponge: it soaks up every mess.
    case taro
    /// A sliding fish mashes it.
    case tofu
    /// Its scent shows where fish will land.
    case lemongrass
    /// Fish keep away from the smell.
    case garlic
    /// A few tears and a step of combo.
    case shallot
    /// The other one to leave alone.
    case egg
    /// Gives a chop back.
    case mushroom
    /// Still alive: it jumps when a blade lands beside it.
    case shrimp
    /// A fish that lands in them is tangled up.
    case noodles
    /// Spiky. A heavy chop opens it, and a fish comes to lick.
    case pineapple
    /// Takes two heavy chops. The cold water slows the fish.
    case coconut

    /// How it takes a blade.
    enum Grip: Sendable {
        case soft
        /// The first plain chop gets stuck, the second goes through.
        case firm
        /// Stops the blade, and a sliding fish. Only a heavy chop breaks it.
        case solid
    }

    struct Traits: Sendable {
        var halfWidth = 34.0
        var halfHeight = 30.0
        /// Points for chopping it.
        var points = 20
        /// Seconds an effect lasts.
        var lasts = 0.0
        var grip = Grip.soft
        var flavour: Dish.Flavour?
        /// 1 is a slice that lies flat. Less rolls further.
        var drag = 1.0
    }

    var traits: Traits {
        switch self {
        case .chilli: .init(points: 30, lasts: 5, flavour: .hot)
        case .lime: .init(lasts: 3, flavour: .sour)
        case .ice: .init(lasts: 4.5, flavour: .sour)
        case .onion: .init(lasts: 4, flavour: .fresh)
        case .sauce: .init(halfWidth: 30, halfHeight: 44, points: 0, lasts: 7, flavour: .rich)
        case .herbs: .init(points: 30, flavour: .fresh)
        case .pepper: .init(flavour: .hot)
        case .bowl: .init(halfWidth: 62, halfHeight: 46, points: 0, grip: .solid)
        case .chopsticks: .init(halfWidth: 85, halfHeight: 16, points: 0, grip: .solid)
        case .golden: .init(halfWidth: 26, halfHeight: 26, points: 150, flavour: .rich)
        case .tomato: .init(halfWidth: 38, halfHeight: 36, flavour: .sour)
        case .cucumber: .init(halfWidth: 74, halfHeight: 20, points: 30, flavour: .crisp, drag: 0.4)
        case .carrot: .init(halfWidth: 66, halfHeight: 20, points: 40, grip: .firm, flavour: .crisp, drag: 0.6)
        case .lotus: .init(halfWidth: 60, halfHeight: 27, points: 30, grip: .firm, flavour: .crisp)
        case .okra: .init(halfWidth: 48, halfHeight: 16, lasts: 5, flavour: .rich)
        case .taro: .init(halfWidth: 78, halfHeight: 18, flavour: .sour)
        case .tofu: .init(halfWidth: 44, halfHeight: 34, points: 50, flavour: .rich)
        case .lemongrass: .init(halfWidth: 86, halfHeight: 13, lasts: 7, grip: .firm, flavour: .hot)
        case .garlic: .init(halfWidth: 30, halfHeight: 30, flavour: .hot)
        case .shallot: .init(halfWidth: 26, halfHeight: 26, points: 40, lasts: 1.6, flavour: .fresh)
        case .egg: .init(halfWidth: 32, halfHeight: 25, points: 0, lasts: 3.5, flavour: .rich)
        case .mushroom: .init(halfWidth: 36, halfHeight: 32, flavour: .rich)
        case .shrimp: .init(halfWidth: 38, halfHeight: 26, points: 70, flavour: .rich)
        case .noodles: .init(halfWidth: 56, halfHeight: 34, flavour: .noodle)
        case .pineapple: .init(halfWidth: 64, halfHeight: 44, points: 60, grip: .solid, flavour: .sour)
        case .coconut: .init(halfWidth: 52, halfHeight: 50, points: 60, lasts: 6, grip: .solid, flavour: .rich)
        }
    }

    public var halfWidth: Double { traits.halfWidth }
    public var halfHeight: Double { traits.halfHeight }
    public var lasts: Double { traits.lasts }
    public var isSolid: Bool { traits.grip == .solid }

    /// Better left alone. The picture carries a warning.
    public var isTrap: Bool { self == .sauce || self == .egg }

    /// Something to eat, that falls into pieces which stay on the board.
    public var makesPieces: Bool {
        switch self {
        case .bowl, .chopsticks, .sauce, .egg, .golden: false
        default: true
        }
    }

    /// Big enough for a fish to hide behind.
    var isShelter: Bool { isSolid && self != .chopsticks }

    /// The edge of the picture around its centre.
    var outline: [Vec] {
        let (w, h) = (halfWidth, halfHeight)
        return (0..<16).map { i in
            let angle = Double(i) / 16 * 2 * .pi
            return Vec(cos(angle) * w, sin(angle) * h)
        }
    }
}

public struct Topping: Identifiable, Equatable, Sendable {
    public let id: Int
    public let kind: ToppingKind
    public internal(set) var position: Vec
    /// Where a moving bowl swings around.
    var home: Vec
    public internal(set) var age = 0.0
    /// A chop is in it already: the next one goes through.
    public internal(set) var isNotched = false
    /// It rolls or jumps.
    public internal(set) var velocity = Vec.zero

    /// Seconds a golden scale stays.
    static let goldenStay = 5.0
    static let most = 3

    /// Points for toppings stop after this many, or waiting would pay.
    static let mostPaid = 12
    /// Chops that mushrooms give back in one game, at most.
    static let mostGiven = 2

    init(id: Int, kind: ToppingKind, position: Vec, home: Vec) {
        self.id = id
        self.kind = kind
        self.position = position
        self.home = home
    }

    func isTouched(by chop: Chop) -> Bool { Shape.isCut(kind.outline, at: position, by: chop) }

    /// Rolls on and slows down. It stays on the board.
    mutating func roll(_ dt: Double) {
        guard velocity != .zero else { return }
        position = Vec(
            (kind.halfWidth...(Board.width - kind.halfWidth)).clamp(position.x + velocity.x * dt),
            (kind.halfHeight...(Board.height - kind.halfHeight)).clamp(position.y + velocity.y * dt))
        let speed = velocity.length
        let slower = speed - 900 * dt
        velocity = slower > 0 ? velocity * (slower / speed) : .zero
    }
}

/// Cutting convex shapes with a straight blade.
enum Shape {
    static func area(_ points: [Vec]) -> Double {
        var sum = 0.0
        for i in points.indices { sum += points[i].cross(points[(i + 1) % points.count]) }
        return abs(sum) / 2
    }

    /// Whether the blade itself, not its longer line, goes through the shape.
    static func isCut(_ outline: [Vec], at place: Vec, by chop: Chop) -> Bool {
        let (a, b) = chop.ends
        let (from, way) = (a - place, b - a)
        // Clips the blade by each edge. The outline runs counter-clockwise.
        var (enter, leave) = (0.0, 1.0)
        for i in outline.indices {
            let edge = outline[(i + 1) % outline.count] - outline[i]
            let depth = edge.cross(from - outline[i])
            let slope = edge.cross(way)
            if abs(slope) < 1e-12 {
                if depth < 0 { return false }
            } else if slope > 0 {
                enter = max(enter, -depth / slope)
            } else {
                leave = min(leave, -depth / slope)
            }
        }
        return enter < leave
    }

    /// Both halves of a shape on either side of the blade's line, and the new
    /// face. Nothing is lost: the areas add up.
    static func split(_ outline: [Vec], at place: Vec, by chop: Chop) -> (left: [Vec], right: [Vec], face: (Vec, Vec))? {
        let way = chop.direction
        let origin = chop.point - place
        var (left, right, face): ([Vec], [Vec], [Vec]) = ([], [], [])
        /// A corner on the blade counts as on it, or the pieces get edges of no length.
        func side(_ point: Vec) -> Double {
            let side = way.cross(point - origin)
            return abs(side) < 1e-6 ? 0 : side
        }
        for i in outline.indices {
            let (a, b) = (outline[i], outline[(i + 1) % outline.count])
            let (sideA, sideB) = (side(a), side(b))
            if sideA >= 0 { left.append(a) }
            if sideA <= 0 { right.append(a) }
            if sideA * sideB < 0 {
                let crossing = a + (b - a) * (sideA / (sideA - sideB))
                left.append(crossing)
                right.append(crossing)
                face.append(crossing)
            } else if sideA == 0 {
                face.append(a)
            }
        }
        guard left.count > 2, right.count > 2, face.count >= 2 else { return nil }
        return (left, right, (face[0], face[1]))
    }
}

/// Seconds left of what toppings did to the board.
public struct Effects: Equatable, Sendable {
    public internal(set) var wild = 0.0
    public internal(set) var cold = 0.0
    public internal(set) var spill = 0.0
    public internal(set) var tears = 0.0
    public internal(set) var juice = 0.0
    public internal(set) var slime = 0.0
    public internal(set) var scent = 0.0
    /// The cook wiped the board.
    public internal(set) var dry = 0.0
    /// Where the lime squirted.
    public internal(set) var juiceSpot = Vec.zero

    mutating func pass(_ dt: Double) {
        wild = max(0, wild - dt)
        cold = max(0, cold - dt)
        spill = max(0, spill - dt)
        tears = max(0, tears - dt)
        juice = max(0, juice - dt)
        slime = max(0, slime - dt)
        scent = max(0, scent - dt)
        dry = max(0, dry - dt)
    }

    /// A sponge soaks up what lies on the board and hangs in the air.
    mutating func soak() { (spill, juice, tears, slime) = (0, 0, 0, 0) }

    var isSlippery: Bool { spill > 0 || slime > 0 }

    var speed: Double { (wild > 0 ? 1.22 : 1) * (cold > 0 ? 0.72 : 1) }
}
