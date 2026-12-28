/// A rare surprise. Each has a short tell, an effect and a way to beat it, and
/// comes at most once in a level.
public enum Trick: String, CaseIterable, Codable, Sendable {
    /// Pulls out a tiny knife and parries. It holds the knife at its head.
    case parry
    /// Floats down under an umbrella. Wait for the landing.
    case umbrella
    /// Hides under a pot lid. A blow at its rim spins it off.
    case lid
    /// Leaves a rubber fish and sits beside it.
    case decoy
    /// Rows across the board in a tiny boat.
    case boat
    /// Catches the blade between its fins. Shake it free.
    case clamp
    /// Waves the cook's towel. Chop at the towel.
    case thief
    /// Jumps a rope, and is on the board only between two jumps.
    case rope
    /// Raises a fin, "one moment please", and sneaks off.
    case phone
    /// Shows the cook a yellow card, and forgets the knife.
    case whistle
    /// Pulls a banner across the board: the end. It is not.
    case banner
    /// Only the boss: three blows, blade on blade.
    case duel

    /// Seconds in which it can be seen coming. The fish still dodges.
    public static let tell = 0.5
    /// Seconds the fish is open after the player beat the trick.
    static let opening = 0.95
    /// Where the little knife ends: further back the tail is bare.
    static let bare = -0.22
    /// How often a level with tricks has one, after the first time.
    static let chance = 0.4
    static let points = 120
    /// How far the finger has to shake a caught blade.
    static let shake = 260.0
    /// Seconds of one jump over the rope, and how much of it is on the board.
    public static let jump = 0.8
    static let stand = 0.3
    /// Seconds between two blows of the duel. The later part is for the answer.
    public static let beat = 0.9
    public static let glint = 0.5
    static let blows = 3

    /// Seconds it lasts after the tell.
    public var hold: Double {
        switch self {
        case .parry, .lid, .decoy: 2.4
        case .umbrella: 1.5
        case .boat: 2.6
        case .clamp, .thief, .rope: 2.8
        case .phone: 1.3
        case .whistle: 1.4
        case .banner: 2.2
        case .duel: 6.3
        }
    }

    /// The boss has its own.
    public var isBoss: Bool { self == .duel }

    /// Comes without a level of its own: a surprise for whoever got far.
    public var isWild: Bool { [.phone, .whistle, .banner].contains(self) }

    /// Height above the board, `since` seconds after the tell.
    func height(_ since: Double) -> Double {
        switch self {
        case .umbrella: return 150 * max(0, 1 - since / hold)
        case .rope:
            let turn = since.truncatingRemainder(dividingBy: Self.jump) - Self.stand
            guard turn > 0 else { return 0 }
            let share = turn / (Self.jump - Self.stand)
            return 4 * 75 * share * (1 - share)
        default: return 0
        }
    }

    /// Whether the duel can be answered now.
    public static func isGlint(_ since: Double) -> Bool { since.truncatingRemainder(dividingBy: beat) >= beat - glint }

    enum Answer: Equatable {
        /// Nothing in the way: the blade goes on to the fish.
        case open
        /// The blade is stopped. It costs this chop and nothing else.
        case stopped
        /// The trick is beaten.
        case beaten
        /// In the air: the blade goes past.
        case away
    }

    /// What a blade meets that would touch the fish. `offset` is where: -1 is
    /// the tail and 1 the nose.
    func answer(to force: Chop.Force, at offset: Double, since: Double) -> Answer {
        switch self {
        case .parry: force == .heavy ? .beaten : (offset < Self.bare ? .open : .stopped)
        case .lid: abs(offset) > 0.5 ? .beaten : .stopped
        case .thief: offset > 0.4 ? .beaten : .stopped
        case .umbrella: .away
        case .rope: height(since) > 25 ? .away : .open
        case .clamp, .duel: .stopped
        case .decoy, .boat, .phone, .whistle, .banner: .open
        }
    }
}

/// Whether and when a trick comes in this game. Drawn at the start, so the same
/// seed gives the same game.
struct TrickPlan: Sendable {
    var trick: Trick
    /// Hits on the fish of this level before it comes.
    var after: Int
    var isDone = false

    /// `last` is the trick of the game before, which never comes twice in a row.
    /// `isKnown` is false for a player who never saw it: then it comes for sure.
    static func draw(for level: Level, last: Trick?, seen: Set<Trick>, rng: inout SeededRandom) -> TrickPlan? {
        let open = level.tricks.filter { $0 != last }
        guard level.id >= 3, !level.isPractice, var trick = open.randomElement(using: &rng) else { return nil }
        var isDebut = false
        if let debut = level.debut, debut != last, !seen.contains(debut) { (trick, isDebut) = (debut, true) }
        guard rng.chance(Trick.chance) || isDebut else { return nil }
        if trick.isBoss { return TrickPlan(trick: trick, after: 2) }
        // Never on the first fish, nor for the very last hit.
        return TrickPlan(trick: trick, after: isDebut ? 1 : .random(in: 1...max(1, level.totalHits - 2), using: &rng))
    }
}
