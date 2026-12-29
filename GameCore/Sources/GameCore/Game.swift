public enum GameEvent: Equatable, Sendable {
    case entered(fish: Int)
    case chopStarted(Chop)
    case dodged(fish: Int, DodgeStyle)
    /// The knife scared it without a chop.
    case startled(fish: Int)
    /// A touchdown in the middle of a chain.
    case touched(fish: Int)
    case landed(fish: Int)
    /// It landed awake because a wasted chop hit the board.
    case woke(fish: Int)
    case cornered(fish: Int)
    case sneezed(fish: Int)
    case missed(Vec)
    /// How close a chop was that did not count. Always the true number.
    case nearly(fish: Int, Nearly, at: Vec)
    case scratched(fish: Int, offset: Double, side: Double)
    case teased(fish: Int, TauntCause, Antic?, number: Int)
    case hit(fish: Int, hitsLeft: Int, Cut)
    case cut(fish: Int, Cut)
    case technique(Technique)
    /// Two fish with one chop.
    case twoAtOnce
    case scored(points: Int, combo: Int, at: Vec)
    case comboLost
    /// The boss begins a new phase, 1 or 2.
    case bossPhase(fish: Int, Int)
    case charging(fish: Int)
    case interrupted(fish: Int)
    case quake(fish: Int)
    case toppingCame(Int)
    /// Chopped on purpose. The pieces are in `pieces`.
    case toppingChopped(Topping)
    /// A piece became two, or was swept away or eaten when `into` is empty.
    case pieceGone(Piece, into: [Int])
    /// The edge was too short for this piece. One more chop there finishes the cut.
    case notched(Piece)
    case ate(fish: Int, Piece)
    /// The last hit: now it can be sliced as often as the player likes.
    case feastBegan(fish: Int)
    /// A greedy blade on bare wood ended it.
    case feastSpoiled(fish: Int)
    /// The slices go to the plate.
    case served(fish: Int, Feast.Plate)
    case toppingLeft(Topping)
    /// The first chop into something hard.
    case toppingNotched(Topping)
    /// Mashed by a fish.
    case toppingMashed(Topping)
    /// The fish landed in the noodles.
    case tangled(fish: Int, Topping)
    /// A mushroom gave a chop back.
    case chopGiven
    /// The fish begins a trick, and the blade meets it, or the player beats it.
    case trickBegan(fish: Int, Trick)
    case parried(fish: Int, at: Vec)
    case trickBeaten(fish: Int, Trick)
    /// The blade was stopped by another trick than the little knife, or hit the
    /// rubber fish.
    case foiled(fish: Int, Trick, at: Vec)
    /// The blade sits between the fins until it is shaken free.
    case caught(fish: Int)
    /// A blow of the duel that was answered in time, 1 to 3.
    case clashed(fish: Int, at: Vec, blow: Int)
    /// It hung up and is gone.
    case sneakedOff(fish: Int)
    case toolPlaced(Tool, at: Vec)
    case toolGone(Prop)
    case toolStolen(Prop, by: Int)
    /// It cannot resist the bait.
    case nibbled(fish: Int, Prop)
    /// The salt or the lid cut its jump short, and it needs a moment longer.
    case stopped(fish: Int, Tool)
    /// The tongs hold it.
    case gripped(fish: Int)
    /// Somebody got it back on its feet.
    case healed(fish: Int, by: Int)
    /// Somebody saw the feint coming and told the others.
    case warned(fish: Int, by: Int)
    /// The boss is ready for this way of hitting now.
    case adapted(fish: Int, Technique?)
    /// The order of the customer was met, or can no longer be.
    case orderMet
    case orderBroken
    case toppingStolen(Topping, by: Int)
    case blocked(Topping)
    case broke(Topping)
    case won
    /// The fish got bored and left: a win without a chop.
    case spared
    /// No chops left.
    case lost
    /// Several misses in a row. The window is wider now; show the hint again.
    case needsHelp
}

public enum Nearly: Equatable, Sendable {
    /// Board units between the blade and the body.
    case gap(Double)
    /// Seconds after the fish could still be hit.
    case late(Double)
    /// Seconds before it could.
    case early(Double)
    /// Board units outside the middle line.
    case off(Double)

    /// The board is 40 cm wide.
    public static let millimetres = 0.4
    /// Further off than this is just a miss.
    static let farthest = 45.0
    static let longest = 0.30
}

/// Where and how a blade went through a body.
public struct Cut: Equatable, Sendable {
    /// -1 is the tail and 1 the nose.
    public var offset: Double
    /// The blade's lean seen from the body, in radians.
    public var lean: Double
    public var force: Chop.Force

    public init(offset: Double, lean: Double = 0, force: Chop.Force = .plain) {
        self.offset = offset
        self.lean = lean
        self.force = force
    }
}

/// One try at a level. The caller moves time with `step`.
public struct Game: Sendable {
    public let level: Level
    public let kit: Kit
    /// "Lì Đòn": no help, few chops, clever fish.
    public let isHard: Bool
    /// The player took the help offered after many losses.
    public let isAssisted: Bool
    /// Losses in a row on this level before this try.
    public let losses: Int
    /// 0 is no limit.
    public let chopLimit: Int
    /// The fish that came so far. A cut one stays in the list.
    public internal(set) var fish: [Fish] = []
    public internal(set) var toppings: [Topping] = []
    /// The fish that are being sliced now.
    public internal(set) var feasts: [Feast] = []
    /// What the player made of each fish so far.
    public private(set) var plates: [Feast.Plate] = []
    /// What is left of chopped toppings and fish.
    public internal(set) var pieces: [Piece] = []
    public internal(set) var effects = Effects()
    public internal(set) var knife = Knife(position: Board.centre)
    /// How often each tool can still be used.
    public internal(set) var tools: [Tool: Int] = [:]
    /// The tools that lie on the board.
    public internal(set) var props: [Prop] = []
    /// Put down with the next step.
    var placing: [(tool: Tool, place: Vec)] = []
    var propCount = 0
    /// Seconds since the first touch.
    public private(set) var elapsed = 0.0
    public private(set) var hasStarted = false
    public private(set) var isWon = false
    public private(set) var isLost = false
    /// Won without a chop.
    public private(set) var isSpared = false
    public private(set) var chops = 0
    /// Chops that count for the limit. Chopping a topping costs time, not these.
    public private(set) var spent = 0
    public private(set) var misses = 0
    /// Misses since the last hit.
    public private(set) var streak = 0
    public private(set) var worstStreak = 0
    public private(set) var score = 0
    /// Hits in a row. The points of a hit grow with it.
    public private(set) var combo = 0
    public private(set) var bestCombo = 0
    /// How often each technique worked.
    public private(set) var techniques: [Technique: Int] = [:]
    /// The toppings the player chopped, for the dish.
    public private(set) var chopped: [ToppingKind: Int] = [:]
    public private(set) var twins = 0
    /// The trick that came, and whether the player beat it.
    public private(set) var trick: Trick?
    public private(set) var beaten: Trick?
    private var trickPlan: TrickPlan?
    private var given = 0
    private var lotusPaid = 0
    private var wasMet = false
    private var wasBroken = false
    /// Who may come in place of a normal fish of its kind.
    public let guest: Guise?
    /// The guest, once it is cut.
    public private(set) var caught: Guise?
    /// Pieces that fish ate.
    public private(set) var eaten = 0
    /// Seconds before the first touch. They do not count as playing time.
    private var waited = 0.0
    /// How long the cook held back before the first chop.
    public private(set) var firstChop: Double?
    /// Every chop was on the left half of the board.
    public private(set) var isLeftOnly = true
    /// The hits still needed when the chops ran out.
    public var hitsMissing: Int {
        level.totalHits - fish.reduce(0) { $0 + $1.hitsTaken }
    }

    private var rng: SeededRandom
    var memory = Memory()
    private var comboLeft = 0.0
    private var nextFishIn = 0.0
    private var nextToppingIn = 2.0
    private var toppingCount = 0
    private var pieceCount = 0
    private var quietFor = 0.0
    private var saidSlow = false
    private var saidFew = false
    /// The player never sliced a fish before.
    private var isFirstFeast: Bool

    static let comboTime = 6.0
    static let mostCombo = 8
    /// Seconds without a single chop before the fish gives up on the player.
    static let spareTime = 60.0

    public var isOver: Bool { isWon || isLost }
    /// Nil when the level has no limit.
    public var chopsLeft: Int? { chopLimit > 0 ? max(0, chopLimit - spent) : nil }
    /// 1 to 3.
    public var multiplier: Double { 1 + 0.25 * Double(min(combo, Self.mostCombo)) }

    /// Losses in a row that make the next win a relief.
    static let manyLosses = 4

    public init(
        level: Level, seed: UInt64, kit: Kit = Kit(), hard: Bool = false, assisted: Bool = false, losses: Int = 0,
        guest: Guise? = nil, lastTrick: Trick? = nil, seenTricks: Set<Trick> = [], isFirstFeast: Bool = false, tools: [Tool] = []
    ) {
        var level = level
        if hard {
            level.smart = 1
            level.toppings += level.hardToppings
        }
        isAssisted = assisted && !hard
        self.losses = losses
        self.guest = guest
        self.isFirstFeast = isFirstFeast
        if isAssisted { level.window += Level.assistWindow }
        let limit = hard ? level.hardLimit : level.chopLimit
        let extra = limit > 0 && !hard ? kit.extraChops : 0
        chopLimit = (isAssisted ? Int(Double(limit) * Level.assistChops) : limit) + extra
        self.level = level
        self.kit = hard ? Kit() : kit
        isHard = hard
        rng = SeededRandom(seed: seed)
        // Its own dice, so the rest of a game is the same with and without one.
        var dice = SeededRandom(seed: seed ^ 0x5EED)
        trickPlan = TrickPlan.draw(for: level, last: lastTrick, seen: seenTricks, rng: &dice)
        // Hard mode is without any help.
        if !hard { for tool in Set(tools).sorted(by: { $0.rawValue < $1.rawValue }).prefix(Tool.most) { self.tools[tool] = tool.uses } }
        for index in 0..<min(level.atOnce, level.fish.count) {
            let share = (Double(index) + 0.5) / Double(level.atOnce)
            var fish = makeFish(at: Vec(Board.width * share, index % 2 == 0 ? 210 : 290))
            fish.becomeAlert(rng: &rng)
            self.fish.append(fish)
        }
        // Bowls are there from the start.
        for kind in level.toppings where kind.isSolid { addTopping(kind) }
        aimFish(0)
    }

    private func makeFish(at place: Vec) -> Fish {
        let spawn = level.fish[fish.count]
        var new = Fish(
            id: fish.count, kind: spawn.kind, hits: spawn.hits, position: place,
            heading: place.x > Board.width / 2 ? -1 : 1)
        // The guest is the last of its kind to come.
        if let guest, guest.kind == spawn.kind, level.fish.lastIndex(where: { $0.kind == spawn.kind }) == fish.count {
            new.guise = guest
        }
        new.role = level.roles[fish.count]
        return new
    }

    // MARK: The finger

    mutating func begin() { hasStarted = true }

    /// The finger came down there.
    public mutating func touch(at point: Vec) {
        placeKnife(point)
        knife.dragged = 0
        knife.speed = 0
    }

    /// The finger moved. The knife follows it unless the blade is coming down.
    public mutating func moveKnife(to point: Vec) {
        let old = knife.position
        placeKnife(point)
        knife.dragged += (knife.position - old).length
    }

    private mutating func placeKnife(_ point: Vec) {
        guard !isOver else { return }
        hasStarted = true
        if knife.isFalling { return }
        knife.position = Board.clamp(point)
    }

    public mutating func chop(at point: Vec) { chop(Chop(at: point)) }

    public mutating func chop(_ chop: Chop) {
        guard !isOver else { return }
        hasStarted = true
        var chop = chop
        chop.point = Board.clamp(chop.point)
        knife.queued = chop
    }

    // MARK: Time

    public mutating func step(_ dt: Double) -> [GameEvent] {
        guard !isOver else { return [] }
        var events = move(dt)
        watchOrder(&events)
        return events
    }

    private mutating func move(_ dt: Double) -> [GameEvent] {
        var events: [GameEvent] = []
        if hasStarted { passTime(dt, &events) } else { wait(dt, &events) }
        guard !isOver else { return events }
        effects.pass(dt)
        moveFish(dt, &events)
        moveToppings(dt, &events)
        moveTools(dt, &events)
        movePieces(dt)
        passFeasts(dt, &events)
        guard !isOver else { return events }
        if case .recovering(let remaining, let total) = knife.state {
            knife.state = remaining > dt ? .recovering(remaining: remaining - dt, total: total) : .ready
        }
        knife.speed = 0.5 * knife.speed + 0.5 * knife.dragged / max(dt, 1e-6)
        shakeFree(&events)
        knife.dragged = 0
        if !knife.isFalling { knife.fatigue = max(0, knife.fatigue - dt / Knife.restTime) }
        var fallen = false
        if case .falling(let remaining, let total) = knife.state {
            knife.state = .falling(remaining: remaining - dt, total: total)
            fallen = remaining - dt <= 0
        } else if knife.state == .ready, let chop = knife.queued, chopsLeft != 0 || feast(near: chop) != nil {
            start(chop, &events)
        }
        aimFish(dt)
        if let chop = knife.chop, knife.isFalling { scareFish(with: chop, &events) } else { feint(&events) }
        if fallen { landBlade(&events) }
        return events
    }

    private mutating func start(_ chop: Chop, _ events: inout [GameEvent]) {
        knife.queued = nil
        knife.position = chop.point
        knife.angle = chop.angle
        knife.chop = chop
        knife.chop?.half = kit.blade + (chop.force == .heavy ? 15 : 0)
        knife.scared = false
        let isSlicing = feast(near: chop) != nil
        // Slicing is no work. Wild chopping is.
        if !isSlicing { knife.fatigue = min(1, knife.fatigue + Kit.effort(chop.force)) }
        let time = kit.fall(chop.force) * (isSlicing ? Feast.haste.fall : 1 + Knife.slowest.fall * knife.tiredness)
        knife.state = .falling(remaining: time, total: time)
        chops += 1
        spent += 1
        if firstChop == nil { firstChop = waited + elapsed }
        if chop.point.x > Board.width / 2 { isLeftOnly = false }
        quietFor = 0
        events.append(.chopStarted(chop))
    }

    /// Nobody touched the board yet. In the first levels a new player may just
    /// be reading, so there it means nothing.
    private mutating func wait(_ dt: Double, _ events: inout [GameEvent]) {
        waited += dt
        if waited >= Self.spareTime, level.id >= 3 { spare(&events) }
    }

    private mutating func spare(_ events: inout [GameEvent]) {
        isWon = true
        isSpared = true
        if let one = fish.first { events.append(.teased(fish: one.id, .spared, nil, number: 0)) }
        events += [.spared, .won]
    }

    private mutating func passTime(_ dt: Double, _ events: inout [GameEvent]) {
        elapsed += dt
        quietFor += dt
        if combo > 0 {
            comboLeft -= dt
            if comboLeft <= 0 { loseCombo(&events) }
        }
        if feasts.isEmpty, fish.count < level.fish.count, fish.count(where: { !$0.isCut }) < level.atOnce {
            nextFishIn -= dt
            if nextFishIn <= 0 { addFish(&events) }
        }
        if chops == 0, waited + elapsed >= Self.spareTime, !level.isPractice { return spare(&events) }
        if !saidSlow, elapsed > 45, !level.isPractice, let joker = joker(near: knife.position) {
            saidSlow = true
            events.append(.teased(fish: joker, .slow, .yawn, number: Int(elapsed)))
        }
        if chopsLeft == 0, !knife.isFalling, feasts.isEmpty {
            // The last blade has landed and it was not enough.
            isLost = true
            if let joker = fish.first(where: { !$0.isCut }) {
                events.append(.teased(fish: joker.id, hitsMissing == 1 ? .close : .lost, .dance, number: hitsMissing))
            }
            events.append(.lost)
        }
    }

    private mutating func addFish(_ events: inout [GameEvent]) {
        nextFishIn = 0.7
        // From the side with fewer fish.
        let middle = fish.filter { !$0.isCut }.map(\.position.x).first ?? knife.position.x
        let isLeft = middle > Board.width / 2
        let place = Vec(isLeft ? 210 : 790, .random(in: 130...330, using: &rng))
        var new = makeFish(at: place)
        new.becomeAlert(rng: &rng)
        new.heading = isLeft ? 1 : -1
        new.phase = .entering(from: Vec(isLeft ? -260 : Board.width + 260, place.y), elapsed: 0)
        fish.append(new)
        events.append(.entered(fish: new.id))
    }

    // MARK: Fish

    private func surroundings(for index: Int) -> Surroundings {
        var world = Surroundings(
            knife: knife.position, isOily: isSlippery, speed: level.speed * effects.speed)
        let me = fish[index].position
        for topping in toppings {
            if topping.kind == .garlic { world.smells.append(topping.position) }
            if topping.kind.isShelter {
                world.shelter = topping.position
            } else if !topping.kind.isSolid, topping.kind != .golden, topping.kind != .garlic, (topping.position - me).length < 420,
                (topping.position - knife.position).length > 160
            {
                world.loot = topping.position
            }
        }
        for prop in props {
            if prop.tool == .salt { world.salts.append(prop.position) }
            if prop.tool == .lid { world.walls.append(prop.position) }
        }
        if fish[index].role == .coward {
            let friends = fish.indices.filter { $0 != index && !fish[$0].isCut }.map { fish[$0].position }
            world.shelter = friends.min { ($0 - me).length < ($1 - me).length }
        }
        for (i, other) in fish.enumerated() where i != index {
            switch other.phase {
            case .cut: break
            case .dodging(let plan, _, _): world.others.append(plan.landing)
            default: world.others.append(other.position)
            }
        }
        return world
    }

    private mutating func aimFish(_ dt: Double) {
        for i in fish.indices {
            switch fish[i].phase {
            case .alert, .pretending, .charging: break
            case .tricking(_, let elapsed) where elapsed < Trick.tell: break
            default: continue
            }
            let world = surroundings(for: i)
            fish[i].thinkIn -= dt
            // Once the blade moves, the fish does what it showed.
            if fish[i].thinkIn <= 0, !knife.isFalling {
                fish[i].thinkIn = 0.25
                fish[i].think(world, level: level, memory: memory)
            }
            let (plan, heading) = fish[i].plan(fish[i].plan.style, world)
            fish[i].plan = plan
            fish[i].heading = heading
        }
    }

    /// An alert fish never stays under a falling blade.
    private mutating func scareFish(with chop: Chop, _ events: inout [GameEvent]) {
        for i in fish.indices where fish[i].isWatching && fish[i].isThreatened(by: chop) {
            if case .pretending = fish[i].phase { tease(i, .fooled, .tongue, &events) }
            fish[i].startDodge()
            knife.scared = true
            events.append(.dodged(fish: fish[i].id, fish[i].plan.style))
        }
    }

    /// The knife rushes at a fish and does not chop.
    private mutating func feint(_ events: inout [GameEvent]) {
        guard knife.speed > 1500 else { return }
        for i in fish.indices where fish[i].isNear(knife.position) {
            // It swings at a blade that never comes.
            if case .tricking(.parry, let elapsed) = fish[i].phase, elapsed >= Trick.tell { beat(i, .parry, &events) }
        }
        for i in fish.indices where fish[i].phase == .alert && fish[i].isNear(knife.position) && fish[i].calmFor > 0.25 {
            fish[i].feintsSeen += 1
            fish[i].calmFor = 0
            if let guardian = helper(.lookout, for: i) {
                events.append(.warned(fish: fish[i].id, by: fish[guardian].id))
                continue
            }
            guard fish[i].feintsSeen <= kit.feints || level.smart < 0.3, fish[i].counter != .feint else {
                tease(i, .feint, .mimic, &events)
                continue
            }
            fish[i].startDodge()
            fish[i].wasFeinted = true
            events += [.startled(fish: fish[i].id), .dodged(fish: fish[i].id, fish[i].plan.style)]
        }
    }

    private mutating func moveFish(_ dt: Double, _ events: inout [GameEvent]) {
        for i in fish.indices {
            if fish[i].isOpen {
                fish[i].closedFor = 0
                fish[i].openSpot = fish[i].position
                fish[i].openAngle = fish[i].angle
            } else {
                fish[i].closedFor += dt
            }
            switch fish[i].phase {
            case .cut: break
            case .entering(let from, let before):
                enter(i, from: from, elapsed: before + dt)
            case .alert:
                watch(i, dt, &events)
            case .pretending(let ruse, let remaining):
                fish[i].phase = remaining > dt ? .pretending(ruse, remaining: remaining - dt) : .alert
            case .dodging(let plan, _, let before):
                if fish[i].continueDodge(dt) {
                    land(i, plan, &events)
                } else if let second = plan.second {
                    let stops = [plan.first.duration, plan.third == nil ? -1 : plan.first.duration + second.duration]
                    if stops.contains(where: { before < $0 && before + dt >= $0 }) {
                        events.append(.touched(fish: fish[i].id))
                    }
                }
            case .dizzy(let remaining, let total):
                if remaining > dt {
                    fish[i].phase = .dizzy(remaining: remaining - dt, total: total)
                } else {
                    alert(i)
                }
            case .showingOff(let remaining, let total):
                if remaining > dt {
                    fish[i].phase = .showingOff(remaining: remaining - dt, total: total)
                } else {
                    alert(i)
                }
            case .sulking(let remaining):
                if remaining > dt { fish[i].phase = .sulking(remaining: remaining - dt) } else { alert(i) }
            case .stunned(let remaining):
                if remaining > dt { fish[i].phase = .stunned(remaining: remaining - dt) } else { alert(i) }
            case .tricking(let trick, let elapsed):
                play(i, trick, elapsed, dt, &events)
            case .charging(let remaining, let total):
                if remaining > dt {
                    fish[i].phase = .charging(remaining: remaining - dt, total: total)
                } else {
                    alert(i)
                    fish[i].chargeIn = 6
                    effects.wild = max(effects.wild, 2.5)
                    events.append(.quake(fish: fish[i].id))
                    sweepToppings(&events)
                }
            }
        }
    }

    private mutating func enter(_ i: Int, from: Vec, elapsed: Double) {
        let home = Vec(from.x < 0 ? 210 : 790, from.y)
        let p = min(1, elapsed / Fish.enterTime)
        fish[i].position = from + (home - from) * p
        fish[i].height = 4 * 80 * p * (1 - p)
        if p < 1 { fish[i].phase = .entering(from: from, elapsed: elapsed) } else { alert(i) }
    }

    private mutating func alert(_ i: Int) {
        fish[i].becomeAlert(rng: &rng)
        if fish[i].isTired, fish[i].stamina > 1.5 { fish[i].mood = .calm }
        if streak >= 3, fish[i].mood == .calm { fish[i].mood = .cheeky }
        if isLastHit(i), !fish[i].hasTricked, level.smart >= 0.4 {
            // The very last hit of a level has one more trick up its sleeve.
            fish[i].hasTricked = true
            fish[i].phase = .pretending(.halves, remaining: Fish.pretendTime * 1.3)
        } else if rng.chance(level.lure), !fish[i].isTired {
            fish[i].phase = .pretending(Ruse.allCases.randomElement(using: &rng)!, remaining: Fish.pretendTime)
        } else if rng.chance(level.bluff), !fish[i].isTired {
            fish[i].fakeLeft = 0.55
        }
    }

    private func isLastHit(_ i: Int) -> Bool {
        fish.count == level.fish.count && fish[i].hitsLeft == 1 && fish.count(where: { !$0.isCut }) == 1
    }

    /// Nothing threatens it: it rests, bluffs, gets ideas, or gets bored.
    private mutating func watch(_ i: Int, _ dt: Double, _ events: inout [GameEvent]) {
        fish[i].stamina = min(Fish.stamina, fish[i].stamina + dt * 1.4)
        if fish[i].isTired, fish[i].stamina > 2.5 { fish[i].mood = .calm }
        if fish[i].fakeLeft > 0 {
            fish[i].fakeLeft -= dt
            let way = fish[i].plan.first.to - fish[i].position
            fish[i].fake = fish[i].fakeLeft > 0 ? way * -1 : nil
        }
        guard hasStarted else { return }
        fish[i].calmFor += dt
        if begins(i) {
            trickPlan?.isDone = true
            trick = trickPlan?.trick
            fish[i].phase = .tricking(trickPlan!.trick, elapsed: 0)
            fish[i].fake = nil
            events.append(.trickBegan(fish: fish[i].id, trickPlan!.trick))
            tease(i, trick == .parry ? .parry : .trick, nil, &events)
            return
        }
        if fish[i].calmFor > 1.4, fish[i].calmFor - dt <= 1.4 { eat(i, &events) }
        if fish[i].role == .bully, fish[i].calmFor > 1, fish[i].calmFor - dt <= 1, snatch(i, &events) { tease(i, .steal, nil, &events) }
        if fish[i].bossPhase == 2 {
            fish[i].chargeIn -= dt
            if fish[i].chargeIn <= 0 {
                fish[i].phase = .charging(remaining: Fish.chargeTime, total: Fish.chargeTime)
                events.append(.charging(fish: fish[i].id))
                return
            }
        }
        // Showing off is a chance for a player who waits, twice for each fish.
        let patience = streak >= 3 ? 1.3 : 2.6
        if chops > 0, level.smart >= 0.2, fish[i].showOffs < 2, fish[i].calmFor > patience, quietFor > patience {
            fish[i].showOffs += 1
            fish[i].phase = .showingOff(
                remaining: Fish.showOffTime + kit.charm, total: Fish.showOffTime + kit.charm)
            let antic = [Antic.turn, .dance, .faint, .yawn].randomElement(using: &rng)
            tease(i, .bored, antic, &events)
        }
    }

    // MARK: Tricks

    /// A calm moment, enough chops left to answer, and no other excitement.
    private func begins(_ i: Int) -> Bool {
        guard let plan = trickPlan, !plan.isDone, fish[i].calmFor > 0.3, chopsLeft ?? 9 > (plan.trick.isBoss ? Trick.blows : 1), !knife.isFalling, knife.queued == nil,
            (fish[i].kind == .ho) == plan.trick.isBoss, !fish[i].isTired, feasts.isEmpty
        else { return false }
        return level.totalHits - hitsMissing >= plan.after
    }

    private mutating func beat(_ i: Int, _ trick: Trick, _ events: inout [GameEvent]) {
        beaten = trick
        fish[i].dropProps()
        fish[i].isStumped = true
        let opening = trick == .duel ? 1.6 : Trick.opening
        fish[i].phase = .dizzy(remaining: opening, total: opening)
        events.append(.trickBeaten(fish: fish[i].id, trick))
        award(Trick.points, at: fish[i].position, &events)
        tease(i, trick == .parry ? .disarmed : .outwitted, nil, &events)
    }

    /// One step of a trick, up to its end.
    private mutating func play(_ i: Int, _ trick: Trick, _ before: Double, _ dt: Double, _ events: inout [GameEvent]) {
        let since = before + dt - Trick.tell
        fish[i].phase = .tricking(trick, elapsed: before + dt)
        guard since >= 0 else { return }
        fish[i].height = trick.height(since)
        let xs = Board.xRange(for: fish[i].kind)
        if since < dt {
            // The props come out.
            let side = fish[i].position.x < Board.width / 2 ? 1.0 : -1.0
            if trick == .boat { fish[i].heading = side }
            if trick == .decoy {
                fish[i].decoy = fish[i].position
                fish[i].position.x = xs.clamp(fish[i].position.x + side * (fish[i].kind.halfLength * 2 + 70))
            }
        }
        if trick == .boat {
            fish[i].position.x = xs.clamp(fish[i].position.x + fish[i].heading * 230 * dt)
            if fish[i].position.x == xs.lowerBound || fish[i].position.x == xs.upperBound { fish[i].heading *= -1 }
        }
        guard since >= trick.hold else { return }
        switch trick {
        case .umbrella where !fish[i].isWarned:
            // Whoever waited finds it wrapped up in its umbrella.
            beat(i, trick, &events)
        case .phone:
            alert(i)
            fish[i].stamina = Fish.stamina
            let (plan, heading) = fish[i].plan(fish[i].kind.signature, surroundings(for: i))
            (fish[i].plan, fish[i].heading) = (plan, heading)
            fish[i].startDodge()
            loseCombo(&events)
            events += [.sneakedOff(fish: fish[i].id), .dodged(fish: fish[i].id, plan.style)]
        case .thief:
            loseCombo(&events)
            alert(i)
        default: alert(i)
        }
    }

    /// The finger pulls at a blade that sits between two fins.
    private mutating func shakeFree(_ events: inout [GameEvent]) {
        for i in fish.indices {
            guard let shaken = fish[i].shaken, case .tricking(.clamp, _) = fish[i].phase else { continue }
            fish[i].shaken = shaken + knife.dragged
            if shaken + knife.dragged >= Trick.shake { beat(i, .clamp, &events) }
        }
    }

    /// How a blade meets a trick. True when it is dealt with.
    private mutating func meet(_ i: Int, _ trick: Trick, _ since: Double, _ chop: Chop, _ events: inout [GameEvent]) -> Bool {
        let tolerance = level.tolerance(for: fish[i].kind) * kit.aim
        let id = fish[i].id
        guard let offset = fish[i].contact(with: chop, tolerance: tolerance).offset else {
            guard let decoy = fish[i].decoy, fish[i].contact(with: chop, tolerance: tolerance, at: decoy).offset != nil else { return false }
            events.append(.foiled(fish: id, trick, at: chop.point))
            tease(i, .foiled, nil, &events)
            return true
        }
        switch trick.answer(to: chop.force, at: offset, since: since) {
        case .open, .away: return false
        case .beaten: beat(i, trick, &events)
        case .stopped where trick == .parry:
            events.append(.parried(fish: id, at: chop.point))
            tease(i, .parried, nil, &events)
        case .stopped where trick == .clamp:
            // Once caught, the blade only wants to be shaken: more chops are free.
            if fish[i].shaken != nil { spent -= 1 } else { events.append(.caught(fish: id)) }
            fish[i].shaken = fish[i].shaken ?? 0
        case .stopped where trick == .duel && Trick.isGlint(since):
            fish[i].blows += 1
            spent -= 1
            events.append(.clashed(fish: id, at: chop.point, blow: fish[i].blows))
            if fish[i].blows >= Trick.blows { beat(i, trick, &events) }
        case .stopped:
            events.append(.foiled(fish: id, trick, at: chop.point))
            tease(i, .foiled, nil, &events)
        }
        return true
    }

    // MARK: The order

    private mutating func watchOrder(_ events: inout [GameEvent]) {
        let state = orderState
        if !state.isLimit, state.isMet, !wasMet {
            wasMet = true
            events.append(.orderMet)
        }
        if state.isBroken, !wasBroken {
            wasBroken = true
            events.append(.orderBroken)
        }
    }

    private mutating func land(_ i: Int, _ plan: DodgePlan, _ events: inout [GameEvent]) {
        let id = fish[i].id
        if plan.style == .grab { steal(i, &events) }
        if fish[i].isWarned {
            alert(i)
            events.append(.woke(fish: id))
            tease(i, .woke, .tongue, &events)
            return
        }
        var window = level.dizzyWindow(streak: streak, isHard: isHard)
        if fish[i].isTired { window *= 1.25 }
        // It has seen this trick three times now.
        if level.smart >= 0.5, memory.isStuck { window *= 0.85 }
        events.append(.landed(fish: id))
        let xs = Board.xRange(for: fish[i].kind, angle: plan.angle)
        if fish[i].counter != .corner, fish[i].position.x <= xs.lowerBound + 1 || fish[i].position.x >= xs.upperBound - 1 || isAtLid(fish[i]) {
            fish[i].isCornered = true
            window += 0.12 + kit.stagger
            events.append(.cornered(fish: id))
        }
        if effects.slime > 0 { window += 0.08 }
        // Salt in the eyes, or a bump on the head.
        if let tool = plan.stopper {
            window += tool.stop
            fish[i].stamina -= 1
            events.append(.stopped(fish: id, tool))
        }
        // Nothing to push off from on a dry board, least of all for one that slides.
        if effects.dry > 0 { window += level.oily || fish[i].kind == .loc ? Tool.dry * 2 : Tool.dry }
        if let t = toppings.firstIndex(where: { $0.kind == .noodles && isUnder(fish[i], $0) }) {
            window += 0.3 + kit.stagger
            events.append(.tangled(fish: id, toppings.remove(at: t)))
        }
        if fish[i].isSneezy {
            fish[i].isSneezy = false
            window += 0.25 + kit.stagger
            events.append(.sneezed(fish: id))
        }
        window = teamWindow(i, window, &events)
        // Ready for slow and for long blows: up again as soon as is fair.
        if fish[i].counter == .heavy || fish[i].counter == .slice { window = max(Fish.leastWindow, window * 0.87) }
        fish[i].phase = .dizzy(remaining: window, total: window)
    }

    private func isAtLid(_ one: Fish) -> Bool {
        props.contains {
            $0.tool == .lid && abs($0.position.x - one.position.x) <= one.kind.halfLength + 41
                && abs($0.position.y - one.position.y) < Tool.lid.reach
        }
    }

    var isSlippery: Bool { (level.oily || effects.isSlippery) && effects.dry == 0 }

    private func isUnder(_ fish: Fish, _ topping: Topping) -> Bool {
        let away = topping.position - fish.position
        return abs(away.x) < fish.kind.halfLength + topping.kind.halfWidth * 0.4
            && abs(away.y) < fish.kind.halfHeight + topping.kind.halfHeight * 0.4
    }

    // MARK: Toppings

    private mutating func addTopping(_ kind: ToppingKind) {
        // The first free place out of a few random ones.
        for _ in 0..<12 {
            let place = Vec(.random(in: 90...910, using: &rng), .random(in: 60...400, using: &rng))
            let isFree =
                fish.allSatisfy { one in
                    if one.isCut { return true }
                    let away = one.position - place
                    return abs(away.x) > one.kind.halfLength + kind.halfWidth + 30
                        || abs(away.y) > one.kind.halfHeight + kind.halfHeight + 25
                } && toppings.allSatisfy { ($0.position - place).length > 150 }
            guard isFree else { continue }
            toppings.append(Topping(id: toppingCount, kind: kind, position: place, home: place))
            toppingCount += 1
            return
        }
    }

    private mutating func moveToppings(_ dt: Double, _ events: inout [GameEvent]) {
        for i in toppings.indices.reversed() {
            toppings[i].age += dt
            toppings[i].roll(dt)
            if toppings[i].kind == .golden, toppings[i].age > Topping.goldenStay {
                events.append(.toppingLeft(toppings.remove(at: i)))
            } else if level.movingBowl, toppings[i].kind == .bowl {
                // A triangle wave: 4 seconds there and back.
                let turn = (toppings[i].age / 4).truncatingRemainder(dividingBy: 1)
                let shift = (turn < 0.5 ? turn : 1 - turn) * 4 - 1
                toppings[i].position.x = (100...900).clamp(toppings[i].home.x + shift * 130)
            }
        }
        pushToppings(&events)
        guard hasStarted, !level.toppings.isEmpty else { return }
        nextToppingIn -= dt
        guard nextToppingIn <= 0 else { return }
        nextToppingIn = .random(in: 3.5...5.5, using: &rng)
        guard toppings.count < Topping.most else { return }
        let missing = level.toppings.filter { kind in !toppings.contains { $0.kind == kind } }
        // The golden scale: one time in fourteen, on every board with toppings.
        let kind = rng.chance(0.07 + kit.luck) ? .golden : missing.randomElement(using: &rng)
        if let kind {
            let before = toppings.count
            addTopping(kind)
            if toppings.count > before { events.append(.toppingCame(toppings[before].id)) }
        }
    }

    /// A sliding fish takes loose toppings along, and stops at a bowl.
    private mutating func pushToppings(_ events: inout [GameEvent]) {
        for i in fish.indices {
            guard case .dodging(let plan, let from, let clock) = fish[i].phase, fish[i].height == 0, clock > 0,
                plan.style == .slide || plan.style == .skid || plan.style == .surge
            else { continue }
            let kind = fish[i].kind
            for t in toppings.indices {
                let away = toppings[t].position - fish[i].position
                let reach = kind.halfLength + toppings[t].kind.halfWidth * 0.6
                guard abs(away.x) < reach, abs(away.y) < kind.halfHeight + toppings[t].kind.halfHeight * 0.5 else { continue }
                let side = away.x >= 0 ? 1.0 : -1.0
                if toppings[t].kind.isSolid {
                    // Only when it runs into it, not when it starts beside it.
                    // And never under the blade it ran from.
                    let off = fish[i].position - knife.position
                    let isUnder = knife.isFalling && abs(off.x) < kind.halfLength + 15 && abs(off.y) < kind.halfHeight + 45
                    guard (fish[i].position.x - from.x) * side > 40, !isUnder else { continue }
                    var short = plan
                    short.first = .init(to: fish[i].position, duration: 0.001, height: 0)
                    short.second = nil
                    short.third = nil
                    fish[i].phase = .dodging(plan: short, from: fish[i].position, elapsed: 0)
                    events.append(.blocked(toppings[t]))
                    break
                }
                if toppings[t].kind == .tofu {
                    events.append(.toppingMashed(toppings.remove(at: t)))
                    break
                }
                toppings[t].position.x = (40...960).clamp(fish[i].position.x + side * reach)
                if toppings[t].kind == .cucumber { toppings[t].velocity = Vec(side * 420, 0) }
            }
        }
    }

    private mutating func steal(_ i: Int, _ events: inout [GameEvent]) {
        guard let t = toppings.firstIndex(where: { !$0.kind.isSolid && ($0.position - fish[i].position).length < 90 })
        else { return }
        let topping = toppings.remove(at: t)
        fish[i].loot = topping.kind
        events.append(.toppingStolen(topping, by: fish[i].id))
        tease(i, .steal, nil, &events)
    }

    private mutating func sweepToppings(_ events: inout [GameEvent]) {
        for topping in toppings { events.append(.toppingLeft(topping)) }
        toppings = []
    }

    /// What is round or alive does not wait for the next chop.
    private mutating func shy(from chop: Chop) {
        for t in toppings.indices where [.cucumber, .shrimp].contains(toppings[t].kind) {
            let away = toppings[t].position - chop.point
            guard away.length < 190 else { continue }
            toppings[t].velocity =
                toppings[t].kind == .cucumber
                ? Vec(0, away.y >= 0 ? 330 : -330) : away * (560 / max(away.length, 1))
        }
    }

    /// Left in peace, a fish helps itself to a piece beside it.
    private mutating func eat(_ i: Int, _ events: inout [GameEvent]) {
        let reach = fish[i].kind.halfLength + 90
        guard let p = pieces.firstIndex(where: { $0.stuff.topping != nil && ($0.middle - fish[i].position).length < reach }) else { return }
        eaten += 1
        events.append(.ate(fish: fish[i].id, pieces.remove(at: p)))
    }

    // MARK: Pieces

    private mutating func newPiece(_ stuff: Stuff, _ outline: [Vec], faces: [(Vec, Vec)], at place: Vec, angle: Double = 0) -> Piece {
        pieceCount += 1
        return Piece(id: pieceCount, stuff: stuff, outline: outline, faces: faces, position: place, angle: angle)
    }

    /// Two pieces out of one, exactly where the blade went. Nil when it did not
    /// go all the way; then the piece may have a new notch.
    private mutating func slice(_ piece: Piece, _ chop: Chop, isThrough: Bool = false, _ events: inout [GameEvent]) -> [Piece]? {
        switch Shape.slice(piece, by: chop, isThrough: isThrough) {
        case .scraped: return nil
        case .partly(let notch):
            var piece = piece
            piece.notches.append(notch)
            events.append(.notched(piece))
            return [piece]
        case .through(let left, let right, let face):
            return [left, right].map { outline in
                var part = newPiece(piece.stuff, outline, faces: piece.faces + [face], at: piece.position, angle: piece.angle)
                Physics.part(&part, from: piece, by: chop, face: face, weight: kit.blade / Chop.halfBlade)
                return part
            }
        }
    }

    /// Cuts the pieces under the blade once more. Returns whether there were any.
    private mutating func cutPieces(_ chop: Chop, _ events: inout [GameEvent]) -> Bool {
        var wasCut = false
        for piece in pieces where piece.isTouched(by: chop) {
            let feast = feasts.firstIndex { $0.fish == piece.stuff.fish }
            guard let i = pieces.firstIndex(where: { $0.id == piece.id }) else { continue }
            if piece.share > Piece.crumb, let parts = slice(piece, chop, &events) {
                pieces.replaceSubrange(i...i, with: parts)
                if parts.count > 1 {
                    if let feast { feasts[feast].cuts += 1 }
                    if piece.stuff.topping == .lotus, lotusPaid < 8 {
                        lotusPaid += 1
                        award(15, at: piece.place, &events)
                    }
                    events.append(.pieceGone(piece, into: parts.map(\.id)))
                }
                wasCut = true
            } else if let feast {
                // Mashed: it is on the fish, but it makes the plate ugly.
                feasts[feast].ragged += 1
                wasCut = true
            }
        }
        return wasCut
    }

    private mutating func movePieces(_ dt: Double) {
        guard pieces.contains(where: \.isMoving) else { return }
        let walls = toppings.filter(\.kind.isSolid).map(Wall.init)
        Physics.step(&pieces, dt, slip: isSlippery ? 0.45 : 1, walls: walls)
    }

    /// After the end nothing is decided any more, but the slices still come to rest.
    public mutating func settle(_ dt: Double) {
        if isOver { movePieces(dt) }
    }

    // MARK: The feast

    /// The fish being sliced that this chop is meant for.
    private func feast(near chop: Chop) -> Int? {
        feasts.first { feast in
            pieces.contains { $0.stuff.fish == feast.fish && ($0.place - chop.point).length < Feast.reach + $0.radius }
        }?.fish
    }

    /// The last hit goes all the way through, and then it is the player's turn.
    private mutating func open(_ fish: Fish, angle: Double, _ chop: Chop, isPerfect: Bool, _ events: inout [GameEvent]) {
        let stuff = Stuff.fish(fish.id, fish.kind, heading: fish.heading)
        let body = newPiece(stuff, stuff.outline, faces: [], at: fish.position, angle: angle)
        pieces += slice(body, chop, isThrough: true, &events) ?? [body]
        let usual =
            Feast.time + (isPerfect ? 0.35 : 0) + (chop.force == .heavy ? 0.2 : 0) + (fish.kind == .ho ? 0.5 : 0)
            + kit.stagger + kit.patience * 0.1
        let time = isFirstFeast ? max(usual, Feast.firstTime) : usual
        isFirstFeast = false
        feasts.append(Feast(fish: fish.id, remaining: time, total: time))
    }

    private mutating func passFeasts(_ dt: Double, _ events: inout [GameEvent]) {
        for i in feasts.indices.reversed() {
            feasts[i].remaining -= dt
            // A blade on its way still counts.
            if feasts[i].remaining <= 0, !knife.isFalling { serve(i, &events) }
        }
    }

    private mutating func spoil(_ id: Int, _ events: inout [GameEvent]) {
        guard let i = feasts.firstIndex(where: { $0.fish == id }) else { return }
        feasts[i].isSpoiled = true
        events.append(.feastSpoiled(fish: id))
        serve(i, &events)
    }

    private mutating func serve(_ i: Int, _ events: inout [GameEvent]) {
        let feast = feasts.remove(at: i)
        let plate = Feast.Plate(
            areas: pieces.filter { $0.stuff.fish == feast.fish }.map(\.area), ragged: feast.ragged, isSpoiled: feast.isSpoiled)
        plates.append(plate)
        nextFishIn = 0.35
        if plate.points > 0, let one = fish.first(where: { $0.id == feast.fish }) { award(plate.points, at: one.position, &events) }
        events.append(.served(fish: feast.fish, plate))
        checkWin(&events)
        // The board is free for the next fish. The last one stays to be looked at.
        if !isWon { pieces.removeAll { $0.stuff.fish == feast.fish } }
    }

    /// More chops while a tough fish is pinned. A second one well away from the
    /// first goes a layer deeper; beside it, it only makes a mess.
    private mutating func follow(_ i: Int, with chop: Chop, _ remaining: Double, _ events: inout [GameEvent]) -> Bool? {
        let tolerance = level.tolerance(for: fish[i].kind) * kit.aim
        guard case .hit(let offset, let lean, _) = fish[i].contact(with: chop, tolerance: tolerance) else { return nil }
        guard fish[i].wounds.count < Fish.mostWounds, fish[i].wounds.allSatisfy({ abs($0 - offset) >= Fish.woundGap }) else { return false }
        fish[i].wounds.append(offset)
        let cut = Cut(offset: offset, lean: lean, force: chop.force)
        award(50, at: fish[i].position, &events)
        // The last layer is only for a blow at an open fish.
        if fish[i].hitsLeft > 1 {
            let phase = fish[i].bossPhase
            fish[i].hitsLeft -= 1
            if fish[i].bossPhase != phase {
                events.append(.bossPhase(fish: fish[i].id, fish[i].bossPhase))
                sweepToppings(&events)
                adapt(i, &events)
            }
        }
        events.append(.hit(fish: fish[i].id, hitsLeft: fish[i].hitsLeft, cut))
        return true
    }

    /// The effect of a chopped topping.
    private mutating func use(_ topping: Topping, _ chop: Chop, _ events: inout [GameEvent]) {
        chopped[topping.kind, default: 0] += 1
        if topping.kind.makesPieces {
            let whole = newPiece(.topping(topping.kind), topping.kind.outline, faces: [], at: topping.position)
            pieces += slice(whole, chop, &events) ?? [whole]
        }
        events.append(.toppingChopped(topping))
        let lasts = topping.kind.lasts
        switch topping.kind {
        case .chilli: effects.wild = lasts
        case .ice: effects.cold = lasts
        case .onion: effects.tears = lasts
        case .lime:
            effects.juice = lasts
            effects.juiceSpot = topping.position
        case .sauce:
            effects.spill = lasts
            loseCombo(&events)
            if let joker = joker(near: topping.position) { tease(joker, .spill, .dance, &events) }
        case .herbs: raiseCombo()
        case .pepper:
            for i in fish.indices where !fish[i].isCut && (fish[i].position - topping.position).length < 330 {
                fish[i].isSneezy = true
            }
        case .okra: effects.slime = lasts
        case .taro: effects.soak()
        case .lemongrass: effects.scent = lasts
        case .shallot:
            effects.tears = max(effects.tears, lasts)
            raiseCombo()
        case .egg:
            effects.spill = max(effects.spill, lasts)
            loseCombo(&events)
        case .mushroom where given < Topping.mostGiven && chopLimit > 0:
            given += 1
            spent -= 1
            events.append(.chopGiven)
        case .coconut: effects.cold = lasts
        case .pineapple: if chop.force == .heavy { sweeten(topping.position, &events) }
        case .bowl, .chopsticks, .golden, .tomato, .cucumber, .carrot, .lotus, .tofu, .garlic, .mushroom, .shrimp, .noodles: break
        }
        if !topping.kind.isTrap, rng.chance(0.4), let joker = joker(near: topping.position) {
            tease(joker, .salad, .munch, &events)
        }
        let points = topping.kind.traits.points
        if points > 0, chopped.values.reduce(0, +) <= Topping.mostPaid { award(points, at: topping.position, &events) }
    }

    /// The nearest calm fish forgets everything and licks the juice.
    private mutating func sweeten(_ place: Vec, _ events: inout [GameEvent]) {
        let calm = fish.indices.filter { fish[$0].phase == .alert && (fish[$0].position - place).length < 480 }
        guard let i = calm.min(by: { (fish[$0].position - place).length < (fish[$1].position - place).length }) else { return }
        let time = Fish.showOffTime + 0.2 + kit.charm
        fish[i].phase = .showingOff(remaining: time, total: time)
        tease(i, .steal, .munch, &events)
    }

    // MARK: The blade

    private mutating func landBlade(_ events: inout [GameEvent]) {
        guard let chop = knife.chop else { return }
        let feast = self.feast(near: chop)
        /// The blade sits in something hard and comes out slowly.
        var isStuck = false
        defer {
            // Quick when a feast goes on, or has just begun.
            let rest = kit.recover(chop.force) * (self.feast(near: chop) == nil ? 1 + Knife.slowest.recover * knife.tiredness : Feast.haste.recover)
            knife.state = .recovering(remaining: rest + (isStuck ? 0.14 : 0), total: rest)
            shy(from: chop)
        }

        // Bowls first: they stop the blade.
        let touched = toppings.filter { $0.isTouched(by: chop) }
        for topping in touched where topping.kind.isSolid {
            if chop.force == .heavy || kit.breaks {
                if topping.kind == .coconut, !topping.isNotched {
                    notch(topping, &events)
                    isStuck = true
                    continue
                }
                toppings.removeAll { $0.id == topping.id }
                events.append(.broke(topping))
                if topping.kind.makesPieces { use(topping, chop, &events) } else { award(20, at: topping.position, &events) }
            } else {
                events.append(.blocked(topping))
                if let joker = joker(near: chop.point) { tease(joker, .bowl, .slap, &events) }
                if let feast = self.feast(near: chop) {
                    spent -= 1
                    spoil(feast, &events)
                } else {
                    miss(chop, &events)
                }
                return
            }
        }
        // The old pieces first, so a fresh cut is not cut twice.
        let sliced = cutPieces(chop, &events)
        let didCook = sliced || !touched.isEmpty
        for topping in touched where !topping.kind.isSolid {
            if topping.kind.traits.grip == .firm, !topping.isNotched, chop.force != .heavy, !kit.breaks {
                notch(topping, &events)
                isStuck = true
                continue
            }
            toppings.removeAll { $0.id == topping.id }
            use(topping, chop, &events)
        }
        while pieces.count > Piece.most {
            // Never a slice of the fish that is being cut now.
            let oldest = pieces.firstIndex { piece in !feasts.contains { $0.fish == piece.stuff.fish } } ?? 0
            events.append(.pieceGone(pieces.remove(at: oldest), into: []))
        }

        var hits = 0
        var grazed = false
        var pinned = false
        var clashed = false
        for i in fish.indices {
            if case .tricking(let trick, let elapsed) = fish[i].phase, elapsed >= Trick.tell, meet(i, trick, elapsed - Trick.tell, chop, &events) {
                // It costs this chop and nothing else.
                clashed = true
                continue
            }
            if case .stunned(let remaining) = fish[i].phase {
                switch follow(i, with: chop, remaining, &events) {
                case true?: pinned = true
                case false?: grazed = true
                case nil: break
                }
                continue
            }
            switch strike(i, with: chop, &events) {
            case true?: hits += 1
            case false?: grazed = true
            case nil: break
            }
        }
        if hits > 1 {
            twins += 1
            events.append(.twoAtOnce)
            award(120, at: chop.point, &events)
        }
        if chop.force == .slice, hits > 1 || (hits == 1 && didCook) { count(.slice, &events) }
        if hits > 0 {
            streak = 0
        } else if clashed {
            memory.saw(chopAt: chop.point)
        } else if let feast, !sliced, !pinned, !grazed {
            // Greedy: the blade hit bare wood beside the slices.
            spent -= 1
            if touched.isEmpty { spoil(feast, &events) }
        } else if pinned || (didCook && !grazed) {
            // On purpose: no miss, and no chop lost.
            spent -= 1
            memory.saw(chopAt: chop.point)
        } else {
            miss(chop, &events)
        }
    }

    private mutating func notch(_ topping: Topping, _ events: inout [GameEvent]) {
        guard let t = toppings.firstIndex(where: { $0.id == topping.id }) else { return }
        toppings[t].isNotched = true
        events.append(.toppingNotched(toppings[t]))
    }

    /// True for a hit, false for a scratch, nil when the blade missed this fish.
    private mutating func strike(_ i: Int, with chop: Chop, _ events: inout [GameEvent]) -> Bool? {
        let tolerance = level.tolerance(for: fish[i].kind) * kit.aim
        var contact = Fish.Contact.none
        var how: Technique?
        var isShow = false
        switch fish[i].phase {
        case .dizzy(let remaining, let total):
            contact = fish[i].contact(with: chop, tolerance: tolerance)
            if total - remaining <= kit.perfect { how = .perfect }
        case .showingOff:
            contact = fish[i].contact(with: chop, tolerance: tolerance)
            isShow = true
        case .tricking(let trick, let elapsed)
        where elapsed >= Trick.tell && trick.answer(to: chop.force, at: -1, since: elapsed - Trick.tell) != .away:
            // Past the little knife, at the bare tail, or nothing was in the way.
            contact = fish[i].contact(with: chop, tolerance: tolerance)
            if case .hit = contact {
                beaten = trick
                events.append(.trickBeaten(fish: fish[i].id, trick))
                award(Trick.points, at: fish[i].position, &events)
            }
        case .charging(let remaining, _) where remaining <= Fish.flashTime:
            if chop.force != .slice, case .hit = fish[i].contact(with: chop, tolerance: tolerance * 1.5) {
                let window = 1.0
                fish[i].phase = .dizzy(remaining: window, total: window)
                fish[i].chargeIn = 7
                events.append(.interrupted(fish: fish[i].id))
                raiseCombo()
                award(80, at: fish[i].position, &events)
                return true
            }
            return nil
        case .dodging(let plan, _, let clock):
            if let spot = plan.touchdown(near: clock, within: 0.08) {
                contact = fish[i].contact(with: chop, tolerance: tolerance * 1.3, at: spot, angle: 0)
                how = .double
            } else if !fish[i].isWarned, plan.duration - clock <= 0.05 {
                // A blade a blink too early counts: nobody can see the difference.
                contact = fish[i].contact(with: chop, tolerance: tolerance, at: plan.landing, angle: plan.angle)
                how = .perfect
            }
            // Only a real hit counts in the air.
            if case .graze = contact { return nil }
        default: return nil
        }
        switch contact {
        case .none: return nil
        case .graze(let offset, let side, let past):
            fish[i].scratches += 1
            fish[i].phase = .sulking(remaining: Fish.sulkTime)
            events.append(.scratched(fish: fish[i].id, offset: offset, side: side))
            if past > 0 { events.append(.nearly(fish: fish[i].id, .off(past), at: chop.point)) }
            tease(i, .scratch, nil, &events)
            loseCombo(&events)
            return false
        case .hit(let offset, let lean, let isMatched):
            hit(i, Cut(offset: offset, lean: lean, force: chop.force), chop, how, isMatched, isShow, &events)
            return true
        }
    }

    private mutating func hit(
        _ i: Int, _ cut: Cut, _ chop: Chop, _ how: Technique?, _ isMatched: Bool, _ isShow: Bool,
        _ events: inout [GameEvent]
    ) {
        var used: [Technique] = []
        fish[i].isStumped = false
        fish[i].dropProps()
        if let how { used.append(how) }
        if isMatched { used.append(.angled) }
        if chop.force == .heavy { used.append(.heavy) }
        if fish[i].wasFeinted { used.append(.feint) }
        if fish[i].isCornered { used.append(.corner) }

        // The way of hitting a clever fish remembers: the chop itself.
        let main: Technique? =
            chop.force == .slice ? .slice : (chop.force == .heavy ? .heavy : (isMatched ? .angled : how))
        let repeats = memory.repeats(of: main)
        memory.wasHit(after: fish[i].lastStyle, by: main)
        raiseCombo()
        var points = 100.0
        for technique in used {
            count(technique, &events)
            points += technique.points
        }
        if repeats == 0, main != nil { points += 40 }
        // The same trick again and again is worth less.
        if repeats >= 2 {
            points *= 0.5
            if level.smart >= 0.4, fish[i].hitsLeft > 1 { tease(i, .again, nil, &events) }
        }
        if isShow { points += 20 }
        if effects.wild > 0 { points *= 2 }
        award(Int(points), at: fish[i].position, &events)

        let phase = fish[i].bossPhase
        // A heavy chop goes through two layers, except on the boss.
        fish[i].hitsLeft = max(0, fish[i].hitsLeft - (chop.force == .heavy && fish[i].kind != .ho ? 2 : 1))
        let angle = fish[i].angle
        fish[i].angle = 0
        if fish[i].hitsLeft == 0 {
            open(fish[i], angle: angle, chop, isPerfect: how == .perfect, &events)
            if let loot = fish[i].loot {
                fish[i].loot = nil
                chopped[loot, default: 0] += 1
            }
            let isRelief = losses >= Self.manyLosses && fish.count == level.fish.count && hitsMissing == 0
            tease(i, isRelief ? .finally : (how == .perfect ? .perfect : .last), nil, &events)
            fish[i].phase = .cut
            caught = fish[i].guise ?? caught
            events.append(.cut(fish: fish[i].id, cut))
            events.append(.feastBegan(fish: fish[i].id))
        } else {
            fish[i].phase = .stunned(
                remaining: Fish.stunTime + (how == .perfect ? 0.2 : 0) + (chop.force == .heavy ? 0.15 : 0) + kit.stagger)
            fish[i].wounds = [cut.offset]
            fish[i].mood = .scared
            fish[i].stamina = Fish.stamina
            events.append(.hit(fish: fish[i].id, hitsLeft: fish[i].hitsLeft, cut))
            tease(i, how == .perfect ? .perfect : .hurt, nil, &events)
            if fish[i].bossPhase != phase {
                events.append(.bossPhase(fish: fish[i].id, fish[i].bossPhase))
                // Its own trick: the tail clears the board.
                sweepToppings(&events)
                adapt(i, &events)
                if let counter = fish[i].counter { tease(i, .adapt, nil, &events, number: counter == .perfect ? 0 : 1) }
            }
        }
    }

    private mutating func checkWin(_ events: inout [GameEvent]) {
        guard feasts.isEmpty, fish.count == level.fish.count, fish.allSatisfy(\.isCut) else { return }
        isWon = true
        events.append(.won)
    }

    private mutating func miss(_ chop: Chop, _ events: inout [GameEvent]) {
        misses += 1
        streak += 1
        worstStreak = max(worstStreak, streak)
        memory.saw(chopAt: chop.point)
        events.append(.missed(chop.point))
        measure(chop, &events)
        if !knife.scared {
            loseCombo(&events)
            // Whoever hammers the board wakes the fish up, in the air or not.
            for i in fish.indices {
                switch fish[i].phase {
                case .dodging, .tricking(.umbrella, _): fish[i].isWarned = true
                case .dizzy(let remaining, let total):
                    fish[i].phase = .dizzy(remaining: min(remaining, Fish.wakeTime), total: total)
                default: break
                }
            }
        }
        if !saidFew, let chopsLeft, chopsLeft <= 5, let joker = joker(near: chop.point) {
            saidFew = true
            tease(joker, .few, .slap, &events, number: chopsLeft)
        } else if let joker = joker(near: chop.point) {
            if streak >= 5, streak % 3 == 2 {
                tease(joker, .streak, .dance, &events, number: streak)
            } else {
                // Now and then only, or nobody would listen.
                guard rng.chance(knife.scared ? 0.35 : 0.6) else { return needHelp(&events) }
                let isNear = (fish[joker].position - chop.point).length < 260
                tease(joker, isNear || knife.scared ? .near : .miss, Antic.allCases.randomElement(using: &rng), &events)
            }
        }
        needHelp(&events)
    }

    /// Tells how close the chop was, for the closest fish only.
    private func measure(_ chop: Chop, _ events: inout [GameEvent]) {
        var best: (fish: Int, nearly: Nearly, share: Double)?
        func offer(_ i: Int, _ nearly: Nearly, _ share: Double) {
            if share <= 1, share < best?.share ?? 2 { best = (fish[i].id, nearly, share) }
        }
        for i in fish.indices {
            let tolerance = level.tolerance(for: fish[i].kind) * kit.aim
            func wouldHit(at spot: Vec, _ angle: Double) -> Bool {
                if case .hit = fish[i].contact(with: chop, tolerance: tolerance, at: spot, angle: angle) { true } else { false }
            }
            switch fish[i].phase {
            case .cut, .entering, .sulking, .stunned, .tricking: continue
            case .dodging(let plan, _, let clock):
                if fish[i].closedFor <= Nearly.longest, wouldHit(at: fish[i].openSpot, fish[i].openAngle) {
                    offer(i, .late(fish[i].closedFor), fish[i].closedFor / Nearly.longest)
                    continue
                }
                let left = plan.duration - clock
                if left <= Nearly.longest, wouldHit(at: plan.landing, plan.angle) {
                    offer(i, .early(left), left / Nearly.longest)
                    continue
                }
            default: break
            }
            let gap = fish[i].gap(to: chop)
            if gap > 0 { offer(i, .gap(gap), gap / Nearly.farthest) }
        }
        if let best { events.append(.nearly(fish: best.fish, best.nearly, at: chop.point)) }
    }

    private func needHelp(_ events: inout [GameEvent]) {
        if !isHard, streak > 0, streak % 6 == 0 { events.append(.needsHelp) }
    }

    // MARK: Points

    private mutating func raiseCombo() {
        combo += 1
        bestCombo = max(bestCombo, combo)
        comboLeft = Self.comboTime + kit.patience
    }

    private mutating func loseCombo(_ events: inout [GameEvent]) {
        guard combo > 0 else { return }
        combo = 0
        events.append(.comboLost)
    }

    private mutating func count(_ technique: Technique, _ events: inout [GameEvent]) {
        techniques[technique, default: 0] += 1
        events.append(.technique(technique))
    }

    private mutating func award(_ points: Int, at place: Vec, _ events: inout [GameEvent]) {
        let total = Int(Double(points) * multiplier * (1 + kit.bonus))
        score += total
        events.append(.scored(points: total, combo: combo, at: place))
    }

    // MARK: Words

    /// The nearest fish that is in the mood for a joke.
    private func joker(near place: Vec) -> Int? {
        let able = fish.indices.filter {
            switch fish[$0].phase {
            case .alert, .dodging, .pretending: true
            default: false
            }
        }
        return able.min { (fish[$0].position - place).length < (fish[$1].position - place).length }
    }

    private func tease(
        _ i: Int, _ cause: TauntCause, _ antic: Antic?, _ events: inout [GameEvent], number: Int? = nil
    ) {
        // Dancing needs both fins on the board.
        var antic = antic
        if case .dodging = fish[i].phase { antic = nil }
        events.append(.teased(fish: fish[i].id, cause, antic, number: number ?? streak))
    }
}

extension Technique {
    /// Points on top of the 100 for a hit.
    var points: Double {
        switch self {
        case .feint: 30
        case .perfect: 60
        case .angled: 50
        case .heavy: 20
        case .double: 90
        case .corner: 30
        case .slice: 40
        }
    }
}
