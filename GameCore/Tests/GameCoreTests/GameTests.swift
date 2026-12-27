import Testing

@testable import GameCore

private let dt = 1.0 / 120

private func level(
    _ kind: FishKind, at position: Vec = Vec(500, 230), oily: Bool = false, aimHelp: Double = 1
) -> Level {
    Level(
        id: 99, title: "", hint: "", setting: .home, fish: [.init(kind: kind, position: position)],
        oily: oily, aimHelp: aimHelp)
}

extension Game {
    /// Runs until `done`, or fails the test after `limit` seconds.
    fileprivate mutating func run(
        limit: Double = 5, until done: (Game, [GameEvent]) -> Bool
    ) -> [GameEvent] {
        var all: [GameEvent] = []
        for _ in 0..<Int(limit / dt) {
            all += step(dt)
            if done(self, all) { return all }
        }
        Issue.record("nothing happened in \(limit) seconds")
        return all
    }

    fileprivate mutating func runUntilDizzy() {
        _ = run { game, _ in
            if case .dizzy = game.fish[0].phase { true } else { false }
        }
    }

    fileprivate mutating func runUntilAlert() {
        _ = run { game, _ in game.fish[0].phase == .alert }
    }

    /// Scares the fish and waits for it to land.
    fileprivate mutating func scare() {
        chop(at: fish[0].position)
        _ = run { _, events in events.contains { if case .dodged = $0 { true } else { false } } }
        runUntilDizzy()
    }

    /// Chops and returns what happened when the blade landed.
    fileprivate mutating func chopAndLand(_ point: Vec) -> [GameEvent] {
        chop(at: point)
        return run { _, events in
            events.contains {
                switch $0 {
                case .missed, .cut, .bossHit: true
                default: false
                }
            }
        }
    }
}

@Suite struct DodgeTests {
    @Test(arguments: FishKind.allCases, 0..<20)
    func firstChopIsAlwaysDodged(kind: FishKind, seed: Int) {
        var game = Game(level: level(kind), seed: UInt64(seed))
        let events = game.chopAndLand(game.fish[0].position)
        #expect(events.contains(.missed(Vec(500, 230))))
        #expect(!game.fish[0].isCut)
        #expect(game.misses == 1)
    }

    /// The eyes and body show `plan`, so the fish must land where it said.
    @Test(arguments: FishKind.allCases, 0..<20)
    func fishLandsWhereItsTellPointed(kind: FishKind, seed: Int) {
        var game = Game(level: level(kind), seed: UInt64(seed))
        game.moveKnife(to: game.fish[0].position)
        _ = game.step(dt)
        let tell = game.fish[0].plan
        game.scare()
        #expect(game.fish[0].position == tell.landing)
    }

    @Test(arguments: [-60.0, 60.0], 0..<20)
    func roHopsAwayFromTheBlade(side: Double, seed: Int) {
        var game = Game(level: level(.ro), seed: UInt64(seed))
        game.chop(at: Vec(500 + side, 230))
        game.runUntilDizzy()
        #expect((game.fish[0].position.x - 500) * side < 0)
        #expect(abs(game.fish[0].position.x - 500) >= 189)
    }

    @Test func corneredRoJumpsOverTheKnife() {
        var game = Game(level: level(.ro, at: Vec(910, 230)), seed: 1)
        game.chop(at: Vec(870, 230))
        game.runUntilDizzy()
        #expect(game.fish[0].position.x < 800)
    }

    @Test(arguments: 0..<20)
    func locSlidesTheWayItsHeadPointsThenTurns(seed: Int) {
        var game = Game(level: level(.loc, at: Vec(300, 230)), seed: UInt64(seed))
        let heading = game.fish[0].heading
        let start = game.fish[0].position
        game.chop(at: start)
        let events = game.run { game, _ in
            #expect(game.fish[0].height == 0, "a slide never leaves the board")
            if case .dizzy = game.fish[0].phase { return true } else { return false }
        }
        #expect(events.contains(.dodged(fish: 0, .slide)))
        #expect((game.fish[0].position.x - start.x) * heading >= 290)
        #expect(game.fish[0].heading == -heading)
    }

    @Test func oilMakesSlidesLonger() {
        func slide(oily: Bool) -> Double {
            var game = Game(level: level(.loc, at: Vec(150, 230), oily: oily), seed: 3)
            let start = game.fish[0].position.x
            game.scare()
            return game.fish[0].position.x - start
        }
        #expect(slide(oily: true) > slide(oily: false) * 1.4)
    }

    @Test(arguments: 0..<20)
    func treHopsOutAndBack(seed: Int) {
        var game = Game(level: level(.tre), seed: UInt64(seed))
        var furthest = 0.0
        game.chop(at: Vec(500, 230))
        _ = game.run { game, _ in
            furthest = max(furthest, abs(game.fish[0].position.x - 500))
            if case .dizzy = game.fish[0].phase { return true } else { return false }
        }
        #expect(furthest > 140)
        #expect(abs(game.fish[0].position.x - 500) <= 30)
        #expect(game.fish[0].position.y == 230)
    }

    @Test(arguments: 0..<20)
    func chepLeapsAndLandsInTheSamePlace(seed: Int) {
        var game = Game(level: level(.chep), seed: UInt64(seed))
        var top = 0.0
        game.chop(at: Vec(500, 230))
        _ = game.run { game, _ in
            top = max(top, game.fish[0].height)
            #expect(game.fish[0].position == Vec(500, 230))
            if case .dizzy = game.fish[0].phase { return true } else { return false }
        }
        #expect(top > 160)
    }

    @Test func bossMixesAllDodges() {
        var game = Game(level: level(.ho), seed: 5)
        var seen: Set<DodgeStyle> = []
        for _ in 0..<30 {
            seen.insert(game.fish[0].plan.style)
            game.scare()
            game.runUntilAlert()
        }
        #expect(seen == Set(DodgeStyle.allCases))
    }

    @Test(arguments: FishKind.allCases, 0..<10)
    func fishStaysOnTheBoard(kind: FishKind, seed: Int) {
        var game = Game(level: level(kind, oily: true), seed: UInt64(seed))
        for _ in 0..<15 {
            game.scare()
            let fish = game.fish[0]
            #expect(fish.position.x >= kind.halfLength && fish.position.x <= Board.width - kind.halfLength)
            #expect(fish.position.y >= kind.halfHeight && fish.position.y <= Board.height - kind.halfHeight)
            game.runUntilAlert()
        }
    }

    @Test func farChopIsAMissWithoutADodge() {
        var game = Game(level: level(.ro, at: Vec(800, 350)), seed: 1)
        let events = game.chopAndLand(Vec(100, 60))
        #expect(events.contains(.missed(Vec(100, 60))))
        #expect(!events.contains { if case .dodged = $0 { true } else { false } })
        #expect(events.contains { if case .teased = $0 { true } else { false } })
        #expect(game.fish[0].phase == .alert)
    }
}

@Suite struct CutTests {
    @Test(arguments: [FishKind.ro, .loc, .tre, .chep])
    func chopOnTheMiddleLineWhileDizzyCuts(kind: FishKind) {
        var game = Game(level: level(kind), seed: 2)
        game.scare()
        let events = game.chopAndLand(game.fish[0].position)
        #expect(events.contains(.cut(fish: 0, offset: 0)))
        #expect(events.contains(.won))
        #expect(game.isWon)
        #expect(game.misses == 1, "only the chop that scared the fish")
    }

    @Test(arguments: FishKind.allCases, [-1.0, 1.0])
    func middleLineRule(kind: FishKind, side: Double) {
        for (off, cuts) in [(kind.middleTolerance - 1, true), (kind.middleTolerance + 1, false)] {
            var game = Game(level: level(kind), seed: 2)
            game.scare()
            let events = game.chopAndLand(game.fish[0].position + Vec(0, side * off))
            #expect(events.contains(.flipped(fish: 0)) == !cuts)
            #expect((game.fish[0].hitsLeft < kind.hits) == cuts)
            #expect(game.misses == (cuts ? 1 : 2))
        }
    }

    @Test func aimHelpWidensTheMiddleLine() {
        for (help, cuts) in [(1.0, false), (1.4, true)] {
            var game = Game(level: level(.ro, aimHelp: help), seed: 2)
            game.scare()
            _ = game.chopAndLand(game.fish[0].position + Vec(0, FishKind.ro.middleTolerance + 5))
            #expect(game.isWon == cuts)
        }
    }

    @Test func theClockStartsWithTheFirstTouch() {
        var game = Game(level: Level.all[0], seed: 1)
        for _ in 0..<240 { _ = game.step(dt) }
        #expect(game.elapsed == 0)
        game.moveKnife(to: Vec(100, 100))
        for _ in 0..<120 { _ = game.step(dt) }
        #expect(abs(game.elapsed - 1) < 0.001)
    }

    @Test func chopBesideADizzyFishMisses() {
        var game = Game(level: level(.ro), seed: 2)
        game.scare()
        let events = game.chopAndLand(game.fish[0].position + Vec(FishKind.ro.halfLength + 5, 0))
        #expect(!events.contains { if case .cut = $0 { true } else { false } })
        #expect(!events.contains(.flipped(fish: 0)))
    }

    @Test func fishInTheAirCannotBeCut() {
        var game = Game(level: level(.chep), seed: 2)
        _ = game.chopAndLand(Vec(500, 230))
        // The blade is back up long before the fish is down.
        _ = game.chopAndLand(Vec(500, 230))
        #expect(!game.fish[0].isCut)
        #expect(game.misses == 2)
    }

    @Test func fishRecoversWhenTheWindowRunsOut() {
        var game = Game(level: level(.chep), seed: 2)
        game.scare()
        game.runUntilAlert()
        _ = game.chopAndLand(game.fish[0].position)
        #expect(!game.fish[0].isCut)
    }

    @Test func noFishCanBeCutInAFifthOfASecond() {
        for level in Level.all {
            for seed in 0..<20 {
                var game = Game(level: level, seed: UInt64(seed))
                // A perfect robot: no delay and no aiming error.
                var robot = AutoPlayer(seed: 1, aimError: 0, delay: 0...0)
                while !game.isWon && game.elapsed < 0.3 {
                    robot.act(on: &game)
                    _ = game.step(dt)
                }
                #expect(!game.isWon)
            }
        }
    }

    @Test func aChopDuringRecoveryWaitsForTheBlade() {
        var game = Game(level: level(.ro, at: Vec(800, 350)), seed: 1)
        _ = game.chopAndLand(Vec(100, 60))
        let landed = game.elapsed
        let events = game.chopAndLand(Vec(200, 60))
        #expect(events.contains(.missed(Vec(200, 60))))
        #expect(game.elapsed - landed >= Knife.recoverTime + Knife.fallTime - 2 * dt)
    }
}

@Suite struct WindowTests {
    @Test func windowGrowsWithMissesUpToACap() {
        for level in Level.all {
            #expect(level.dizzyWindow(misses: 0) == level.window)
            #expect(level.dizzyWindow(misses: 1) > level.window)
            #expect(level.dizzyWindow(misses: 1) - level.window < 0.05, "it grows slowly")
            #expect(level.dizzyWindow(misses: 1000) == Level.windowCap)
        }
    }

    @Test func fiveMissesBringHelp() {
        var game = Game(level: level(.ro, at: Vec(800, 350)), seed: 1)
        for miss in 1...5 {
            let events = game.chopAndLand(Vec(100, 60))
            #expect(events.contains(.needsHelp) == (miss == 5))
        }
        let level = Level.all[6]
        #expect(level.dizzyWindow(misses: 5) - level.dizzyWindow(misses: 4) > 0.1)
    }

    @Test func aDizzyFishStaysDizzyForTheWholeWindow() {
        var game = Game(level: level(.ro), seed: 4)
        game.scare()
        let start = game.elapsed
        let window = game.level.dizzyWindow(misses: game.misses)
        game.runUntilAlert()
        #expect(abs(game.elapsed - start - window) <= 2 * dt)
    }
}

@Suite struct BossTests {
    @Test func bossNeedsThreeHitsAndSpeedsUp() {
        var game = Game(level: Level.all[9], seed: 8)
        var paces: [Double] = []
        for left in [2, 1] {
            paces.append(game.fish[0].pace)
            game.scare()
            let events = game.chopAndLand(game.fish[0].position)
            #expect(events.contains(.bossHit(fish: 0, hitsLeft: left)))
            #expect(!game.isWon)
            // A hit does not leave it open for the next one.
            _ = game.chopAndLand(game.fish[0].position)
            #expect(game.fish[0].hitsLeft == left)
            game.runUntilAlert()
        }
        paces.append(game.fish[0].pace)
        #expect(paces[0] < paces[1] && paces[1] < paces[2])
        // The chop above may have scared it. Start from a calm fish.
        game.scare()
        let events = game.chopAndLand(game.fish[0].position)
        #expect(events.contains(.won))
    }
}

@Suite struct LevelTests {
    @Test func levelsFollowThePlan() {
        let kinds = Level.all.map { $0.fish.map(\.kind) }
        #expect(
            kinds == [
                [.ro], [.ro], [.loc], [.loc], [.tre], [.tre], [.chep], [.chep], [.ro, .loc], [.ho],
            ])
        #expect(Level.all.map(\.id) == Array(1...10))
        #expect(Level.all.filter(\.oily).map(\.id) == [4, 8])
        #expect(Level.all.filter(\.steamy).map(\.id) == [6])
        #expect(Level.all.allSatisfy { !$0.title.isEmpty && !$0.hint.isEmpty })
    }

    /// A simulated person with a human delay and shaky aim wins every level.
    @Test(arguments: Level.all.map(\.id), 0..<25)
    func everyLevelCanBeWon(id: Int, seed: Int) {
        var game = Game(level: Level.all[id - 1], seed: UInt64(seed))
        var player = AutoPlayer(seed: UInt64(seed) + 1000)
        while !game.isWon && game.elapsed < 60 {
            player.act(on: &game)
            _ = game.step(dt)
        }
        #expect(game.isWon, "level \(id) seed \(seed) not won in 60 s")
        #expect(game.misses >= 1)
    }

    /// Slow hands and poor aim are enough for the levels that teach the game.
    @Test(arguments: 1...3, 0..<40)
    func aBeginnerClearsTheFirstLevels(id: Int, seed: Int) {
        var game = Game(level: Level.all[id - 1], seed: UInt64(seed))
        var player = AutoPlayer.beginner(seed: UInt64(seed) + 500)
        while !game.isWon && game.elapsed < 45 {
            player.act(on: &game)
            _ = game.step(dt)
        }
        #expect(game.isWon, "level \(id) seed \(seed) not won in 45 s")
        #expect(game.misses <= 12)
    }

    @Test func eachSettingHasTwoLevelsAndTheGameGetsHarder() {
        #expect(Level.all.map(\.setting) == Setting.allCases.flatMap { [$0, $0] })
        for (easy, hard) in zip(Level.all.prefix(8), Level.all.prefix(8).dropFirst()) {
            #expect(easy.window >= hard.window)
        }
    }

    @Test func twoFishMustBothBeCut() {
        var game = Game(level: Level.all[8], seed: 1)
        var player = AutoPlayer(seed: 1)
        while !game.fish.contains(where: \.isCut) && game.elapsed < 60 {
            player.act(on: &game)
            _ = game.step(dt)
        }
        #expect(!game.isWon)
        #expect(game.fish.filter(\.isCut).count == 1)
    }
}
