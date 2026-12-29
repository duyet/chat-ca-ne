import Foundation

/// One chop the player asked for.
public struct Chop: Equatable, Sendable {
    public enum Force: Equatable, Sendable {
        /// A tap, or lifting the finger after a drag.
        case plain
        /// A short swipe: the blade lies along the swipe.
        case angled
        /// A long press: slow and strong.
        case heavy
        /// A long swipe that cuts everything along its path.
        case slice
    }

    public var force: Force
    /// The centre of the blade.
    public var point: Vec
    /// How far the blade leans to the right of straight up, in radians.
    public var angle: Double
    /// From the centre to the end of a slice. Zero for the others.
    public var reach: Vec
    /// Half of the blade's edge, in board units. The knife decides it.
    public var half = Chop.halfBlade

    public static let halfBlade = 59.0

    public init(at point: Vec, force: Force = .plain, angle: Double = 0) {
        self.force = force
        self.point = point
        self.angle = angle
        reach = .zero
    }

    public static func slice(from a: Vec, to b: Vec) -> Chop {
        var chop = Chop(at: (a + b) * 0.5, force: .slice, angle: lean(b - a))
        chop.reach = (b - a) * 0.5
        return chop
    }

    public static func angled(from a: Vec, to b: Vec) -> Chop {
        Chop(at: (a + b) * 0.5, force: .angled, angle: lean(b - a))
    }

    /// A blade has no front, so the lean is between -90 and 90 degrees.
    static func lean(_ way: Vec) -> Double {
        let up = way.y < 0 ? way * -1 : way
        return atan2(up.x, up.y)
    }

    /// Along the blade.
    var direction: Vec { Vec(sin(angle), cos(angle)) }

    /// Both ends of what the blade touches.
    var ends: (Vec, Vec) {
        let half = force == .slice ? reach + direction * (reach.dot(direction) < 0 ? -20 : 20) : direction * half
        return (point - half, point + half)
    }
}

/// Ways to hit a fish that a plain tap on a dizzy one does not have.
public enum Technique: String, CaseIterable, Codable, Sendable {
    /// Scares the fish with the knife and no chop.
    case feint
    /// Hits in the first moment after it lands.
    case perfect
    /// Turns the blade to the body.
    case angled
    /// A long press.
    case heavy
    /// Meets a chain of hops at the hop in the middle.
    case double
    /// Drives the fish to the edge.
    case corner
    /// A long swipe through two fish, or through toppings and a fish.
    case slice
}

public struct Knife: Sendable {
    public enum State: Equatable, Sendable {
        case ready
        case falling(remaining: Double, total: Double)
        case recovering(remaining: Double, total: Double)
    }

    /// The centre of the blade.
    public internal(set) var position: Vec
    public internal(set) var angle = 0.0
    public internal(set) var state = State.ready
    /// The chop in progress, or the last one.
    public internal(set) var chop: Chop?
    /// Asked for while the blade was still busy.
    var queued: Chop?
    /// Whether the chop in progress scared a fish.
    var scared = false
    /// How fast the finger drags it, in board units per second.
    var speed = 0.0
    var dragged = 0.0
    /// How tired the hand is, from 0 to 1. Every chop counts, and a pause helps.
    var fatigue = 0.0
    /// What the player sees and feels of it, from 0 to 1: the first chops are free.
    public var tiredness: Double { max(0, (fatigue - 0.4) / 0.6) }

    /// A tired hand is this much slower at most, coming down and going up.
    static let slowest = (fall: 0.2, recover: 0.35)
    /// Seconds from quite tired to quite fresh.
    static let restTime = 3.0

    public var isFalling: Bool { if case .falling = state { true } else { false } }
}

/// What the knife and the cook's skills change. The rules never look at more
/// than this, so a test can check the limits of each number.
public struct Kit: Equatable, Sendable {
    /// Seconds from the chop to the blade touching the board, by a tap.
    public var fallTime = 0.09
    /// Seconds to pull the blade out again.
    public var recoverTime = 0.18
    /// Half of the edge. A shorter one may not go through a big fish at once.
    public var blade = Chop.halfBlade
    /// Makes the middle line easier to hit.
    public var aim = 1.0
    /// Seconds after a landing that still count as perfect.
    public var perfect = 0.10
    /// Extra seconds of dizziness after a corner or pepper.
    public var stagger = 0.0
    /// Makes heavy chops faster. 1 is normal.
    public var strength = 1.0
    /// Extra points, as a share.
    public var bonus = 0.0
    /// How many feints one fish falls for.
    public var feints = 2
    /// Extra seconds before a combo runs out.
    public var patience = 0.0
    /// The knife breaks bowls and chopsticks with every chop.
    public var breaks = false
    /// Chops on top of the level's limit.
    public var extraChops = 0
    /// How clearly the landing spot shows, from 0 to 1.
    public var glimpse = 0.0
    /// More golden scales, as a share of all toppings.
    public var luck = 0.0
    /// Extra seconds a fish shows off.
    public var charm = 0.0

    public init() {}

    func fall(_ force: Chop.Force) -> Double {
        switch force {
        case .plain: fallTime
        case .angled: fallTime
        case .slice: fallTime + 0.05
        case .heavy: fallTime + 0.08 / strength
        }
    }

    /// How much one chop tires the hand.
    static func effort(_ force: Chop.Force) -> Double {
        switch force {
        case .plain, .angled: 0.17
        case .slice: 0.21
        case .heavy: 0.25
        }
    }

    func recover(_ force: Chop.Force) -> Double {
        switch force {
        case .plain, .angled: recoverTime
        case .slice: recoverTime + 0.12
        case .heavy: recoverTime + 0.16 / strength
        }
    }
}
