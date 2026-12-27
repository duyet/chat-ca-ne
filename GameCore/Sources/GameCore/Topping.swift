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

    public var isSolid: Bool { self == .bowl || self == .chopsticks }

    /// Better left alone. The picture carries a warning.
    public var isTrap: Bool { self == .sauce }

    /// Falls into pieces that stay on the board. A jar and a lost scale do not.
    public var makesPieces: Bool { !isSolid && self != .sauce && self != .golden }

    /// The edge of the picture around its centre.
    var outline: [Vec] {
        (0..<16).map { i in
            let angle = Double(i) / 16 * 2 * .pi
            return Vec(cos(angle) * halfWidth, sin(angle) * halfHeight)
        }
    }

    public var halfWidth: Double {
        switch self {
        case .bowl: 62
        case .chopsticks: 85
        case .sauce: 30
        case .golden: 26
        case .tomato: 38
        default: 34
        }
    }

    public var halfHeight: Double {
        switch self {
        case .bowl: 46
        case .chopsticks: 16
        case .sauce: 44
        case .golden: 26
        case .tomato: 36
        default: 30
        }
    }

    /// Points for chopping it.
    var points: Int {
        switch self {
        case .golden: 150
        case .herbs, .chilli: 30
        case .lime, .ice, .onion, .pepper, .tomato: 20
        case .sauce, .bowl, .chopsticks: 0
        }
    }

    /// Seconds an effect lasts.
    public var lasts: Double {
        switch self {
        case .chilli: 5
        case .lime: 3
        case .ice: 4.5
        case .onion: 4
        case .sauce: 7
        default: 0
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

    /// Seconds a golden scale stays.
    static let goldenStay = 5.0
    static let most = 3

    /// Points for toppings stop after this many, or waiting would pay.
    static let mostPaid = 12

    func isTouched(by chop: Chop) -> Bool { Shape.isCut(kind.outline, at: position, by: chop) }
}

/// A part of a chopped topping. It can be chopped again.
public struct Piece: Identifiable, Equatable, Sendable {
    public let id: Int
    public let kind: ToppingKind
    /// Its edge, measured from the centre of the whole topping.
    public let outline: [Vec]
    /// The side where the last blade went through: two of the outline's points.
    public let face: (Vec, Vec)
    /// Where the centre of the whole topping would be.
    public internal(set) var position: Vec

    /// More pieces than this and the oldest is swept away.
    static let most = 24
    /// Smaller than this share of the whole, it is a crumb and stays as it is.
    static let crumb = 0.06

    public static func == (a: Piece, b: Piece) -> Bool { a.id == b.id && a.position == b.position }

    /// The middle of the piece on the board.
    public var middle: Vec { position + outline.reduce(.zero, +) * (1 / Double(outline.count)) }
    public var area: Double { Shape.area(outline) }
    /// 1 is the whole topping.
    public var share: Double { area / Shape.area(kind.outline) }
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
    /// Where the lime squirted.
    public internal(set) var juiceSpot = Vec.zero

    mutating func pass(_ dt: Double) {
        wild = max(0, wild - dt)
        cold = max(0, cold - dt)
        spill = max(0, spill - dt)
        tears = max(0, tears - dt)
        juice = max(0, juice - dt)
    }

    var speed: Double { (wild > 0 ? 1.22 : 1) * (cold > 0 ? 0.72 : 1) }
}
