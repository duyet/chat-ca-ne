/// Plays like a careful person: it scares the fish, watches where it lands,
/// then chops after a human delay and a little off target. The tests use it to
/// prove that a level can be won, and debug builds use it for screenshots.
public struct AutoPlayer: Sendable {
    private let aimError: Double
    private let delay: ClosedRange<Double>
    private var rng: SeededRandom
    private var wait = 0.0
    private var lastChop = -1.0

    public init(seed: UInt64, aimError: Double = 14, delay: ClosedRange<Double> = 0.04...0.18) {
        self.aimError = aimError
        self.delay = delay
        rng = SeededRandom(seed: seed)
        wait = .random(in: delay, using: &rng)
    }

    /// Slow and imprecise, for the levels that teach the game.
    public static func beginner(seed: UInt64) -> AutoPlayer {
        AutoPlayer(seed: seed, aimError: 36, delay: 0.25...0.50)
    }

    public mutating func act(on game: inout Game) {
        guard let target = game.fish.first(where: { !$0.isCut }), game.knife.state == .ready else { return }
        switch target.phase {
        case .alert:
            guard game.elapsed - lastChop > 0.5 else { return }
            strike(target.position, &game)
        case .dodging(let plan, _, _):
            game.moveKnife(to: plan.landing)
        case .dizzy(let remaining, let total):
            guard total - remaining >= wait else { return }
            strike(target.position, &game)
        case .flipping, .stunned, .cut:
            break
        }
    }

    private mutating func strike(_ point: Vec, _ game: inout Game) {
        let error = Vec(
            .random(in: -aimError...aimError, using: &rng), .random(in: -aimError...aimError, using: &rng))
        game.chop(at: point + error)
        lastChop = game.elapsed
        wait = .random(in: delay, using: &rng)
    }
}
