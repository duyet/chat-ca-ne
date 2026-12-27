import Testing

@testable import GameCore

@Suite struct BubbleTests {
    /// Real games: every bubble has a clear place, and nearly every line gets one.
    @Test(arguments: 1...20) func bubblesCoverNothing(id: Int) {
        var (said, silent) = (0, 0)
        for seed in 0..<8 {
            var game = Game(level: Level.all[id - 1], seed: UInt64(seed))
            var player = AutoPlayer(seed: UInt64(seed), skill: .average)
            while !game.isOver, game.elapsed < 60 {
                player.act(on: &game)
                for event in game.step(tick) {
                    guard case .teased(let fish, _, _, _) = event else { continue }
                    let hint = said % 2 == 0
                    // Two full lines of text.
                    guard let box = Bubble.place(size: Vec(Bubble.mostWidth + 52, 108), for: fish, in: game, hint: hint) else {
                        silent += 1
                        continue
                    }
                    said += 1
                    #expect(Bubble.isClear(box, in: game, hint: hint))
                    #expect(box.centre.x - box.half.x >= -31 && box.centre.x + box.half.x <= Board.width + 31)
                    #expect(box.centre.y - box.half.y >= -1 && box.centre.y + box.half.y <= Board.height + 21)
                }
            }
        }
        #expect(said > 0 && silent * 5 <= said, "\(silent) of \(said + silent) had no room")
    }

    /// The last words stand next to the two halves, not on them.
    @Test func lastWordsLeaveTheHalvesInView() throws {
        var game = Game(level: Level.all[5], seed: 3)
        var player = AutoPlayer(seed: 3, skill: .expert)
        while !game.isOver, game.elapsed < 90 {
            player.act(on: &game)
            _ = game.step(tick)
        }
        try #require(game.isWon)
        let fish = try #require(game.fish.last)
        let box = try #require(Bubble.place(size: Vec(400, 60), for: fish.id, in: game, hint: false))
        #expect(!box.touches(Box(fish.position, half: Vec(fish.kind.halfLength, fish.kind.halfHeight))))
    }

    @Test func aFishInTheWayIsNoticed() {
        let game = board("l2", at: Vec(300, 230))
        #expect(!Bubble.isClear(Box(Vec(300, 250), half: Vec(100, 40)), in: game))
        #expect(Bubble.isClear(Box(Vec(800, 60), half: Vec(100, 40)), in: game))
        #expect(!Bubble.isClear(Box(Vec(500, 420), half: Vec(100, 40)), in: game, hint: true))
    }
}
