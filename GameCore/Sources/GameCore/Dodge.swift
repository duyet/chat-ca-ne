import Foundation

public enum DodgeStyle: Int, CaseIterable, Sendable {
    /// One hop away from the blade. Cá rô's own move.
    case hop
    /// A long slide the way the head points, then it turns around. Cá lóc's.
    case slide
    /// Out and back, to beside the place it left. Cá trê's.
    case doubleHop
    /// High up, and down a little to the side. Cá chép's.
    case leap
    /// Straight up or down the board.
    case dive
    /// A long hop across the board at a slant.
    case dart
    /// Over the knife to its other side.
    case vault
    /// Turns on the spot and lies at a slant.
    case spin
    /// Rolls over the board and stays at a slant.
    case roll
    /// Slides, stops and slides somewhere else.
    case skid
    /// Three quick hops.
    case chain
    /// To the edge of the board and back off it.
    case bounce
    /// Behind a bowl.
    case hide
    /// Grabs a topping and keeps it.
    case grab
    /// The boss: a wave across the board.
    case surge
    /// The boss: a belly flop that shakes everything.
    case flop
    /// The boss: around the knife in three swings.
    case whirl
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
    // Not an array: this is worked out every step.
    public var second: Leg?
    public var third: Leg?
    /// How far the body lies turned after the landing, in radians.
    public var angle = 0.0
    /// The salt or the lid cuts this jump short.
    public var stopper: Tool?

    public var last: Leg { third ?? second ?? first }
    public var landing: Vec { last.to }
    public var duration: Double { first.duration + (second?.duration ?? 0) + (third?.duration ?? 0) }

    /// The touchdowns before the last one: when and where.
    func touchdown(near clock: Double, within slack: Double) -> Vec? {
        guard let second else { return nil }
        if abs(clock - first.duration) <= slack { return first.to }
        if third != nil, abs(clock - first.duration - second.duration) <= slack { return second.to }
        return nil
    }

    /// Which leg it is on, where that leg began and how much of it is done.
    public func leg(at clock: Double, from start: Vec) -> (leg: Leg, from: Vec, done: Double) {
        if clock < first.duration || second == nil {
            return (first, start, (0...1).clamp(clock / first.duration))
        }
        let rest = clock - first.duration
        if let second, rest < second.duration || third == nil {
            return (second, first.to, (0...1).clamp(rest / second.duration))
        }
        let end = third ?? first
        return (end, second?.to ?? start, (0...1).clamp((rest - (second?.duration ?? 0)) / end.duration))
    }
}

/// What a fish can see. It never knows about a chop before the blade moves.
struct Surroundings {
    var knife: Vec
    var isOily: Bool
    var speed: Double
    /// A bowl to hide behind.
    var shelter: Vec?
    /// A topping to steal.
    var loot: Vec?
    /// Garlic. Nobody wants to land there.
    var smells: [Vec] = []
    /// Where the other fish are or will land.
    var others: [Vec] = []
    /// Salt. It lands nowhere near.
    var salts: [Vec] = []
    /// A lid that stands in the way.
    var walls: [Vec] = []
}

extension Fish {
    /// Room to move in a direction before the edge of the board.
    private func room(_ direction: Double) -> Double {
        let range = Board.xRange(for: kind)
        return direction > 0 ? range.upperBound - position.x : position.x - range.lowerBound
    }

    /// The dodge this fish would do now in this style, and the way it would face.
    func plan(_ style: DodgeStyle, _ world: Surroundings) -> (plan: DodgePlan, heading: Double) {
        let xs = Board.xRange(for: kind)
        let ys = Board.yRange(for: kind)
        let rate = world.speed * pace
        let far = isTired ? 0.75 : 1
        let from = position
        let away = from.x >= world.knife.x ? 1.0 : -1.0
        // Up or down, whichever side has more board.
        let open = from.y < Board.height / 2 ? 1.0 : -1.0
        let turnSide = rolls.turn < 0 ? -1.0 : 1.0
        var facing = heading

        func leg(_ to: Vec, _ time: Double, _ height: Double) -> DodgePlan.Leg {
            .init(to: Vec(xs.clamp(to.x), ys.reflect(to.y)), duration: time / rate, height: height)
        }
        func one(_ to: Vec, _ time: Double, _ height: Double) -> DodgePlan {
            DodgePlan(style: style, first: leg(to, time, height))
        }

        var plan: DodgePlan
        switch style {
        case .hop:
            // Cornered: it jumps over the knife instead.
            facing = room(away) >= 100 ? away : -away
            plan = one(
                Vec(from.x + facing * (190 + 60 * rolls.distance) * far, from.y + 110 * rolls.drift), 0.36, 70)
        case .slide:
            if room(facing) < 200 { facing = -facing }
            let distance = (300 + 60 * rolls.distance) * (world.isOily ? 1.45 : 1) * far
            plan = one(
                Vec(from.x + facing * distance, from.y + 50 * rolls.drift), world.isOily ? 0.56 : 0.44, 0)
        case .doubleHop:
            if room(facing) < 150 { facing = -facing }
            let out = Vec(from.x + facing * (170 + 50 * rolls.distance) * far, from.y + 80 * rolls.drift)
            plan = one(out, 0.30, 60)
            plan.second = leg(Vec(from.x + 40 * rolls.drift, from.y + open * (90 + 30 * rolls.time)), 0.30, 60)
        case .leap:
            let side = room(turnSide) >= 130 ? turnSide : -turnSide
            plan = one(
                Vec(from.x + side * (100 + 70 * rolls.distance) * far, from.y + 60 * rolls.drift),
                0.6 + 0.25 * rolls.time, 170)
            facing = side
        case .dive:
            // The long way, away from the knife when both ways are open.
            let up = ys.upperBound - from.y
            let down = from.y - ys.lowerBound
            let side = min(up, down) > 120 ? (from.y >= world.knife.y ? 1.0 : -1.0) : open
            plan = one(
                Vec(from.x + 30 * rolls.drift, from.y + side * (150 + 50 * rolls.distance) * far), 0.34, 60)
        case .dart:
            facing = room(away) >= 190 ? away : -away
            plan = one(
                Vec(from.x + facing * (200 + 80 * rolls.distance) * far, from.y + open * (120 + 50 * rolls.time)),
                0.40, 45)
        case .vault:
            facing = world.knife.x >= from.x ? 1 : -1
            if room(facing) < 220 { facing = -facing }
            let past = max(abs(world.knife.x - from.x), 40) + kind.halfLength + 90
            plan = one(Vec(from.x + facing * past, from.y + 70 * rolls.drift), 0.50, 140)
        case .spin:
            plan = one(Vec(from.x + 60 * rolls.drift, from.y + open * 90), 0.44, 18)
            plan.angle = turnSide * (0.65 + 0.35 * rolls.distance)
        case .roll:
            facing = room(away) >= 170 ? away : -away
            plan = one(
                Vec(from.x + facing * (190 + 60 * rolls.distance) * far, from.y + 60 * rolls.drift), 0.48, 10)
            plan.angle = turnSide * (0.45 + 0.4 * rolls.time)
        case .skid:
            if room(facing) < 180 { facing = -facing }
            let stop = Vec(from.x + facing * (190 + 40 * rolls.distance) * far, from.y)
            plan = one(stop, 0.28, 0)
            plan.second = leg(stop + Vec(facing * 90 * rolls.drift, open * (120 + 40 * rolls.time)), 0.26, 0)
        case .chain:
            facing = room(away) >= 200 ? away : -away
            let a = Vec(from.x + facing * 130, from.y + open * 70)
            let b = a + Vec(facing * 110, -open * 90)
            plan = one(a, 0.27, 50)
            plan.second = leg(b, 0.27, 50)
            plan.third = leg(b + Vec(-facing * (60 + 90 * rolls.distance), open * (110 + 40 * rolls.time)), 0.27, 60)
        case .bounce:
            facing = room(1) < room(-1) ? 1 : -1
            let edge = Vec(facing > 0 ? xs.upperBound : xs.lowerBound, from.y + 60 * rolls.drift)
            plan = one(edge, 0.26, 30)
            plan.second = leg(edge + Vec(-facing * (280 + 90 * rolls.distance), 50 * rolls.drift), 0.38, 95)
        case .hide:
            let place = world.shelter ?? Vec(from.x + away * 200, from.y)
            facing = place.x >= from.x ? 1 : -1
            // Half of the body stays in sight.
            let side = place.x > Board.width / 2 ? -1.0 : 1.0
            plan = one(place + Vec(side * (kind.halfLength * 0.7 + 30), 12), 0.42, 0)
        case .grab:
            let place = world.loot ?? Vec(from.x + away * 200, from.y)
            facing = place.x >= from.x ? 1 : -1
            plan = one(place, 0.40, 60)
        case .surge:
            facing = room(1) > room(-1) ? 1 : -1
            let middle = Vec(from.x + facing * 170, from.y + open * 90)
            plan = one(middle, 0.26, 0)
            plan.second = leg(middle + Vec(facing * (190 + 60 * rolls.distance), -open * 60 * rolls.time), 0.26, 0)
        case .flop:
            facing = room(away) >= 200 ? away : -away
            plan = one(
                Vec(from.x + facing * (210 + 60 * rolls.distance), from.y + open * (60 + 60 * rolls.time)), 0.60, 130)
            plan.angle = turnSide * 0.3
        case .whirl:
            facing = room(1) > room(-1) ? 1 : -1
            let a = Vec(from.x + facing * 150, from.y + open * 110)
            let b = Vec(from.x + facing * 330, from.y)
            plan = one(a, 0.24, 40)
            plan.second = leg(b, 0.24, 40)
            plan.third = leg(b + Vec(-facing * (100 + 60 * rolls.distance), open * 100), 0.24, 70)
        }
        for salt in world.salts { avoid(salt, &plan) }
        for wall in world.walls { stop(at: wall, &plan) }
        keepOff(world.knife, &plan)
        return (plan, facing)
    }

    private func end(_ plan: inout DodgePlan, at spot: Vec) {
        if plan.third != nil { plan.third?.to = spot } else if plan.second != nil { plan.second?.to = spot } else { plan.first.to = spot }
    }

    /// Lands beside the salt, on the side it comes from.
    private func avoid(_ salt: Vec, _ plan: inout DodgePlan) {
        let xs = Board.xRange(for: kind, angle: plan.angle)
        let spot = Vec(xs.clamp(plan.landing.x), Board.yRange(for: kind, angle: plan.angle).clamp(plan.landing.y))
        guard (spot - salt).length < Tool.salt.reach else { return }
        let side = position.x >= salt.x ? 1.0 : -1.0
        let near = xs.clamp(salt.x + side * Tool.salt.reach)
        plan.stopper = .salt
        // At the edge of the board there is only the other side.
        end(&plan, at: Vec(abs(near - salt.x) >= Tool.salt.reach - 1 ? near : xs.clamp(salt.x - side * Tool.salt.reach), spot.y))
    }

    /// Runs into the lid and stays on its own side.
    private func stop(at wall: Vec, _ plan: inout DodgePlan) {
        let spot = plan.landing
        let side = position.x >= wall.x ? 1.0 : -1.0
        guard (spot.x - wall.x) * side < kind.halfLength, abs(spot.y - wall.y) < Tool.lid.reach else { return }
        plan.stopper = .lid
        end(&plan, at: Vec(Board.xRange(for: kind, angle: plan.angle).clamp(wall.x + side * (kind.halfLength + 40)), spot.y))
    }

    /// A fish never lands under the knife it ran from.
    private func keepOff(_ knife: Vec, _ plan: inout DodgePlan) {
        let xs = Board.xRange(for: kind, angle: plan.angle)
        let ys = Board.yRange(for: kind, angle: plan.angle)
        var spot = Vec(xs.clamp(plan.landing.x), ys.clamp(plan.landing.y))
        let clear = kind.halfHeight + 45
        if abs(spot.x - knife.x) < kind.halfLength + 15, abs(spot.y - knife.y) < clear {
            let up = min(knife.y + clear, ys.upperBound)
            let down = max(knife.y - clear, ys.lowerBound)
            let goesUp = spot.y >= knife.y ? up - knife.y > 60 : knife.y - down <= 60
            spot.y = goesUp ? up : down
            if abs(spot.y - knife.y) < clear - 1 {
                // No room above or below: to the side then.
                let side = knife.x < Board.width / 2 ? 1.0 : -1.0
                spot.x = xs.clamp(knife.x + side * (kind.halfLength + 40))
            }
        }
        end(&plan, at: spot)
    }
}
