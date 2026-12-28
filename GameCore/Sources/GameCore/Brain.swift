/// What the fish have learned about this player in this game. They share it.
struct Memory: Sendable {
    /// Where the last two chops hit the board.
    var spots: [Vec] = []
    /// How often the player hit a fish after each dodge.
    var read = [Int](repeating: 0, count: DodgeStyle.allCases.count)
    /// How the last hits were made. Nil is a plain one.
    var habits: [Technique?] = []
    private var used: [Technique: Int] = [:]

    mutating func saw(chopAt spot: Vec) {
        spots.append(spot)
        if spots.count > 2 { spots.removeFirst() }
    }

    mutating func wasHit(after style: DodgeStyle?, by technique: Technique?) {
        if let style { read[style.rawValue] += 1 }
        habits.append(technique)
        used[technique ?? .perfect, default: 0] += 1
        if habits.count > 3 { habits.removeFirst() }
    }

    /// The way of hitting the player used twice in a row.
    var habit: Technique?? {
        guard habits.count >= 2, habits[habits.count - 1] == habits[habits.count - 2] else { return nil }
        return .some(habits[habits.count - 1])
    }

    /// What hit the fish most in this game. A plain chop counts as a quick one.
    var favourite: Technique {
        Technique.allCases.max { used[$0, default: 0] < used[$1, default: 0] } ?? .perfect
    }

    /// Three hits in a row in the same way, and not plain ones.
    var isStuck: Bool { habits.count == 3 && habits[2] != nil && repeats(of: habits[2]) == 3 }

    /// How many of the last hits in a row used this technique.
    func repeats(of technique: Technique?) -> Int {
        habits.reversed().prefix { $0 == technique }.count
    }
}

extension Fish {
    /// Draws new random choices. Called when the fish has its eyes on the knife again.
    mutating func becomeAlert(rng: inout SeededRandom) {
        phase = .alert
        dropProps()
        isWarned = false
        angle = 0
        position = Vec(Board.xRange(for: kind).clamp(position.x), Board.yRange(for: kind).clamp(position.y))
        calmFor = 0
        thinkIn = 0
        wasFeinted = false
        rolls = Rolls(
            distance: .random(in: 0...1, using: &rng), drift: .random(in: -1...1, using: &rng),
            time: .random(in: 0...1, using: &rng), turn: .random(in: -1...1, using: &rng), noise: rng.next())
    }

    /// Picks the best escape. It looks again a few times a second, and changes
    /// its mind only for something clearly better, so the tell stays readable.
    mutating func think(_ world: Surroundings, level: Level, memory: Memory) {
        let wits = isTired ? min(level.smart, 0.1) : level.smart
        let moves = moves(on: level, world)
        guard wits > 0, moves.count > 1 else {
            plan.style = moves[0]
            return
        }
        var best = plan.style
        var top = -Double.infinity
        for style in moves {
            var score = worth(style, world, wits: wits, memory: memory)
            if calmFor > 0, style == plan.style { score += 0.18 }
            if score > top { (best, top) = (style, score) }
        }
        plan.style = best
    }

    private func moves(on level: Level, _ world: Surroundings) -> [DodgeStyle] {
        if kind == .ho { return bossMoves() }
        let behind: [DodgeStyle] = role == .coward && world.shelter != nil ? [.hide] : []
        let greedy: [DodgeStyle] = role == .bully && world.loot != nil && loot == nil ? [.grab] : []
        return [kind.signature] + behind + greedy
            + kind.repertoire.filter { style in
                switch style {
                case .hide: level.moves.contains(style) && world.shelter != nil
                case .grab: level.moves.contains(style) && world.loot != nil && loot == nil
                default: level.moves.contains(style)
                }
            }
    }

    /// How good a dodge looks from here. `wits` goes from 0 to 1.
    private func worth(_ style: DodgeStyle, _ world: Surroundings, wits: Double, memory: Memory) -> Double {
        let spot = plan(style, world).plan.landing
        var score = min(1, (spot - world.knife).length / 350) * 0.5 * wits
        let xs = Board.xRange(for: kind)
        if min(spot.x - xs.lowerBound, xs.upperBound - spot.x) < 40 { score -= 0.5 * wits }
        for other in world.others where (other - spot).length < 190 { score -= 0.35 * wits }
        for smell in world.smells where (smell - spot).length < 210 { score -= 0.7 * wits }
        for old in memory.spots where (old - spot).length < 130 { score -= 0.25 * wits }
        score -= 0.3 * wits * Double(min(3, memory.read[style.rawValue]))
        if let habit = memory.habit, Self.answers(to: habit).contains(style) { score += 0.45 * wits }
        if style == lastStyle { score -= 0.3 * wits }
        // A scratch teaches it not to do the same thing again.
        if scratches > 0, style == lastStyle { score -= 0.4 }
        if style == kind.signature { score += 0.4 - 0.25 * wits }
        if style == .hide || style == .grab { score += role == .coward || role == .bully ? 0.7 : 0.2 }
        // Driven to the edge once, the boss keeps to the middle.
        if counter == .corner, min(spot.x - xs.lowerBound, xs.upperBound - spot.x) < 160 { score -= 0.6 }
        return score + noise(style) * (0.9 - 0.5 * wits)
    }

    /// 0 to 1, the same for the same style until the fish is alert again.
    private func noise(_ style: DodgeStyle) -> Double {
        var mix = SeededRandom(seed: rolls.noise &+ UInt64(style.rawValue) &* 0x9E37)
        return .random(in: 0...1, using: &mix)
    }

    /// The dodges that are hardest for one way of hitting.
    static func answers(to technique: Technique?) -> Set<DodgeStyle> {
        switch technique {
        case nil, .perfect: [.spin, .roll, .chain]
        case .angled: [.dive, .dart, .vault]
        case .heavy: [.dart, .slide, .bounce]
        case .double: [.hop, .leap, .roll]
        case .slice: [.dive, .spin]
        case .corner: [.vault, .bounce]
        case .feint: [.vault, .dive]
        }
    }
}
