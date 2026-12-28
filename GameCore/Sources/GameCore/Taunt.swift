/// Why a fish says something. Each has its own lines in Strings/, under
/// "taunt.<pool>.<cause>.<number>". The pool is the kind of fish, or "any",
/// "soft" for the polite setting, or "bold" for late levels and hard mode.
public enum TauntCause: String, CaseIterable, Codable, Sendable {
    /// The blade came down close.
    case near
    /// A chop at nothing.
    case miss
    /// Many misses without a hit. Carries the number.
    case streak
    /// The same technique again.
    case again
    /// The fish did not fall for a feint.
    case feint
    /// The player fell for a fake opening.
    case fooled
    /// Nobody chops: the fish shows off, and that is a chance.
    case bored
    /// The blade hit a bowl.
    case bowl
    /// The player cut the jar.
    case spill
    /// This takes long. Carries the seconds.
    case slow
    /// Chopping at a fish in the air woke it up.
    case woke
    /// It took a topping.
    case steal
    /// A new try.
    case retry
    /// The player came back to the game.
    case back
    /// A perfect chop: respect.
    case perfect
    /// Off the middle line.
    case scratch
    /// Hit, not finished.
    case hurt
    /// Last words.
    case last
    /// The chops of hard mode run out. Carries the number left.
    case few
    /// The chops ran out.
    case lost
    /// They ran out one hit too early.
    case close
    /// An offer of help after many losses.
    case help
    /// The first win after many losses. It cannot believe it.
    case finally
    /// The player chops vegetables and leaves the fish alone.
    case salad
    /// It pulls out its own knife.
    case parry
    /// Clang.
    case parried
    /// It begins another trick.
    case trick
    /// The blade was stopped by it.
    case foiled
    /// The boss knows now what the player does all the time.
    case adapt
    /// The player beat its little knife.
    case disarmed
    /// The player beat another trick.
    case outwitted
    /// The player never chopped, and the fish leaves.
    case spared

    /// The causes whose lines may show a number.
    public var hasNumber: Bool { [.streak, .slow, .few, .lost, .retry].contains(self) }
}

/// How a fish makes fun of somebody without words.
public enum Antic: String, CaseIterable, Sendable {
    /// Slaps its tail on the board.
    case slap
    /// Shows its back and shakes it.
    case turn
    case yawn
    /// Falls over as if it was hit, and peeks.
    case faint
    /// Dances where the knife hit.
    case dance
    case tongue
    /// Moves up and down like the knife.
    case mimic
    /// Eats a bit of topping and looks at the player.
    case munch
}

/// How bold the fish may be.
public enum Sass: String, CaseIterable, Codable, Sendable {
    case polite, cheeky, unbearable

    /// Where the lines come from, the best ones first.
    func pools(_ voice: FishKind, isLate: Bool) -> [String] {
        switch self {
        case .polite: ["soft"]
        case .cheeky: isLate ? [voice.rawValue, "bold", "any"] : [voice.rawValue, "any"]
        case .unbearable: ["bold", voice.rawValue, "any"]
        }
    }
}

/// Deals lines without repeating one in a game, and rarely across games.
public struct TauntDeck: Sendable {
    /// The number of lines for each voice and cause, read from the strings.
    private let counts: [String: Int]
    private var used: [String: [Int]] = [:]
    private var rng: SeededRandom

    public init(counts: [String: Int], seed: UInt64) {
        self.counts = counts
        rng = SeededRandom(seed: seed)
    }

    /// A new game. The last lines of the old one stay at the back of the deck.
    public mutating func shuffle() {
        for (pool, lines) in used { used[pool] = Array(lines.suffix(max(0, (counts[pool] ?? 0) - 2))) }
        dealt = []
    }

    private var dealt: Set<String> = []

    /// The key of a line this fish has not said, or nil when it said them all.
    public mutating func deal(_ voice: FishKind, _ cause: TauntCause, sass: Sass = .cheeky, isLate: Bool = false) -> String? {
        for pool in sass.pools(voice, isLate: isLate).map({ "\($0).\(cause.rawValue)" }) {
            let count = counts[pool] ?? 0
            let fresh = (0..<count).filter { !dealt.contains("\(pool).\($0)") }
            guard !fresh.isEmpty else { continue }
            let old = used[pool] ?? []
            // Lines from earlier games come last, the oldest first.
            let new = fresh.filter { !old.contains($0) }
            let pick = new.randomElement(using: &rng) ?? old.first { fresh.contains($0) } ?? fresh[0]
            used[pool] = old.filter { $0 != pick } + [pick]
            dealt.insert("\(pool).\(pick)")
            return "taunt.\(pool).\(pick)"
        }
        return nil
    }
}
