/// A rare surprise. Each has a short tell, an effect and a way to beat it, and
/// comes at most once in a level.
public enum Trick: String, CaseIterable, Codable, Sendable {
    /// Pulls out a tiny knife and parries. It holds the knife at its head.
    case parry

    /// Seconds in which it can be seen coming. The fish still dodges.
    public static let tell = 0.5
    /// Seconds it stands there with the knife.
    public static let hold = 2.4
    /// Seconds the fish is open after the player beat the trick.
    static let opening = 0.95
    /// Where the little knife ends: further back the tail is bare.
    static let bare = -0.22
    /// How often a level with tricks has one, after the first time.
    static let chance = 0.4
    static let points = 120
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
        guard level.id >= 3, !level.isPractice, let trick = open.randomElement(using: &rng) else { return nil }
        let isDebut = !seen.contains(trick) && level.debut == trick
        guard rng.chance(Trick.chance) || isDebut else { return nil }
        // Never on the first fish, nor for the very last hit.
        return TrickPlan(trick: trick, after: isDebut ? 1 : .random(in: 1...max(1, level.totalHits - 2), using: &rng))
    }
}
