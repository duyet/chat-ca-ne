import Foundation

/// What a piece was cut from.
public enum Stuff: Hashable, Sendable {
    case topping(ToppingKind)
    /// A fish by its number in the game, and the side its head pointed to.
    case fish(Int, FishKind, heading: Double)

    /// The whole, seen from its centre, counter-clockwise.
    var outline: [Vec] {
        switch self {
        case .topping(let kind): kind.outline
        case .fish(_, let kind, let heading): kind.outline(heading: heading)
        }
    }

    public var fish: Int? { if case .fish(let id, _, _) = self { id } else { nil } }
    public var topping: ToppingKind? { if case .topping(let kind) = self { kind } else { nil } }
}

extension FishKind {
    /// The body without the thin fins. The tail fin hangs on the last point.
    func outline(heading: Double) -> [Vec] {
        let top: [(Double, Double)] = [
            (0.98, 0.20), (0.85, 0.55), (0.60, 0.83), (0.20, 1), (-0.20, 1), (-0.50, 0.74), (-0.80, 0.46), (-1.15, 0.12),
        ]
        let points = top.map { Vec($0 * halfLength, $1 * halfHeight) } + top.reversed().map { Vec($0 * halfLength, -$1 * halfHeight) }
        return heading < 0 ? points.reversed().map { Vec(-$0.x, $0.y) } : points
    }
}

/// A part of something that was chopped: a small rigid body. It slides, turns,
/// bumps into others, and can be chopped again. What the blade cuts follows from
/// where the pieces lie, so all of this is part of the rules and has no luck in it.
public struct Piece: Identifiable, Equatable, Sendable {
    public let id: Int
    public let stuff: Stuff
    /// Its edge, measured from the centre of the whole thing.
    public let outline: [Vec]
    /// Every line a blade cut it along, the newest last.
    public internal(set) var faces: [(Vec, Vec)]
    /// Cuts that did not go all the way through.
    public internal(set) var notches: [(Vec, Vec)] = []
    /// The middle of its weight: measured like the outline, and on the board.
    let core: Vec
    public internal(set) var place: Vec
    /// Turned counter-clockwise, in radians.
    public internal(set) var angle: Double
    var velocity = Vec.zero
    var spin = 0.0
    /// Seconds before it goes to sleep. Then it costs nothing any more.
    var awake = 0.0
    /// It did not move in the last step and touched no other piece, so it only
    /// has to look at those that did.
    var isSettled = false
    public let area: Double
    /// 1 is the whole thing.
    public let share: Double
    /// From the core to the farthest corner.
    let radius: Double

    /// More pieces than this and the oldest is swept away.
    static let most = 40
    /// Smaller than this share of the whole, it is a crumb and stays as it is.
    static let crumb = 0.06
    /// When this share is cut, the rest tears.
    static let tears = 0.7
    /// No blade cuts a slice thinner than this.
    static let sliver = 0.012

    init(id: Int, stuff: Stuff, outline: [Vec], faces: [(Vec, Vec)], position: Vec, angle: Double = 0) {
        self.id = id
        self.stuff = stuff
        self.outline = outline
        self.faces = faces
        self.angle = angle
        area = Shape.area(outline)
        share = area / Shape.area(stuff.outline)
        let core = Shape.centroid(outline)
        self.core = core
        place = position + core.turned(angle)
        radius = outline.map { ($0 - core).length }.max() ?? 0
    }

    public static func == (a: Piece, b: Piece) -> Bool { a.id == b.id && a.place == b.place && a.angle == b.angle }

    public var middle: Vec { place }
    /// Where the centre of the whole thing would be.
    public var position: Vec { place - core.turned(angle) }
    public var face: (Vec, Vec)? { faces.last }
    public var isMoving: Bool { awake > 0 }

    /// A point of the board, seen from the piece.
    func local(_ point: Vec) -> Vec { (point - place).turned(-angle) + core }
    /// A point of the piece on the board.
    public func onBoard(_ point: Vec) -> Vec { place + (point - core).turned(angle) }
    var corners: [Vec] {
        let (s, c) = (sin(angle), cos(angle))
        return outline.map { p in
            let q = p - core
            return Vec(place.x + q.x * c - q.y * s, place.y + q.x * s + q.y * c)
        }
    }

    /// The same chop, seen from the piece.
    func local(_ chop: Chop) -> Chop {
        var own = chop
        own.point = local(chop.point)
        own.angle = chop.angle + angle
        own.reach = chop.reach.turned(-angle)
        return own
    }

    func isTouched(by chop: Chop) -> Bool {
        (chop.point - place).length < radius + chop.half + chop.reach.length + 20
            && Shape.isCut(outline, at: .zero, by: local(chop))
    }
}

extension Vec {
    func turned(_ angle: Double) -> Vec {
        angle == 0 ? self : Vec(x * cos(angle) - y * sin(angle), x * sin(angle) + y * cos(angle))
    }
}

/// How a blade met a piece.
enum Slicing {
    /// Too little would come off.
    case scraped
    /// The edge was too short: a cut that another chop can finish.
    case partly((Vec, Vec))
    case through(left: [Vec], right: [Vec], face: (Vec, Vec))
}

extension Shape {
    static func centroid(_ points: [Vec]) -> Vec {
        guard let first = points.first else { return .zero }
        var (sum, total) = (Vec.zero, 0.0)
        // Fans out from a corner, so a tiny shape far from the centre keeps its digits.
        for i in 1..<max(points.count - 1, 1) {
            let (a, b) = (points[i] - first, points[i + 1] - first)
            let weight = a.cross(b)
            sum = sum + (a + b) * (weight / 3)
            total += weight
        }
        return abs(total) > 1e-12 ? first + sum * (1 / total) : points.reduce(.zero, +) * (1 / Double(points.count))
    }

    /// Cuts along the blade's line as far as the edge reaches. `isThrough` is for
    /// the blow that ends a fish: it goes all the way.
    static func slice(_ piece: Piece, by chop: Chop, isThrough: Bool = false) -> Slicing {
        let own = piece.local(chop)
        guard let (left, right, face) = split(piece.outline, at: .zero, by: own) else { return .scraped }
        let whole = area(piece.stuff.outline)
        guard min(area(left), area(right)) >= Piece.sliver * whole else { return .scraped }
        if isThrough { return .through(left: left, right: right, face: face) }
        let way = own.direction
        /// Along the blade's line.
        func along(_ point: Vec) -> Double { (point - face.0).dot(way) }
        let end = along(face.1)
        let (low, high) = (min(0, end), max(0, end))
        let ends = own.ends
        var parts = [(along(ends.0), along(ends.1))]
        // Earlier cuts on the same line help.
        for notch in piece.notches where abs(way.cross(notch.0 - face.0)) < 10 && abs(way.cross(notch.1 - face.0)) < 10 {
            parts.append((along(notch.0), along(notch.1)))
        }
        var (reached, covered) = (low, 0.0)
        for (a, b) in parts.map({ (max(low, min($0.0, $0.1)), min(high, max($0.0, $0.1))) }).sorted(by: { $0.0 < $1.0 }) where b > reached {
            covered += b - max(a, reached)
            reached = b
        }
        if covered >= Piece.tears * (high - low) { return .through(left: left, right: right, face: face) }
        let (a, b) = (max(low, min(parts[0].0, parts[0].1)), min(high, max(parts[0].0, parts[0].1)))
        return .partly((face.0 + way * a, face.0 + way * b))
    }

    /// The shortest way to push two convex shapes apart, or nil when they do not
    /// touch. The way points from the first to the second.
    static func overlap(_ a: [Vec], _ b: [Vec]) -> (way: Vec, depth: Double, at: Vec)? {
        var best: (way: Vec, depth: Double) = (.zero, .infinity)
        for (own, other, sign) in [(a, b, 1.0), (b, a, -1.0)] {
            for i in own.indices {
                let edge = own[(i + 1) % own.count] - own[i]
                let length = edge.length
                guard length > 1e-9 else { continue }
                // Out of a counter-clockwise shape.
                let out = Vec(edge.y / length, -edge.x / length)
                var nearest = Double.infinity
                for point in other { nearest = min(nearest, (point - own[i]).dot(out)) }
                if nearest >= 0 { return nil }
                if -nearest < best.depth { best = (out * sign, -nearest) }
            }
        }
        guard best.depth < .infinity else { return nil }
        // Between the deepest corner of each.
        let one = a.max { $0.dot(best.way) < $1.dot(best.way) }!
        let two = b.min { $0.dot(best.way) < $1.dot(best.way) }!
        return (best.way, best.depth, (one + two) * 0.5)
    }
}

/// Something solid that pieces cannot push away.
struct Wall {
    let outline: [Vec]
    let middle: Vec
    let radius: Double

    init(_ topping: Topping) {
        middle = topping.position
        outline = topping.kind.outline.map { [middle] in $0 + middle }
        radius = topping.kind.outline.map(\.length).max() ?? 0
    }
}

/// Moves the pieces. Everything here is the same each time for the same chops.
struct Physics {
    /// Board units per second, each second.
    static let friction = 1700.0
    static let turning = 30.0
    static let bounce = 0.18
    /// Speed times area that a plain blow gives each side.
    static let push = 1_600_000.0
    static let fastest = 330.0
    static let fastestSpin = 7.0
    static let wake = 0.75

    /// The blade wedges both sides apart, along the line that stands square on it.
    static func part(_ piece: inout Piece, from parent: Piece, by chop: Chop, face: (Vec, Vec), weight: Double) {
        let blade = chop.direction
        var out = Vec(blade.y, -blade.x)
        if (piece.place - parent.onBoard(face.0)).dot(out) < 0 { out = out * -1 }
        let force = push * weight * (chop.force == .heavy ? 1.5 : 1)
        let speed = (40...fastest).clamp(force / piece.area)
        // Pushed where the blade was, not through the middle: it turns.
        let arm = parent.onBoard((face.0 + face.1) * 0.5) * 0.5 + chop.point * 0.5 - piece.place
        let inertia = piece.area * piece.radius * piece.radius * 0.4
        piece.awake = wake
        piece.velocity = parent.velocity * 0.5 + out * speed
        piece.spin = (-fastestSpin...fastestSpin).clamp(parent.spin * 0.5 + arm.cross(out) * speed * piece.area / max(inertia, 1))
    }

    static func step(_ pieces: inout [Piece], _ dt: Double, slip: Double, walls: [Wall]) {
        guard pieces.contains(where: \.isMoving) else { return }
        for i in pieces.indices where pieces[i].isMoving {
            pieces[i].awake -= dt
            guard pieces[i].awake > 0 else {
                (pieces[i].velocity, pieces[i].spin) = (.zero, 0)
                continue
            }
            if pieces[i].velocity == .zero, pieces[i].spin == 0 { continue }
            pieces[i].isSettled = false
            let speed = pieces[i].velocity.length
            let slip = slip * (pieces[i].stuff.topping?.traits.drag ?? 1)
            let slower = max(0, speed - friction * slip * dt)
            pieces[i].velocity = speed > 0 ? pieces[i].velocity * (slower / speed) : .zero
            let spin = pieces[i].spin
            pieces[i].spin = spin > 0 ? max(0, spin - turning * slip * dt) : min(0, spin + turning * slip * dt)
            pieces[i].place = pieces[i].place + pieces[i].velocity * dt
            pieces[i].angle += pieces[i].spin * dt
        }
        var corners = [[Vec]](repeating: [], count: pieces.count)
        /// Whoever moves or touches somebody must be looked at in the next step too.
        var isRestless = pieces.map { $0.velocity != .zero || $0.spin != 0 }
        func shape(_ i: Int) -> [Vec] {
            if corners[i].isEmpty { corners[i] = pieces[i].corners }
            return corners[i]
        }
        for i in pieces.indices {
            for j in pieces.indices where j > i && (pieces[i].isMoving || pieces[j].isMoving) {
                guard !pieces[i].isSettled || !pieces[j].isSettled,
                    (pieces[i].place - pieces[j].place).length < pieces[i].radius + pieces[j].radius,
                    let hit = Shape.overlap(shape(i), shape(j)), hit.depth > 0.01
                else { continue }
                bump(&pieces, i, j, hit)
                // Whoever is pushed wakes up, but not for longer than the pusher.
                let awake = max(pieces[i].awake, pieces[j].awake)
                (pieces[i].awake, pieces[j].awake) = (awake, awake)
                (pieces[i].isSettled, pieces[j].isSettled) = (false, false)
                (isRestless[i], isRestless[j]) = (true, true)
                corners[i] = []
                corners[j] = []
            }
        }
        for i in pieces.indices { pieces[i].isSettled = !isRestless[i] }
        for i in pieces.indices where pieces[i].isMoving {
            for wall in walls where (pieces[i].place - wall.middle).length < pieces[i].radius + wall.radius {
                guard let hit = Shape.overlap(shape(i), wall.outline) else { continue }
                stop(&pieces[i], against: hit.way, hit.depth)
                pieces[i].isSettled = false
                corners[i] = []
            }
            // The rim of the board. Most pieces lie well inside.
            let (place, reach) = (pieces[i].place, pieces[i].radius + 0.01)
            if place.x > reach, place.x < Board.width - reach, place.y > reach, place.y < Board.height - reach { continue }
            pieces[i].isSettled = false
            let points = shape(i)
            let (left, right) = (points.map(\.x).min()!, points.map(\.x).max()!)
            let (low, high) = (points.map(\.y).min()!, points.map(\.y).max()!)
            if left < 0 { stop(&pieces[i], against: Vec(-1, 0), -left) }
            if right > Board.width { stop(&pieces[i], against: Vec(1, 0), right - Board.width) }
            if low < 0 { stop(&pieces[i], against: Vec(0, -1), -low) }
            if high > Board.height { stop(&pieces[i], against: Vec(0, 1), high - Board.height) }
        }
    }

    private static func stop(_ piece: inout Piece, against way: Vec, _ depth: Double) {
        piece.place = piece.place - way * depth
        let into = piece.velocity.dot(way)
        if into > 0 { piece.velocity = piece.velocity - way * (into * (1 + bounce)) }
        piece.spin *= 0.8
    }

    private static func bump(_ pieces: inout [Piece], _ i: Int, _ j: Int, _ hit: (way: Vec, depth: Double, at: Vec)) {
        let (a, b) = (1 / pieces[i].area, 1 / pieces[j].area)
        // A little at a time, so a heap does not explode.
        let apart = hit.way * (0.6 * hit.depth / (a + b))
        pieces[i].place = pieces[i].place - apart * a
        pieces[j].place = pieces[j].place + apart * b
        let closing = (pieces[i].velocity - pieces[j].velocity).dot(hit.way)
        guard closing > 0 else { return }
        let blow = closing * (1 + bounce) / (a + b)
        pieces[i].velocity = pieces[i].velocity - hit.way * (blow * a)
        pieces[j].velocity = pieces[j].velocity + hit.way * (blow * b)
        for (k, sign) in [(i, -1.0), (j, 1.0)] {
            let inertia = pieces[k].area * pieces[k].radius * pieces[k].radius * 0.4
            let turn = (hit.at - pieces[k].place).cross(hit.way * (sign * blow)) / max(inertia, 1)
            pieces[k].spin = (-fastestSpin...fastestSpin).clamp(pieces[k].spin + turn * 0.5)
        }
    }
}

/// The time after the last hit on a fish, when it can be cut as often as the
/// player likes. Greed has a price: a blade on bare wood ends it.
public struct Feast: Equatable, Sendable {
    public let fish: Int
    public internal(set) var remaining: Double
    public let total: Double
    /// Blades that went through, with the first one.
    public internal(set) var cuts = 1
    /// Blades that only scraped or mashed.
    public internal(set) var ragged = 0
    public internal(set) var isSpoiled = false

    static let time = 1.1
    /// The very first one is long enough to read what to do.
    static let firstTime = 3.2
    /// The blade is quicker while the fish lies still.
    static let haste = (fall: 0.7, recover: 0.35)
    /// A chop this close to a slice is meant for it.
    static let reach = 90.0

    /// What a plate of slices is worth.
    public struct Plate: Equatable, Sendable {
        public var slices: Int
        /// 1 when all slices weigh the same.
        public var evenness: Double
        public var isSpoiled: Bool
        public var points: Int

        init(areas: [Double], ragged: Int, isSpoiled: Bool) {
            slices = areas.count
            self.isSpoiled = isSpoiled
            let mean = areas.reduce(0, +) / Double(max(areas.count, 1))
            let spread = areas.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(max(areas.count, 1))
            let even = mean > 0 ? 1 - spread.squareRoot() / mean : 0
            evenness = max(0, even - 0.08 * Double(ragged))
            let many = Double(min(max(slices - 2, 0), 8))
            points = isSpoiled ? 0 : Int((many * 40 * evenness).rounded())
        }

        /// Four or more, all about the same.
        public var isNeat: Bool { !isSpoiled && slices >= 4 && evenness >= 0.6 }
    }
}
