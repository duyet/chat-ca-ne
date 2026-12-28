import Testing

@testable import GameCore

let tick = 1.0 / 120

struct Run {
    var time = 0.0
    var misses = 0
    var score = 0
    var chops = 0
    var isWon = false
    var isServed = false
    var techniques: [Technique: Int] = [:]
}

func play(_ level: Level, seed: Int, _ skill: AutoPlayer.Skill, kit: Kit = Kit(), hard: Bool = false, limit: Double = 240, assisted: Bool = false, tools: [Tool] = []) -> Run {
    var game = Game(level: level, seed: UInt64(seed), kit: kit, hard: hard, assisted: assisted, tools: tools)
    var player = AutoPlayer(seed: UInt64(seed) &+ 7919, skill: skill)
    while !game.isOver && game.elapsed < limit {
        player.act(on: &game, dt: tick)
        _ = game.step(tick)
    }
    return Run(time: game.elapsed, misses: game.misses, score: game.score, chops: game.chops, isWon: game.isWon, isServed: game.orderState.isMet, techniques: game.techniques)
}

/// Hits one spot, or random ones, at a steady speed.
func mash(_ level: Level, seed: Int, period: Double, at spot: Vec?, kit: Kit = Kit(), hard: Bool = false, limit: Double = 60) -> Run {
    var game = Game(level: level, seed: UInt64(seed), kit: kit, hard: hard)
    var rng = SeededRandom(seed: UInt64(seed) &+ 31)
    var next = 0.0
    while !game.isOver && game.elapsed < limit {
        if game.elapsed >= next {
            game.chop(at: spot ?? Vec(.random(in: 50...950, using: &rng), .random(in: 40...420, using: &rng)))
            next = game.elapsed + period
        }
        _ = game.step(tick)
    }
    return Run(time: game.elapsed, misses: game.misses, score: game.score, chops: game.chops, isWon: game.isWon)
}

extension Array where Element == Run {
    var clear: Double { Double(count { $0.isWon }) / Double(Swift.max(count, 1)) }
    func middle(_ value: (Run) -> Double) -> Double {
        let sorted = map(value).sorted()
        return sorted.isEmpty ? 0 : sorted[sorted.count / 2]
    }
}

/// `#expect` cannot hold a mutating call.
func check(_ isRight: Bool, _ text: Comment = "wrong", _ place: SourceLocation = #_sourceLocation) {
    if !isRight { Issue.record(text, sourceLocation: place) }
}
