public struct Knife: Sendable {
    public enum State: Equatable, Sendable {
        case ready
        case falling(remaining: Double)
        case recovering(remaining: Double)
    }

    /// Seconds from the chop to the blade touching the board.
    public static let fallTime = 0.09
    /// Seconds to pull the blade out again.
    public static let recoverTime = 0.18

    /// The centre of the blade. The blade is a vertical line.
    public internal(set) var position: Vec
    public internal(set) var state = State.ready
    /// A chop asked for while the blade was still busy.
    var queued: Vec?
}

public enum Tease: Equatable, Sendable {
    case bubble(Int)
    case dance
}

public enum GameEvent: Equatable, Sendable {
    case chopStarted(Vec)
    case dodged(fish: Int, DodgeStyle)
    case landed(fish: Int)
    case missed(Vec)
    case flipped(fish: Int)
    case teased(fish: Int, Tease)
    case bossHit(fish: Int, hitsLeft: Int)
    /// `offset` is where the blade crossed the body: -1 is the tail and 1 the nose.
    case cut(fish: Int, offset: Double)
    case won
    /// Several misses in this try. The window is wider now; show the hint again.
    case needsHelp
}

/// One try at a level. The caller moves time with `step`.
public struct Game: Sendable {
    public let level: Level
    public private(set) var fish: [Fish]
    public private(set) var knife = Knife(position: Vec(Board.width / 2, Board.height / 2))
    /// Seconds since the first touch.
    public private(set) var elapsed = 0.0
    public private(set) var hasStarted = false
    public private(set) var misses = 0
    public private(set) var isWon = false
    private var rng: SeededRandom

    public init(level: Level, seed: UInt64) {
        self.level = level
        var rng = SeededRandom(seed: seed)
        fish = level.fish.enumerated().map { index, spawn in
            var fish = Fish(
                id: index, kind: spawn.kind, position: spawn.position,
                heading: spawn.position.x > Board.width / 2 ? -1 : 1)
            fish.becomeAlert(rng: &rng)
            return fish
        }
        self.rng = rng
        aimFish()
    }

    /// The finger moved. The knife follows it unless the blade is coming down.
    public mutating func moveKnife(to point: Vec) {
        guard !isWon else { return }
        hasStarted = true
        if case .falling = knife.state { return }
        knife.position = Self.onBoard(point)
    }

    public mutating func chop(at point: Vec) {
        guard !isWon else { return }
        hasStarted = true
        knife.queued = Self.onBoard(point)
    }

    public mutating func step(_ dt: Double) -> [GameEvent] {
        guard !isWon else { return [] }
        var events: [GameEvent] = []
        if hasStarted { elapsed += dt }
        moveFish(dt, &events)
        if case .recovering(let remaining) = knife.state {
            knife.state = remaining > dt ? .recovering(remaining: remaining - dt) : .ready
        }
        var fallen = false
        if case .falling(let remaining) = knife.state {
            knife.state = .falling(remaining: remaining - dt)
            fallen = remaining - dt <= 0
        } else if knife.state == .ready, let point = knife.queued {
            knife.queued = nil
            knife.position = point
            knife.state = .falling(remaining: Knife.fallTime)
            events.append(.chopStarted(point))
        }
        aimFish()
        // An alert fish never stays under a falling blade.
        if case .falling = knife.state {
            for i in fish.indices where fish[i].phase == .alert && fish[i].isThreatened(by: knife.position) {
                fish[i].startDodge()
                events.append(.dodged(fish: fish[i].id, fish[i].plan.style))
            }
        }
        if fallen { landBlade(&events) }
        return events
    }

    private static func onBoard(_ point: Vec) -> Vec {
        Vec((0...Board.width).clamp(point.x), (0...Board.height).clamp(point.y))
    }

    private mutating func aimFish() {
        for i in fish.indices where fish[i].phase == .alert {
            fish[i].aim(knifeX: knife.position.x, oily: level.oily, speed: level.speed)
        }
    }

    private mutating func moveFish(_ dt: Double, _ events: inout [GameEvent]) {
        for i in fish.indices {
            switch fish[i].phase {
            case .alert, .cut:
                break
            case .dodging:
                if fish[i].continueDodge(dt) {
                    let window = level.dizzyWindow(misses: misses)
                    fish[i].phase = .dizzy(remaining: window, total: window)
                    events.append(.landed(fish: fish[i].id))
                }
            case .dizzy(let remaining, let total):
                if remaining > dt {
                    fish[i].phase = .dizzy(remaining: remaining - dt, total: total)
                } else {
                    fish[i].becomeAlert(rng: &rng)
                }
            case .flipping(let remaining):
                if remaining > dt {
                    fish[i].phase = .flipping(remaining: remaining - dt)
                } else {
                    fish[i].becomeAlert(rng: &rng)
                }
            case .stunned(let remaining):
                if remaining > dt {
                    fish[i].phase = .stunned(remaining: remaining - dt)
                } else {
                    fish[i].becomeAlert(rng: &rng)
                }
            }
        }
    }

    private mutating func landBlade(_ events: inout [GameEvent]) {
        knife.state = .recovering(remaining: Knife.recoverTime)
        let blade = knife.position
        var hit = false
        for i in fish.indices {
            guard case .dizzy = fish[i].phase else { continue }
            let kind = fish[i].kind
            let along = blade.x - fish[i].position.x
            let off = abs(blade.y - fish[i].position.y)
            guard abs(along) <= kind.halfLength * 0.95, off <= kind.halfHeight + 12 else { continue }
            guard off <= level.tolerance(for: kind) else {
                fish[i].phase = .flipping(remaining: Fish.flipTime)
                events.append(.flipped(fish: fish[i].id))
                continue
            }
            hit = true
            fish[i].hitsLeft -= 1
            if fish[i].hitsLeft == 0 {
                fish[i].phase = .cut
                events.append(
                    .cut(fish: fish[i].id, offset: along * fish[i].heading / kind.halfLength))
            } else {
                fish[i].phase = .stunned(remaining: Fish.stunTime)
                events.append(.bossHit(fish: fish[i].id, hitsLeft: fish[i].hitsLeft))
            }
        }
        if fish.allSatisfy(\.isCut) {
            isWon = true
            events.append(.won)
        } else if !hit {
            misses += 1
            events.append(.missed(blade))
            tease(blade, &events)
            if misses % Level.missesBeforeHelp == 0 { events.append(.needsHelp) }
        }
    }

    /// The nearest fish that is not dizzy makes fun of a miss.
    private mutating func tease(_ blade: Vec, _ events: inout [GameEvent]) {
        let able = fish.filter {
            switch $0.phase {
            case .alert, .dodging: true
            default: false
            }
        }
        guard
            let joker = able.min(by: {
                ($0.position - blade).length < ($1.position - blade).length
            })
        else { return }
        let roll = Int.random(in: 0..<100, using: &rng)
        // Dancing needs both fins on the board.
        let tease = joker.phase == .alert && roll % 2 == 0 ? Tease.dance : .bubble(roll)
        events.append(.teased(fish: joker.id, tease))
    }
}
