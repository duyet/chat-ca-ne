/// Plays like a person: it scares the fish, watches where it lands, then chops
/// after a human delay and a little off target. The tests use it to measure how
/// hard each level is, and debug builds use it for screenshots.
public struct AutoPlayer: Sendable {
    public struct Skill: Sendable {
        /// The most it misses its aim by, in board units, each way.
        var aimError: Double
        /// Seconds from seeing something to the finger lifting.
        var delay: ClosedRange<Double>
        /// Seconds it looks at a calm fish before it does something.
        var pause: ClosedRange<Double>
        /// How often it chops too early, at a fish in the air.
        var hurry: Double
        /// How often it waits for the landing with the finger ready.
        var reads: Double
        var techniques: Set<Technique>
        /// How many slices it tries to make of a fish. 0 leaves it alone.
        var slices = 0
        /// How often it goes for what the customer wants.
        var serves = 0.0

        /// Slow, imprecise and in a hurry.
        public static let beginner = Skill(
            aimError: 38, delay: 0.28...0.55, pause: 0.6...1.6, hurry: 0.20, reads: 0, techniques: [], slices: 3)
        /// Knows most techniques, and uses them now and then.
        public static let average = Skill(
            aimError: 28, delay: 0.20...0.42, pause: 0.5...1.3, hurry: 0.15, reads: 0.20,
            techniques: [.perfect, .heavy, .feint], slices: 5, serves: 0.6)
        public static let expert = Skill(
            aimError: 12, delay: 0.12...0.22, pause: 0.25...0.7, hurry: 0.02, reads: 0.75,
            techniques: Set(Technique.allCases), slices: 8, serves: 1)

        /// Good hands, one trick.
        public static func only(_ technique: Technique) -> Skill {
            var skill = Skill.expert
            skill.techniques = [technique]
            skill.slices = 0
            skill.serves = 0
            if technique != .perfect { skill.reads = 0 }
            return skill
        }
    }

    private let skill: Skill
    private var rng: SeededRandom
    private var clock = 0.0
    /// Nothing before this moment.
    private var readyAt = 0.0
    /// What it decided for the fish it watches.
    private var watched: (fish: Int, phase: Int, act: Double, reads: Bool, hurries: Bool)?
    /// A feint in progress: where the finger goes, and the steps left.
    private var rush: (to: Vec, steps: Int)?
    /// The last food it thought about, and whether it wants it.
    private var wish: (topping: Int, isWanted: Bool)?

    public init(seed: UInt64, skill: Skill = .average) {
        self.skill = skill
        rng = SeededRandom(seed: seed)
    }

    public mutating func act(on game: inout Game, dt: Double = 1.0 / 120) {
        clock += dt
        if let (to, steps) = rush {
            let way = to - game.knife.position
            game.moveKnife(to: game.knife.position + way * (1 / Double(steps)))
            rush = steps > 1 ? (to, steps - 1) : nil
            return
        }
        guard clock >= readyAt, !game.isOver, game.knife.state == .ready, game.knife.queued == nil else { return }
        if carve(&game) || equip(&game) || fetch(&game) { return }
        guard let target = pick(game) else { return }
        let stage = Self.stage(target.phase)
        if watched?.fish != target.id || watched?.phase != stage {
            let isCalm = stage == 0
            watched = (
                target.id, stage, clock + .random(in: isCalm ? skill.pause : skill.delay, using: &rng),
                rng.chance(skill.reads), rng.chance(skill.hurry))
        }
        guard let plan = watched else { return }
        switch target.phase {
        case .alert, .pretending:
            if clock >= plan.act { stir(target, &game) }
        case .dodging(let dodge, _, let elapsed):
            follow(target, dodge, elapsed, plan.reads, plan.hurries, &game)
        case .dizzy, .showingOff:
            if clock >= plan.act { strike(target, &game) }
        case .charging(let remaining, _):
            if remaining < Fish.flashTime - 0.1, clock >= plan.act { chop(.init(at: shaky(target.position)), &game) }
        case .tricking(let trick, let elapsed) where trick != .parry:
            if elapsed >= Trick.tell, clock >= plan.act { answer(trick, elapsed - Trick.tell, target, &game) }
        case .tricking(_, let elapsed):
            guard elapsed >= Trick.tell, clock >= plan.act else { return }
            watched = nil
            // Some see the bare tail, some hit the little knife first.
            if skill.techniques.contains(.heavy), rng.chance(0.4) {
                chop(Chop(at: clear(shaky(target.position), game), force: .heavy), &game)
            } else {
                let back = rng.chance(0.25 + skill.reads) ? -0.55 : 0
                chop(Chop(at: shaky(target.position + Vec(back * target.heading * target.kind.halfLength, 0))), &game)
            }
        case .entering, .sulking, .stunned, .cut: break
        }
    }

    /// Some know what to do at once, and some learn it the hard way.
    private mutating func answer(_ trick: Trick, _ since: Double, _ fish: Fish, _ game: inout Game) {
        let knows = rng.chance(0.35 + skill.reads)
        let nose = fish.heading * fish.kind.halfLength
        var spot = fish.position
        switch trick {
        case .umbrella:
            // It waits, or it hits the empty board.
            guard !knows else {
                readyAt = clock + 0.3
                return
            }
        case .rope:
            guard trick.height(since + game.kit.fall(.plain)) == 0 else { return }
        case .duel:
            guard Trick.isGlint(since + game.kit.fall(.plain)) || !knows else { return }
        case .clamp where fish.shaken != nil:
            rush = (spot + Vec(spot.x > 500 ? -300 : 300, 0), 12)
            return
        case .lid: if knows { spot.x += 0.72 * nose }
        case .thief: if knows { spot.x += 0.65 * nose }
        case .decoy: if !knows, let decoy = fish.decoy { spot = decoy }
        case .boat: if knows { spot.x += fish.heading * 230 * game.kit.fall(.plain) }
        case .parry, .clamp, .phone, .whistle, .banner: break
        }
        watched = nil
        chop(Chop(at: shaky(spot)), &game)
    }

    /// Uses the tools it took along where they help.
    private mutating func equip(_ game: inout Game) -> Bool {
        guard !game.tools.isEmpty, game.hasStarted else { return false }
        func has(_ tool: Tool) -> Bool { game.tools[tool, default: 0] > 0 && !game.props.contains { $0.tool == tool } }
        let dizzy = game.fish.first { if case .dizzy = $0.phase { true } else { false } }
        if let dizzy {
            // Only with the finger near it, a moment after it saw it land.
            guard has(.tongs), case .dizzy(let remaining, let total) = dizzy.phase, total - remaining > skill.delay.lowerBound,
                total < 0.8, dizzy.hitsLeft > 1 || game.chopsLeft ?? 9 < 6
            else { return false }
            return game.use(.tongs, at: dizzy.position)
        }
        guard let calm = game.fish.first(where: { $0.phase == .alert && $0.calmFor > skill.pause.lowerBound }) else { return false }
        if has(.towel), game.effects.dry == 0 { return game.use(.towel, at: calm.position) }
        if has(.bait), !calm.hasBitten, calm.kind != .ho, game.helper(.lookout, for: calm.id) == nil {
            readyAt = clock + skill.delay.lowerBound
            return game.use(.bait, at: calm.position + Vec(calm.position.x > 500 ? -160 : 160, 0))
        }
        let open = calm.position.x > 500 ? -1.0 : 1.0
        if has(.lid) { return game.use(.lid, at: calm.position + Vec(open * (calm.kind.halfLength + 60), 0)) }
        // Where it means to land.
        if has(.salt), abs(calm.position.x - 500) > 120 { return game.use(.salt, at: calm.position + Vec(open * 280, 0)) }
        return false
    }

    private static func stage(_ phase: FishPhase) -> Int {
        switch phase {
        case .alert, .pretending: 0
        case .dodging: 1
        case .dizzy: 2
        case .showingOff: 3
        case .charging: 4
        case .tricking(_, let elapsed): elapsed < Trick.tell ? 6 : 7
        default: 5
        }
    }

    /// A fish that stands there with a prop is as good as a calm one.
    private static func order(_ phase: FishPhase) -> Int { stage(phase) == 7 ? 0 : stage(phase) }

    /// An open fish first, then one in the air, then the nearest calm one.
    private func pick(_ game: Game) -> Fish? {
        let live = game.fish.filter { !$0.isCut }
        if let open = live.first(where: \.isOpen) { return open }
        if let flying = live.first(where: { if case .dodging = $0.phase { true } else { false } }) { return flying }
        return live.min {
            (Self.order($0.phase), ($0.position - game.knife.position).length)
                < (Self.order($1.phase), ($1.position - game.knife.position).length)
        }
    }

    /// Slices the fish that lies open: the biggest piece through its middle,
    /// until the slices are as small as this player dares.
    private mutating func carve(_ game: inout Game) -> Bool {
        if skill.slices > 0, let feast = game.feasts.first {
            guard feast.remaining > game.kit.fall(.plain) else { return true }
            let own = game.pieces.filter { $0.stuff.fish == feast.fish && $0.share > 1.5 / Double(skill.slices) }
            guard let piece = own.max(by: { $0.area < $1.area }) else { return false }
            let wobble = skill.aimError * 0.4
            readyAt = clock + .random(in: skill.delay, using: &rng) * 0.5
            let blow = Chop(at: piece.middle + Vec(.random(in: -wobble...wobble, using: &rng), 0))
            // It does not risk the plate on a bowl.
            if !game.toppings.contains(where: { $0.kind.isSolid && $0.isTouched(by: blow) }) { chop(blow, &game) }
            return true
        }
        // A second chop into a pinned fish.
        if skill.slices > 4, let fish = game.fish.first(where: { if case .stunned = $0.phase { true } else { false } }),
            fish.wounds.count < Fish.mostWounds, fish.hitsLeft > 1
        {
            let side = (fish.wounds.first ?? 0) * fish.heading > 0 ? -1.0 : 1.0
            readyAt = clock + .random(in: skill.delay, using: &rng)
            chop(Chop(at: shaky(fish.position + Vec(side * fish.kind.halfLength * 0.5, 0))), &game)
            return true
        }
        return false
    }

    /// Chops the food the customer asked for, while no fish lies open.
    private mutating func fetch(_ game: inout Game) -> Bool {
        guard case .cut(let kind, _) = game.level.order, !game.orderState.isMet, !game.fish.contains(where: \.isOpen),
            let food = game.toppings.first(where: { $0.kind == kind })
        else { return false }
        if wish?.topping != food.id { wish = (food.id, rng.chance(skill.serves)) }
        guard wish?.isWanted == true else { return false }
        readyAt = clock + .random(in: skill.delay, using: &rng)
        let wobble = min(skill.aimError * 0.5, kind.halfHeight * 0.5)
        let spot = food.position + Vec(.random(in: -wobble...wobble, using: &rng), .random(in: -wobble...wobble, using: &rng))
        chop(Chop(at: spot, force: kind.isSolid ? .heavy : .plain), &game)
        return true
    }

    /// Makes a calm fish jump.
    private mutating func stir(_ fish: Fish, _ game: inout Game) {
        watched = nil
        if skill.techniques.contains(.feint), fish.feintsSeen < 2, fish.phase == .alert,
            skill.techniques.count == 1 || rng.chance(0.6)
        {
            let way = game.knife.position.x > fish.position.x ? 1.0 : -1.0
            game.touch(at: fish.position + Vec(way * 330, 0))
            rush = (fish.position + Vec(way * 60, 0), 8)
            readyAt = clock + 0.15
            return
        }
        // From the side with less room behind the fish, to drive it into a corner.
        var spot = fish.position
        if skill.techniques.contains(.corner) { spot.x += fish.position.x > 500 ? -45 : 45 }
        chop(.init(at: clear(shaky(spot), game)), &game)
    }

    private mutating func follow(
        _ fish: Fish, _ dodge: DodgePlan, _ elapsed: Double, _ reads: Bool, _ hurries: Bool, _ game: inout Game
    ) {
        if hurries, elapsed > dodge.duration * 0.45 {
            watched?.hurries = false
            chop(.init(at: shaky(fish.position)), &game)
            return
        }
        let fall = game.kit.fall(.plain)
        if skill.techniques.contains(.double), dodge.second != nil, elapsed < dodge.first.duration {
            if elapsed + fall >= dodge.first.duration - .random(in: -0.03...0.03, using: &rng), reads || skill.techniques.count == 1 {
                chop(.init(at: shaky(dodge.first.to)), &game)
                return
            }
        }
        if reads, skill.techniques.contains(.perfect), elapsed + fall >= dodge.duration + 0.01 {
            // The finger lifts at the moment it lands, give or take a little.
            readyAt = clock + .random(in: 0...(skill.delay.lowerBound * 0.5), using: &rng)
            watched?.reads = false
            chop(blow(at: dodge.landing, angle: dodge.angle, fish, game), &game)
        }
    }

    private mutating func strike(_ fish: Fish, _ game: inout Game) {
        watched = nil
        if skill.techniques.contains(.slice) {
            // Two open fish, or the only trick it knows.
            let other = game.fish.first { $0.id != fish.id && $0.isOpen }
            if let other, abs(other.position.x - fish.position.x) < 240, abs(other.position.y - fish.position.y) > 90 {
                let way = other.position - fish.position
                let end = way * (60 / way.length)
                chop(.slice(from: shaky(fish.position - end), to: shaky(other.position + end)), &game)
                readyAt = clock + 0.1
                return
            }
            if skill.techniques.count == 1 {
                chop(.slice(from: shaky(fish.position + Vec(0, 110)), to: shaky(fish.position - Vec(0, 110))), &game)
                readyAt = clock + 0.1
                return
            }
        }
        chop(blow(at: fish.position, angle: fish.angle, fish, game), &game)
    }

    /// The right chop for how the fish lies.
    private mutating func blow(at place: Vec, angle: Double, _ fish: Fish, _ game: Game) -> Chop {
        let spot = clear(shaky(place), game)
        if skill.techniques.contains(.angled), abs(angle) > 0.35 {
            return Chop(at: spot, force: .angled, angle: -angle + .random(in: -0.2...0.2, using: &rng))
        }
        let isCovered = game.toppings.contains { $0.kind.isSolid && $0.isTouched(by: Chop(at: spot)) }
        if skill.techniques.contains(.heavy), skill.techniques.count == 1 || isCovered || (fish.hitsLeft > 1 && fish.kind != .ho) {
            return Chop(at: spot, force: .heavy)
        }
        return Chop(at: spot)
    }

    private mutating func chop(_ chop: Chop, _ game: inout Game) {
        if chop.force == .heavy {
            // The finger stays down for a moment first. It came down early.
            readyAt = clock + 0.1
        }
        game.touch(at: chop.point)
        game.chop(chop)
    }

    private mutating func shaky(_ point: Vec) -> Vec {
        point
            + Vec(
                .random(in: -skill.aimError...skill.aimError, using: &rng),
                .random(in: -skill.aimError...skill.aimError, using: &rng))
    }

    /// Moves the chop along the body, away from a bowl or the jar.
    private func clear(_ point: Vec, _ game: Game) -> Vec {
        for shift in [0.0, 50, -50, 85, -85] {
            let spot = point + Vec(shift, 0)
            let isBad = game.toppings.contains { 
                ($0.kind.isSolid || $0.kind.isTrap || game.level.order == .avoid($0.kind)) && $0.isTouched(by: Chop(at: spot))
            }
            if !isBad { return spot }
        }
        return point
    }
}

extension AutoPlayer {
    /// The players of the demo: a good one that wins, and a poor one that loses.
    /// The good one never chops into the little knife, a clumsy one does.
    public static func demo(winning: Bool, isClumsy: Bool = false) -> AutoPlayer {
        AutoPlayer(seed: 7, skill: isClumsy ? .average : winning ? .expert : .beginner)
    }

    /// A game that ends the wanted way when the demo plays it. The same seed
    /// always gives the same game, so pictures do not depend on luck.
    ///
    /// With `showing`, one where that happens too, for example a rare trick.
    /// How a clumsy player ends does not matter.
    public static func demoSeed(
        winning: Bool, isClumsy: Bool = false, showing: (GameEvent, Game) -> Bool = { _, _ in true }, _ make: (UInt64) -> Game
    ) -> UInt64 {
        (1...400).first { seed in
            var game = make(seed)
            var player = demo(winning: winning, isClumsy: isClumsy)
            var isShown = false
            while !game.isOver, game.elapsed < 120 {
                player.act(on: &game)
                isShown = game.step(1.0 / 120).contains { showing($0, game) } || isShown
            }
            return isShown && (isClumsy || (winning ? game.isWon : game.isLost))
        } ?? 1
    }
}
