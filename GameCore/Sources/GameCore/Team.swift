/// What one fish does for the others. The player who takes the right one first
/// has it easier with the rest.
public enum Role: String, CaseIterable, Codable, Sendable {
    /// Watches the knife. While it does, nobody falls for a feint.
    case lookout
    /// Lies down behind another fish. Alone it is helpless.
    case coward
    /// Takes the cook's tools off the board, and any food it can reach.
    case bully
    /// Gets the others back on their feet: they never tire and never stay down
    /// longer than they must.
    case healer
}

extension Fish {
    /// Awake, and with an eye on the others.
    var isOnWatch: Bool {
        switch phase {
        case .alert, .pretending: true
        default: false
        }
    }
}

extension Game {
    /// Somebody else in this role who is awake.
    func helper(_ role: Role, for i: Int) -> Int? {
        fish.indices.first { $0 != i && fish[$0].role == role && fish[$0].isOnWatch }
    }

    /// The only fish on the board.
    func isAlone(_ i: Int) -> Bool { !fish.indices.contains { $0 != i && !fish[$0].isCut } }

    /// How long this fish stays down with the others around it.
    mutating func teamWindow(_ i: Int, _ window: Double, _ events: inout [GameEvent]) -> Double {
        if fish[i].role == .coward, isAlone(i) { return window * 1.3 }
        guard let nurse = helper(.healer, for: i) else { return window }
        fish[i].stamina = Fish.stamina
        if fish[i].isTired { fish[i].mood = .calm }
        // Never shorter than a person can answer.
        guard window > Fish.leastWindow else { return window }
        events.append(.healed(fish: fish[i].id, by: fish[nurse].id))
        return Fish.leastWindow
    }

    /// The boss looks at what hit it most and changes its plan.
    mutating func adapt(_ i: Int, _ events: inout [GameEvent]) {
        guard fish[i].kind == .ho else { return }
        fish[i].counter = memory.favourite
        events.append(.adapted(fish: fish[i].id, fish[i].counter))
    }
}

extension Fish {
    /// The moves of a boss that knows how it is being hit. Always some.
    func bossMoves() -> [DodgeStyle] {
        let all: [DodgeStyle] = bossPhase == 0 ? [.surge, .flop] : [.surge, .flop, .whirl]
        let without: Set<DodgeStyle> =
            switch counter {
            // It lies straight, so a turned blade gains nothing.
            case .angled: [.flop]
            // One jump and no stop on the way.
            case .double: [.surge, .whirl]
            // The landing is harder to read after several legs.
            case .perfect: bossPhase == 0 ? [] : [.flop]
            default: []
            }
        return all.filter { !without.contains($0) }
    }
}
