public enum FishKind: String, CaseIterable, Sendable {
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

    public var hits: Int { self == .ho ? 3 : 1 }
}

public enum DodgeStyle: CaseIterable, Sendable {
    /// Cá rô: one hop away from the blade.
    case hopAway
    /// Cá lóc: a long slide the way the head points, then it turns around.
    case slide
    /// Cá trê: two hops, the second one back.
    case doubleHop
    /// Cá chép: straight up, down in the same place.
    case leap
}

/// Where a dodge goes. The fish shows it (eyes and body) before it moves.
public struct DodgePlan: Equatable, Sendable {
    public struct Leg: Equatable, Sendable {
        public var to: Vec
        public var duration: Double
        /// Top of the jump. 0 is a slide.
        public var height: Double
    }

    public var style: DodgeStyle
    public var first: Leg
    /// Only a double hop has one. Not an array: this is worked out every step.
    public var second: Leg?

    public var landing: Vec { (second ?? first).to }
    public var duration: Double { first.duration + (second?.duration ?? 0) }
}

public enum FishPhase: Equatable, Sendable {
    /// Watching the knife. A chop nearby is always dodged.
    case alert
    case dodging(plan: DodgePlan, from: Vec, elapsed: Double)
    /// Just landed. It cannot dodge until this runs out.
    case dizzy(remaining: Double, total: Double)
    /// Hit off the middle line: it turns over, then is alert again.
    case flipping(remaining: Double)
    /// The boss after a hit that did not finish it. It cannot be hit.
    case stunned(remaining: Double)
    case cut
}

public struct Fish: Identifiable, Sendable {
    public static let flipTime = 0.4
    public static let stunTime = 0.6

    public let id: Int
    public let kind: FishKind
    public internal(set) var position: Vec
    /// Height above the board during a jump.
    public internal(set) var height = 0.0
    /// 1 when the head points right, -1 when it points left.
    public internal(set) var heading: Double
    public internal(set) var phase = FishPhase.alert
    /// The next dodge. The eyes and the body show it while the fish is alert.
    public internal(set) var plan: DodgePlan
    public internal(set) var hitsLeft: Int

    /// Random choices for the next dodge, drawn when the fish becomes alert.
    struct Rolls: Sendable {
        var style = DodgeStyle.hopAway
        var distance = 0.5
        var drift = 0.0
        var time = 0.5
    }
    var rolls = Rolls()

    public var isCut: Bool { phase == .cut }
    public var hitsTaken: Int { kind.hits - hitsLeft }

    /// The boss gets faster after each hit.
    var pace: Double { hitsTaken == 0 ? 1 : (hitsTaken == 1 ? 1.2 : 1.4) }

    init(id: Int, kind: FishKind, position: Vec, heading: Double) {
        self.id = id
        self.kind = kind
        self.position = Vec(
            Board.xRange(for: kind).clamp(position.x),
            Board.yRange(for: kind).clamp(position.y)
        )
        self.heading = heading
        hitsLeft = kind.hits
        plan = DodgePlan(style: .leap, first: .init(to: position, duration: 1, height: 0))
    }

    /// Room to move in a direction before the edge of the board.
    private func room(_ direction: Double) -> Double {
        let range = Board.xRange(for: kind)
        return direction > 0 ? range.upperBound - position.x : position.x - range.lowerBound
    }

    mutating func becomeAlert(rng: inout SeededRandom) {
        let previous = rolls.style
        phase = .alert
        height = 0
        rolls.style =
            switch kind {
            case .ro: .hopAway
            case .loc: .slide
            case .tre: .doubleHop
            case .chep: .leap
            case .ho: DodgeStyle.allCases.filter { $0 != previous }.randomElement(using: &rng)!
            }
        rolls.distance = .random(in: 0...1, using: &rng)
        rolls.drift = .random(in: -1...1, using: &rng)
        rolls.time = .random(in: 0...1, using: &rng)
    }

    /// Works out the next dodge, and turns the head to where it will go.
    mutating func aim(knifeX: Double, oily: Bool, speed: Double) {
        let xs = Board.xRange(for: kind)
        let ys = Board.yRange(for: kind)
        let rate = speed * pace
        switch rolls.style {
        case .hopAway:
            let distance = 190 + 60 * rolls.distance
            let away = position.x >= knifeX ? 1.0 : -1.0
            // Cornered: it jumps over the knife instead.
            heading = room(away) >= 150 ? away : -away
            let to = Vec(
                xs.clamp(position.x + heading * distance), ys.reflect(position.y + 110 * rolls.drift))
            plan = DodgePlan(style: .hopAway, first: .init(to: to, duration: 0.36 / rate, height: 70))
        case .slide:
            if room(heading) < 200 { heading = -heading }
            let distance = (300 + 60 * rolls.distance) * (oily ? 1.45 : 1)
            let to = Vec(
                xs.clamp(position.x + heading * distance), ys.reflect(position.y + 50 * rolls.drift))
            plan = DodgePlan(
                style: .slide, first: .init(to: to, duration: (oily ? 0.56 : 0.44) / rate, height: 0))
        case .doubleHop:
            if room(heading) < 150 { heading = -heading }
            let out = Vec(
                xs.clamp(position.x + heading * (160 + 50 * rolls.distance)),
                ys.reflect(position.y + 80 * rolls.drift))
            // Back to where it started, give or take a little.
            let back = Vec(xs.clamp(position.x + 30 * rolls.drift), position.y)
            plan = DodgePlan(
                style: .doubleHop,
                first: .init(to: out, duration: 0.28 / rate, height: 60),
                second: .init(to: back, duration: 0.28 / rate, height: 60))
        case .leap:
            plan = DodgePlan(
                style: .leap,
                first: .init(to: position, duration: (0.6 + 0.35 * rolls.time) / rate, height: 170))
        }
    }

    func isThreatened(by blade: Vec) -> Bool {
        abs(blade.x - position.x) <= kind.halfLength + 70
            && abs(blade.y - position.y) <= kind.halfHeight + 80
    }

    mutating func startDodge() {
        phase = .dodging(plan: plan, from: position, elapsed: 0)
    }

    /// Moves along the dodge. Returns true when it has landed.
    mutating func continueDodge(_ dt: Double) -> Bool {
        guard case .dodging(let plan, let from, let before) = phase else { return false }
        let elapsed = before + dt
        phase = .dodging(plan: plan, from: from, elapsed: elapsed)
        if elapsed < plan.first.duration {
            move(along: plan.first, from: from, clock: elapsed, turns: plan.style == .doubleHop)
            return false
        }
        if let second = plan.second, elapsed < plan.duration {
            move(along: second, from: plan.first.to, clock: elapsed - plan.first.duration, turns: true)
            return false
        }
        position = plan.landing
        height = 0
        if plan.style == .slide { heading = -heading }
        return true
    }

    private mutating func move(along leg: DodgePlan.Leg, from start: Vec, clock: Double, turns: Bool) {
        let p = clock / leg.duration
        // A slide starts fast and slows down. A jump moves evenly.
        let along = leg.height == 0 ? 1 - (1 - p) * (1 - p) : p
        position = start + (leg.to - start) * along
        height = 4 * leg.height * p * (1 - p)
        if turns, leg.to.x != start.x { heading = leg.to.x > start.x ? 1 : -1 }
    }
}
