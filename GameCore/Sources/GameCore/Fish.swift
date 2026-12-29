import Foundation

public enum FishKind: String, CaseIterable, Codable, Sendable {
    case ro, loc, tre, chep, ho

    public var halfLength: Double {
        switch self {
        case .ro: 80
        case .loc: 125
        case .tre: 105
        case .chep: 100
        case .ho: 165
        }
    }

    public var halfHeight: Double {
        switch self {
        case .ro: 46
        case .loc: 38
        case .tre: 40
        case .chep: 56
        case .ho: 82
        }
    }

    /// How far above or below the body's middle line a chop still cuts.
    public var middleTolerance: Double {
        switch self {
        case .ro: 26
        case .loc: 22
        case .tre: 24
        case .chep: 30
        case .ho: 42
        }
    }

    /// The move it always knows.
    public var signature: DodgeStyle {
        switch self {
        case .ro: .hop
        case .loc: .slide
        case .tre: .doubleHop
        case .chep: .leap
        case .ho: .surge
        }
    }

    /// The moves it can learn. A level says which ones are open.
    var repertoire: [DodgeStyle] {
        switch self {
        case .ro: [.dive, .dart, .vault, .chain, .bounce, .grab]
        case .loc: [.skid, .roll, .dive, .bounce, .hide, .vault]
        case .tre: [.chain, .spin, .skid, .hide, .roll, .dart]
        case .chep: [.vault, .spin, .dart, .dive, .roll, .grab]
        case .ho: [.flop, .whirl]
        }
    }
}

public enum Mood: Equatable, Sendable {
    case calm
    /// The player keeps missing.
    case cheeky
    /// It was hit, or a perfect chop came close.
    case scared
    /// Too many dodges in a row: it jumps shorter, stays dizzy longer and
    /// picks badly.
    case tired
}

/// What a fish plays to get chopped at. Each has one small tell, seen all the
/// time it lasts: one open eye that follows the knife.
public enum Ruse: Int, CaseIterable, Sendable {
    case dizzy, sleep, faint
    /// Waves a white flag.
    case surrender
    /// Lies there as if it was cut in half.
    case halves
}

public enum FishPhase: Equatable, Sendable {
    /// Jumping onto the board.
    case entering(from: Vec, elapsed: Double)
    /// Watching the knife. A chop nearby is always dodged.
    case alert
    /// A fake opening. There is no glowing line, and a chop is dodged.
    case pretending(Ruse, remaining: Double)
    case dodging(plan: DodgePlan, from: Vec, elapsed: Double)
    /// Just landed. It cannot dodge until this runs out.
    case dizzy(remaining: Double, total: Double)
    /// So busy making fun of the player that it cannot dodge.
    case showingOff(remaining: Double, total: Double)
    /// Scratched off the middle line. It turns its back, then is alert again.
    case sulking(remaining: Double)
    /// Hit, but not finished. For this moment it lies pinned, and a second chop
    /// in another place goes deeper.
    case stunned(remaining: Double)
    /// Only the boss: it glows before it shakes the board. A chop at the end
    /// of the glow stops it.
    case charging(remaining: Double, total: Double)
    /// Pulls a trick out of nowhere. In the first moment it can still dodge.
    case tricking(Trick, elapsed: Double)
    case cut
}

public struct Fish: Identifiable, Sendable {
    public static let enterTime = 0.5
    public static let sulkTime = 0.45
    public static let stunTime = 0.6
    public static let pretendTime = 1.2
    public static let showOffTime = 1.1
    public static let chargeTime = 1.1
    /// The last part of the glow, when a chop stops the boss.
    public static let flashTime = 0.5
    /// It needs a moment to see the blade move before it leaves the board.
    static let reaction = 0.02
    static let stamina = 5.0
    /// Chops that count while it is pinned, with the first one.
    static let mostWounds = 2
    /// How far apart they must be. The body is 2 long.
    static let woundGap = 0.3
    /// Seconds a dizzy fish needs to come round after a blow beside it.
    static let wakeTime = 0.12
    /// No helper and no plan makes a fish get up sooner than this.
    static let leastWindow = 0.36

    public let id: Int
    public let kind: FishKind
    public let hits: Int
    /// A secret guest.
    public internal(set) var guise: Guise?
    /// What it does for the others.
    public internal(set) var role: Role?
    /// Only the boss: the way of hitting it is ready for.
    public internal(set) var counter: Technique?
    public internal(set) var position: Vec
    /// Height above the board during a jump.
    public internal(set) var height = 0.0
    /// 1 when the head points right, -1 when it points left.
    public internal(set) var heading: Double
    /// How far the body lies turned, counter-clockwise, in radians.
    public internal(set) var angle = 0.0
    public internal(set) var phase = FishPhase.alert
    /// The next dodge. The eyes and the body show it while the fish is alert.
    public internal(set) var plan: DodgePlan
    /// A wrong tell: the fish looks this way with one eye half closed. The true
    /// tell comes after it.
    public internal(set) var fake: Vec?
    public internal(set) var hitsLeft: Int
    public internal(set) var scratches = 0
    /// A stolen topping, worn on the head.
    public internal(set) var loot: ToppingKind?
    /// Pepper: the next landing makes it sneeze.
    public internal(set) var isSneezy = false
    public internal(set) var mood = Mood.calm

    /// Random choices for the next dodge, drawn when the fish becomes alert.
    struct Rolls: Sendable {
        var distance = 0.5
        var drift = 0.0
        var time = 0.5
        var turn = 1.0
        var noise: UInt64 = 0
    }
    var rolls = Rolls()
    var stamina = Fish.stamina
    var feintsSeen = 0
    var showOffs = 0
    /// Seconds since it became alert or was last chopped at.
    var calmFor = 0.0
    var thinkIn = 0.0
    var fakeLeft = 0.0
    var lastStyle: DodgeStyle?
    /// A wasted chop hit the board while it was in the air: it lands awake.
    var isWarned = false
    /// This dodge began with a feint.
    var wasFeinted = false
    var isCornered = false
    var chargeIn = 4.0
    /// Seconds since it could last be hit, and where it lay then.
    var closedFor = 9.0
    var openSpot = Vec.zero
    var openAngle = 0.0
    var hasTricked = false
    var hasBitten = false
    /// The blade sits between its fins, and how far it was shaken.
    public internal(set) var shaken: Double?
    /// Blows answered in the duel.
    public internal(set) var blows = 0
    /// Where its rubber fish lies.
    public internal(set) var decoy: Vec?
    /// The player beat its trick, and it still stares at its empty fins.
    public internal(set) var isStumped = false
    /// Where the chops of this pin went in.
    var wounds: [Double] = []

    public var isCut: Bool { phase == .cut }
    public var hitsTaken: Int { hits - hitsLeft }
    public var isTired: Bool { mood == .tired }
    /// How much breath it has left, from 0 to 1.
    public var breath: Double { (0...1).clamp(stamina / Fish.stamina) }

    /// The boss has three phases, two hits each: 0, 1 and 2.
    public var bossPhase: Int { kind == .ho ? min(2, hitsTaken * 3 / max(hits, 1)) : 0 }

    var pace: Double { 1 + 0.12 * Double(bossPhase) }

    /// Can be hit now.
    public var isOpen: Bool {
        switch phase {
        case .dizzy, .showingOff: true
        default: false
        }
    }

    /// Sees the knife and can still dodge.
    var isWatching: Bool {
        switch phase {
        case .alert, .pretending: true
        case .charging(let remaining, _): remaining > Fish.flashTime
        case .tricking(_, let elapsed): elapsed < Trick.tell
        default: false
        }
    }

    init(id: Int, kind: FishKind, hits: Int = 1, position: Vec, heading: Double) {
        self.id = id
        self.kind = kind
        self.hits = hits
        self.position = Vec(
            Board.xRange(for: kind).clamp(position.x),
            Board.yRange(for: kind).clamp(position.y))
        self.heading = heading
        hitsLeft = hits
        plan = DodgePlan(style: kind.signature, first: .init(to: position, duration: 1, height: 0))
    }

    func isThreatened(by chop: Chop) -> Bool {
        switch chop.force {
        case .plain, .angled:
            return isNear(chop.point)
        case .heavy:
            // The whole board shakes.
            return (chop.point - position).length < 300
        case .slice:
            let (a, b) = chop.ends
            return position.distance(toLineFrom: a, to: b) <= kind.halfLength + 60
        }
    }

    func isNear(_ point: Vec) -> Bool {
        abs(point.x - position.x) <= kind.halfLength + 70 && abs(point.y - position.y) <= kind.halfHeight + 80
    }

    mutating func startDodge() {
        phase = .dodging(plan: plan, from: position, elapsed: -Fish.reaction)
        fake = nil
        isWarned = false
        isCornered = false
        isStumped = false
        calmFor = 0
        lastStyle = plan.style
        stamina -= plan.third != nil ? 1.6 : (plan.second != nil ? 1.3 : 1)
        if stamina <= 0 { mood = .tired }
    }

    /// Moves along the dodge. Returns true when it has landed.
    mutating func continueDodge(_ dt: Double) -> Bool {
        guard case .dodging(let plan, let from, let before) = phase else { return false }
        let elapsed = before + dt
        phase = .dodging(plan: plan, from: from, elapsed: elapsed)
        guard elapsed < plan.duration else {
            position = plan.landing
            angle = plan.angle
            height = 0
            if plan.style == .slide { heading = -heading }
            return true
        }
        let (leg, start, p) = plan.leg(at: max(0, elapsed), from: from)
        // A slide starts fast and slows down. So does a jump, a little: the fish
        // is clear of the blade when it lands.
        let left = 1 - p
        let along = leg.height == 0 ? 1 - left * left : 0.5 * p + 0.5 * (1 - left * left)
        position = start + (leg.to - start) * along
        height = 4 * leg.height * p * (1 - p)
        angle = plan.angle * max(0, elapsed) / plan.duration
        if plan.second != nil, abs(leg.to.x - start.x) > 1 { heading = leg.to.x > start.x ? 1 : -1 }
        return false
    }

    /// The gap between a blade and the drawn outline, taken as an ellipse, or 0
    /// when they touch.
    func gap(to chop: Chop) -> Double {
        let (a, b) = chop.ends
        let along = Vec(cos(angle), sin(angle))
        var least = Double.infinity
        for i in 0...12 {
            let away = a + (b - a) * (Double(i) / 12) - position
            let inside = Vec(away.dot(along) / kind.halfLength, along.cross(away) / kind.halfHeight).length
            // Along the line from the centre, the outline is at 1 / inside.
            least = min(least, inside <= 1 ? 0 : away.length * (1 - 1 / inside))
        }
        return least
    }

    // MARK: Being hit

    /// Whatever it held for a trick is gone.
    mutating func dropProps() {
        height = 0
        decoy = nil
        shaken = nil
        blows = 0
    }

    enum Contact: Equatable {
        case none
        /// Touched the body, `past` units outside the middle line.
        case graze(offset: Double, side: Double, past: Double)
        /// `offset` is where the blade crossed the body: -1 is the tail and 1
        /// the nose. `lean` is the blade's lean seen from the body.
        case hit(offset: Double, lean: Double, isMatched: Bool)

        /// Nil when it did not touch the body.
        var offset: Double? {
            switch self {
            case .none: nil
            case .graze(let offset, _, _), .hit(let offset, _, _): offset
            }
        }
    }

    /// How a chop meets the body when it lies at `spot`.
    func contact(with chop: Chop, tolerance: Double, at spot: Vec? = nil, angle turned: Double? = nil) -> Contact {
        let angle = turned ?? self.angle
        let axis = Vec(cos(angle), sin(angle))
        let blade = chop.direction
        /// 1 when the blade is square to the body.
        let square = abs(axis.cross(blade))
        let side = axis.cross(blade) < 0 ? -1.0 : 1.0
        let lean = atan2(axis.dot(blade) * side, square) * heading
        let place = spot ?? position
        let reach = kind.halfLength * 0.95

        if chop.force == .slice {
            let (a, b) = chop.ends
            let (from, to) = (a - place, b - place)
            let (above, below) = (axis.cross(from), axis.cross(to))
            guard above * below < 0, square >= 0.6 else {
                let isClose = place.distance(toLineFrom: a, to: b) <= kind.halfHeight
                return isClose ? .graze(offset: 0, side: 1, past: 0) : .none
            }
            let along = axis.dot(from + (to - from) * (above / (above - below)))
            guard abs(along) <= reach else { return .none }
            return .hit(offset: along * heading / kind.halfLength, lean: lean, isMatched: false)
        }

        let away = chop.point - place
        let off = axis.cross(away)
        let along = axis.dot(away)
        guard abs(along) <= reach, abs(off) <= kind.halfHeight + 12 else { return .none }
        // A blade that lies along the body slips off it.
        var width = tolerance * (square >= 0.9 ? 1 : (square >= 0.64 ? 0.7 : 0.4))
        let isMatched = chop.force == .angled && abs(angle) > 0.35 && square >= 0.93
        if isMatched { width *= 1.35 }
        if chop.force == .heavy { width *= 1.3 }
        let offset = along * heading / kind.halfLength
        guard abs(off) <= width else { return .graze(offset: offset, side: off < 0 ? -1 : 1, past: abs(off) - width) }
        return .hit(offset: offset, lean: lean, isMatched: isMatched)
    }
}
