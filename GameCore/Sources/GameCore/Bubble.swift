/// A box on the board, for things that must not cover each other.
public struct Box: Equatable, Sendable {
    public var centre: Vec
    public var half: Vec

    public init(_ centre: Vec, half: Vec) {
        self.centre = centre
        self.half = half
    }

    public func touches(_ other: Box) -> Bool {
        abs(centre.x - other.centre.x) < half.x + other.half.x && abs(centre.y - other.centre.y) < half.y + other.half.y
    }
}

/// Finds a place for what a fish says. A bubble never covers a fish, the place
/// where one will land, or the hint. Without such a place nothing is said, and
/// the fish makes its point with its body alone.
public enum Bubble {
    /// The hint lies here, over the top edge of the board.
    public static let hint = Box(Vec(Board.width / 2, 442), half: Vec(330, 34))
    /// What the customer wants lies here, while the first hint shows.
    static let wish = Box(Vec(Board.width / 2, 48), half: Vec(300, 32))
    /// The widest line of text, in board units. Longer ones take two lines.
    public static let mostWidth = 440.0

    /// What the bubble must stay off now. Of the fish that are cut, only the one
    /// that says its last words and the last one on the board still lie there.
    static func covered(in game: Game, hint: Bool, wish: Bool = false, speaker: Int? = nil) -> [Box] {
        var boxes = (hint ? [Self.hint] : []) + (wish ? [Self.wish] : [])
        let isDone = game.fish.allSatisfy(\.isCut)
        for fish in game.fish {
            let half = Vec(fish.kind.halfLength + 8, fish.kind.halfHeight * 1.3)
            switch fish.phase {
            case .cut:
                // The halves lie a little apart.
                if isDone || fish.id == speaker { boxes.append(Box(fish.position, half: half + Vec(40, 0))) }
                if game.feasts.contains(where: { $0.fish == fish.id }) { boxes.append(feast(over: fish)) }
            case .entering(let from, _):
                // Where it is going, not where it comes from.
                boxes.append(Box(Vec(from.x < 0 ? 210 : 790, from.y), half: half))
            case .dodging(let plan, _, _):
                boxes.append(Box(plan.landing, half: half))
                fallthrough
            default: boxes.append(Box(fish.position + Vec(0, fish.height * 0.55), half: half))
            }
        }
        return boxes
    }

    /// The slices, and over them the bar and how many there are.
    static func feast(over fish: Fish) -> Box {
        let (low, high) = (-1.3 * fish.kind.halfHeight, fish.kind.halfHeight + 116)
        return Box(fish.position + Vec(0, (low + high) / 2), half: Vec(fish.kind.halfLength + 48, (high - low) / 2))
    }

    public static func isClear(_ box: Box, in game: Game, hint: Bool = false, wish: Bool = false) -> Bool {
        !covered(in: game, hint: hint, wish: wish).contains { $0.touches(box) }
    }

    /// The nearest free place to the fish that talks, for a bubble of this size.
    /// `words` are points and calls that show at the moment.
    public static func place(size: Vec, for id: Int, in game: Game, hint: Bool, wish: Bool = false, words: [Box] = []) -> Box? {
        guard let speaker = game.fish.first(where: { $0.id == id }) else { return nil }
        let half = size * 0.5
        let taken = covered(in: game, hint: hint, wish: wish, speaker: id) + words
        var best: (box: Box, far: Double)?
        // A bubble may stick out over the edge of the board a little.
        for column in 0...16 {
            for row in 0...12 {
                let x = -30 + half.x + (Board.width + 60 - 2 * half.x) * Double(column) / 16
                let y = half.y + (Board.height + 20 - 2 * half.y) * Double(row) / 12
                let box = Box(Vec(x, y), half: half)
                let away = box.centre - speaker.position
                // Above the head looks best.
                let far = Vec(away.x * 0.7, away.y).length + (away.y < 0 ? 60 : 0)
                if far < best?.far ?? .infinity, !taken.contains(where: { $0.touches(box) }) { best = (box, far) }
            }
        }
        return best?.box
    }
}
