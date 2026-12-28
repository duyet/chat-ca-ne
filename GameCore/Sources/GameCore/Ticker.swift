/// What a finger did, on the board.
public enum Input: Equatable, Sendable {
    case touch(Vec)
    case move(Vec)
    case chop(Chop)
    /// A tool was put there.
    case use(Tool, Vec)

    /// Whether the finger is done with it. The rest is forgotten when the game stops.
    public var isDone: Bool {
        switch self {
        case .touch, .move: false
        case .chop, .use: true
        }
    }
}

/// Turns the frames of a screen into the fixed steps of the rules. A screen with
/// 60, 90 or 120 frames a second gives the same game, because every touch counts
/// at its own time and not at the time of the next frame.
public struct Ticker: Sendable {
    public static let step = 1.0 / 120

    /// Seconds of the game so far.
    public private(set) var time = 0.0
    private var steps = 0
    private var waiting: [(at: Double, input: Input)] = []

    public init() {}

    /// Something the finger did during the coming frame. `share` is how far into
    /// that frame, from 0 to 1.
    public mutating func add(_ input: Input, share: Double, of passed: Double) {
        let at = time + (0...1).clamp(share) * passed
        waiting.append((max(at, waiting.last?.at ?? 0), input))
    }

    /// A frame took this long.
    public mutating func pass(_ seconds: Double) { time += seconds }

    /// Whether the game must do one more step now. What the finger did before
    /// the end of that step is in the game then.
    public mutating func next(_ game: inout Game) -> Bool {
        let end = Double(steps + 1) * Self.step
        guard end <= time + 1e-9 else { return false }
        steps += 1
        while let next = waiting.first, next.at <= end {
            waiting.removeFirst()
            switch next.input {
            case .touch(let place): game.touch(at: place)
            case .move(let place): game.moveKnife(to: place)
            case .chop(let chop): game.chop(chop)
            case .use(let tool, let place): game.use(tool, at: place)
            }
        }
        return true
    }

    /// The window changed or the game was paused. What the finger had not
    /// finished is forgotten, and a blade that already falls goes on later.
    public mutating func forgetMoves() {
        waiting.removeAll { !$0.input.isDone }
    }
}
