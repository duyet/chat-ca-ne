import Testing

@testable import GameCore

/// A quiet board with one fish of each kind asked for.
func board(_ fish: String, at place: Vec = Vec(500, 230), seed: UInt64 = 1, kit: Kit = Kit(), hard: Bool = false, _ change: (inout Level) -> Void = { _ in }) -> Game {
    var level = Level(99, .home, fish, change)
    if hard { level.hardLimit = 6 }
    var game = Game(level: level, seed: seed, kit: kit, hard: hard)
    if level.atOnce == 1 { game.fish[0].position = place }
    return game
}

extension Game {
    /// Runs until `done`, or fails the test.
    @discardableResult
    mutating func run(limit: Double = 6, until done: (Game, [GameEvent]) -> Bool) -> [GameEvent] {
        var all: [GameEvent] = []
        for _ in 0..<Int(limit / tick) {
            all += step(tick)
            if done(self, all) { return all }
        }
        Issue.record("nothing happened in \(limit) seconds: \(fish.map(\.phase)), \(knife.state)")
        return all
    }

    mutating func rest(_ seconds: Double) { for _ in 0..<Int(seconds / tick) { _ = step(tick) } }

    @discardableResult
    mutating func untilDizzy(_ i: Int = 0) -> [GameEvent] {
        run { game, _ in if case .dizzy = game.fish[i].phase { true } else { false } }
    }

    /// Scares a fish and waits until it has landed and the blade is up.
    @discardableResult
    mutating func daze(_ i: Int = 0) -> [GameEvent] {
        chop(at: fish[i].position)
        return untilDizzy(i)
    }

    /// Chops and runs until that blade has hit the board.
    @discardableResult
    mutating func land(_ blow: Chop) -> [GameEvent] {
        chop(blow)
        return run { game, events in
            if case .recovering = game.knife.state { events.contains { $0 == .chopStarted(blow) } } else { false }
        }
    }

    @discardableResult
    mutating func land(_ point: Vec) -> [GameEvent] { land(Chop(at: point)) }

    /// Waits until the slicing is over.
    @discardableResult
    mutating func dine() -> [GameEvent] { run { game, _ in game.feasts.isEmpty } }

    /// Lays a fish down dizzy, turned by `angle`.
    mutating func lay(_ i: Int = 0, at place: Vec, angle: Double = 0, window: Double = 3) {
        fish[i].position = place
        fish[i].angle = angle
        fish[i].phase = .dizzy(remaining: window, total: window)
        // Past the perfect moment.
        rest(0.3)
    }
}

extension [GameEvent] {
    var hits: Int { count { if case .hit = $0 { true } else if case .cut = $0 { true } else { false } } }
    var scratches: Int { count { if case .scratched = $0 { true } else { false } } }
    var misses: Int { count { if case .missed = $0 { true } else { false } } }
    var dodges: [DodgeStyle] { compactMap { if case .dodged(_, let style) = $0 { style } else { nil } } }
    var techniques: [Technique] { compactMap { if case .technique(let one) = $0 { one } else { nil } } }
    var causes: [TauntCause] { compactMap { if case .teased(_, let cause, _, _) = $0 { cause } else { nil } } }
}

private let kinds: [(String, FishKind)] = [("r", .ro), ("l", .loc), ("t", .tre), ("c", .chep), ("h", .ho)]

@Suite struct DodgeTests {
    @Test(arguments: FishKind.allCases, 0..<20) func anAlertFishIsNeverHit(kind: FishKind, seed: Int) {
        let letter = kinds.first { $0.1 == kind }!.0
        var game = board(letter + "2", seed: UInt64(seed))
        let events = game.land(game.fish[0].position)
        #expect(events.dodges.count == 1 && events.hits == 0)
        #expect(events.misses == 1)
    }

    /// Every move of every fish from every part of the board: it stays on the
    /// board and never comes down where the knife went.
    @Test(arguments: FishKind.allCases, DodgeStyle.allCases) func everyLandingIsOnTheBoardAndOffTheKnife(kind: FishKind, style: DodgeStyle) {
        var rng = SeededRandom(seed: 9)
        for _ in 0..<400 {
            var fish = Fish(id: 0, kind: kind, position: Vec(.random(in: 0...1000, using: &rng), .random(in: 0...460, using: &rng)), heading: rng.chance(0.5) ? 1 : -1)
            fish.becomeAlert(rng: &rng)
            let knife = fish.position + Vec(.random(in: -90...90, using: &rng), .random(in: -60...60, using: &rng))
            let world = Surroundings(knife: Board.clamp(knife), isOily: rng.chance(0.5), speed: 1, shelter: Vec(300, 200), loot: Vec(700, 300))
            let plan = fish.plan(style, world).plan
            let spot = plan.landing
            guard Board.xRange(for: kind, angle: plan.angle).contains(spot.x), Board.yRange(for: kind, angle: plan.angle).contains(spot.y) else {
                Issue.record("\(kind) \(style) lands at \(spot)")
                return
            }
            #expect((0.2...1.2).contains(plan.duration))
            if style != .hide, style != .grab {
                fish.angle = 0
                if case .hit = fish.contact(with: Chop(at: world.knife), tolerance: kind.middleTolerance, at: spot, angle: 0) {
                    Issue.record("\(kind) \(style) lands under the knife: \(spot), knife \(world.knife)")
                    return
                }
            }
        }
    }

    /// The tell: the plan shown before the blade moves is the one it follows.
    @Test(arguments: 3...20, 0..<6) func theTellIsTrue(id: Int, seed: Int) {
        var level = Level.all[id - 1]
        // Thirty chops at fish that dodge them all would lose the game.
        level.chopLimit = 0
        var game = Game(level: level, seed: UInt64(seed))
        game.touch(at: Vec(20, 20))
        for _ in 0..<30 {
            game.run(limit: 12) { game, _ in game.knife.state == .ready && game.fish.contains { $0.phase == .alert && $0.fake == nil && $0.calmFor > 0.3 } }
            guard let i = game.fish.firstIndex(where: { $0.phase == .alert && $0.fake == nil }) else { continue }
            // The knife hovers over it, like a finger that came down.
            game.touch(at: game.fish[i].position)
            game.rest(0.3)
            guard game.fish[i].phase == .alert else { continue }
            let shown = game.fish[i].plan
            game.chop(at: game.knife.position)
            _ = game.step(tick)
            if case .dodging(let plan, _, _) = game.fish[i].phase {
                #expect((plan.landing - shown.landing).length < 60 || plan.style != shown.style)
                #expect(plan.style == shown.style)
            }
        }
    }

    @Test func locSlidesTheWayItsHeadPointsThenTurns() {
        for seed in 0..<20 {
            var game = board("l", at: Vec(300, 230), seed: UInt64(seed))
            _ = game.step(tick)
            let heading = game.fish[0].heading
            let start = game.fish[0].position.x
            #expect(game.daze().contains(.dodged(fish: 0, .slide)))
            #expect((game.fish[0].position.x - start) * heading > 250)
            #expect(game.fish[0].heading == -heading)
        }
    }

    @Test func oilMakesSlidesLonger() {
        func slide(_ oily: Bool) -> Double {
            var game = board("l", at: Vec(150, 230), seed: 3) { $0.oily = oily }
            game.daze()
            return game.fish[0].position.x
        }
        #expect(slide(true) > slide(false) + 100)
    }

    @Test func aTiredFishJumpsShorterAndRecoversInPeace() {
        var game = board("r", seed: 4)
        for _ in 0..<12 where !game.fish[0].isTired {
            game.run { game, _ in game.fish[0].phase == .alert }
            game.daze()
        }
        #expect(game.fish[0].isTired)
        game.rest(5)
        #expect(!game.fish[0].isTired)
    }
}

@Suite struct CutTests {
    @Test(arguments: kinds.map(\.1)) func aChopOnTheMiddleLineOfADizzyFishCuts(kind: FishKind) {
        var game = board(kinds.first { $0.1 == kind }!.0)
        game.daze()
        game.rest(0.2)
        let events = game.land(game.fish[0].position) + game.dine()
        #expect(events.hits == 1 && events.contains(.won) && game.isWon)
        #expect(game.misses == 1, "only the chop that scared it")
    }

    @Test(arguments: kinds.map(\.1), [-1.0, 1.0]) func offTheMiddleLineIsAScratch(kind: FishKind, side: Double) {
        for (off, cuts) in [(kind.middleTolerance - 0.5, true), (kind.middleTolerance + 0.5, false)] {
            var game = board(kinds.first { $0.1 == kind }!.0 + "2")
            game.lay(at: Vec(500, 230))
            let events = game.land(Vec(500, 230 + side * off))
            #expect(events.hits == (cuts ? 1 : 0) && events.scratches == (cuts ? 0 : 1))
            if !cuts { #expect(events.causes.contains(.scratch)) }
        }
    }

    @Test(arguments: kinds.map(\.1), [-0.94, -0.5, 0.5, 0.94]) func theWholeBodyCanBeCut(kind: FishKind, along: Double) {
        var game = board(kinds.first { $0.1 == kind }!.0)
        game.lay(at: Vec(500, 230))
        let heading = game.fish[0].heading
        let events = game.land(Vec(500 + along * kind.halfLength * heading, 230))
        let cut = events.compactMap { if case .cut(_, let cut) = $0 { cut } else { nil } }.first
        #expect(abs((cut?.offset ?? 9) - along) < 0.001, "the cut is where the blade was")
    }

    @Test func aFishInTheAirIsNotHit() {
        var game = board("c", seed: 2)
        game.land(Vec(500, 230))
        let events = game.land(game.fish[0].position)
        #expect(events.hits == 0)
    }

    @Test func aBurstOfTapsKeepsOnlyTheLastOne() {
        var game = board("r")
        game.chop(at: Vec(40, 40))
        _ = game.step(tick)
        for x in 1...20 { game.chop(at: Vec(Double(x) * 45, 40)) }
        game.rest(2)
        #expect(game.chops == 2)
    }

    /// No tap is ever lost: with the knife ready, the blade falls in the next step.
    @Test(arguments: 1...20) func aReadyKnifeAlwaysAnswers(id: Int) {
        var game = Game(level: Level.all[id - 1], seed: 5, assisted: true)
        var rng = SeededRandom(seed: 6)
        while game.elapsed < 40, !game.isOver {
            // Without a chop left, the knife only waits for the end.
            if game.knife.state == .ready, game.chopsLeft != 0, rng.chance(0.02) {
                let point = Vec(.random(in: 0...1000, using: &rng), .random(in: 0...460, using: &rng))
                game.chop(at: point)
                let events = game.step(tick)
                #expect(events.contains(.chopStarted(Chop(at: point))) || game.isOver)
            } else {
                _ = game.step(tick)
            }
        }
    }

    @Test func theClockStartsWithTheFirstTouch() {
        var game = Game(level: Level.all[0], seed: 1)
        game.rest(2)
        #expect(game.elapsed == 0)
        game.touch(at: Vec(100, 100))
        game.rest(1)
        #expect(abs(game.elapsed - 1) < 0.02)
    }

    @Test func theNextFishComesAndTheWinNeedsAllOfThem() {
        var game = board("r r")
        game.daze()
        #expect(!(game.land(game.fish[0].position) + game.dine()).contains(.won))
        let events = game.run { $1.contains(.entered(fish: 1)) }
        #expect(!events.contains(.won))
        game.run { game, _ in game.fish[1].phase == .alert }
        game.daze(1)
        #expect((game.land(game.fish[1].position) + game.dine()).contains(.won))
    }

    @Test func nothingHappensAfterTheWin() {
        var game = board("r")
        game.daze()
        game.land(game.fish[0].position)
        game.dine()
        let (time, score) = (game.elapsed, game.score)
        game.chop(at: Vec(10, 10))
        for _ in 0..<200 {
            let events = game.step(tick)
            #expect(events.isEmpty)
        }
        #expect(game.elapsed == time && game.score == score)
    }
}

@Suite struct LimitTests {
    @Test func outOfChopsIsALossThatSaysHowClose() {
        var game = board("r r", hard: true)
        var events: [GameEvent] = []
        while !game.isOver { events = game.land(Vec(20, 20)) + game.step(tick) }
        #expect(game.isLost && !game.isWon && game.chops == 6)
        #expect(events.contains(.lost) && game.hitsMissing == 2)
        #expect(events.causes.contains(.lost))
        let after = game.step(tick)
        #expect(after.isEmpty)
    }

    /// The last chop still counts.
    @Test func theLastChopCanWin() {
        var game = board("r", hard: true)
        for _ in 0..<5 { game.land(Vec(20, 20)) }
        #expect(game.chopsLeft == 1)
        game.lay(at: Vec(600, 230))
        #expect((game.land(Vec(600, 230)) + game.dine()).contains(.won))
    }

    @Test func theHelpGrowsWithMissesAndHasACap() {
        for level in Level.all {
            #expect(level.dizzyWindow(streak: 0) == level.window)
            #expect(level.dizzyWindow(streak: 8) > level.window)
            #expect(level.dizzyWindow(streak: 1000) <= level.window + Level.mostHelp + 1e-9)
            #expect(level.dizzyWindow(streak: 1000, isHard: true) < level.window)
        }
    }

    /// People need 0.27 s to see something on a phone and act, and the blade
    /// 0.09 s to fall. Only hard mode asks for guessing.
    @Test func normalWindowsLeaveTimeToReact() {
        for level in Level.all { #expect(level.window >= 0.36 + 0.04) }
    }

    @Test func helpIsOfferedNeverForced() {
        let level = Level.all[18]
        let plain = Game(level: level, seed: 1, losses: 20)
        let helped = Game(level: level, seed: 1, assisted: true, losses: 20)
        #expect(plain.chopLimit == level.chopLimit && plain.level.window == level.window)
        #expect(helped.chopLimit > plain.chopLimit && helped.level.window > plain.level.window)
        #expect(!Game(level: level, seed: 1, hard: true, assisted: true).isAssisted)
    }

    @Test func aPlayerWhoNeverChopsWinsInTheEnd() {
        var game = Game(level: Level.all[4], seed: 1)
        game.touch(at: Vec(10, 10))
        let events = game.run(limit: 70) { game, _ in game.isOver }
        #expect(game.isSpared && game.isWon && events.contains(.spared) && game.elapsed >= 60)
        var other = Game(level: Level.all[4], seed: 1)
        other.land(Vec(10, 10))
        other.rest(80)
        #expect(!other.isWon)
    }
}

@Suite struct LevelTests {
    @Test func twentyLevelsFourInEachPlace() {
        #expect(Level.all.map(\.id) == Array(1...20))
        #expect(Level.all.map(\.setting) == Setting.allCases.flatMap { Array(repeating: $0, count: 4) })
    }

    @Test func itGetsHarder() {
        for (easy, hard) in zip(Level.all.dropLast(), Level.all.dropLast().dropFirst()) {
            #expect(easy.window >= hard.window)
        }
        // Quicker than this is no game for people.
        #expect((Level.all + Level.hidden).allSatisfy { $0.window >= 0.36 })
        #expect(Level.all.prefix(2).allSatisfy { $0.smart == 0 && $0.chopLimit == 0 })
        #expect(Level.all.suffix(4).allSatisfy { $0.smart >= 0.8 })
    }

    /// No level brings two new things of the same sort at once.
    @Test func newThingsComeOneAtATime() {
        var techniques: Set<Technique> = []
        var toppings: Set<ToppingKind> = [.tomato, .golden]
        for level in Level.all + Level.hidden {
            if let new = level.teaches { check(techniques.insert(new).inserted) }
            let fresh = Set(level.toppings).subtracting(toppings)
            #expect(fresh.count <= 1, "level \(level.id) brings \(fresh)")
            toppings.formUnion(fresh)
        }
        #expect(techniques.count == Technique.allCases.count)
        // Hard mode comes after the normal level, with one extra at most.
        for level in Level.all {
            let fresh = Set(level.hardToppings).subtracting(toppings)
            #expect(fresh.count == level.hardToppings.count && fresh.count <= 1)
            toppings.formUnion(fresh)
        }
        #expect(toppings == Set(ToppingKind.allCases))
    }

    @Test(arguments: Technique.allCases) func thePracticeBoardNeverEnds(technique: Technique) {
        var game = Game(level: .practice(technique), seed: 2)
        var player = AutoPlayer(seed: 2, skill: [.corner, .slice].contains(technique) ? .only(technique) : .expert)
        while game.elapsed < 70 {
            player.act(on: &game)
            _ = game.step(tick)
        }
        #expect(!game.isOver && game.fish.count(where: \.isCut) > 5)
        #expect(game.techniques[technique] ?? 0 > 0, "it can be practised here")
    }
}

@Suite struct BossTests {
    /// Three phases of two hits, each with something new.
    @Test func threePhases() {
        var game = Game(level: Level.all[19], seed: 8, assisted: true)
        var styles: [Int: Set<DodgeStyle>] = [:]
        var charged: Set<Int> = []
        var changes: [Int] = []
        for hit in 0..<6 {
            for _ in 0..<14 {
                let phase = game.fish[0].bossPhase
                game.knife.queued = nil
                game.fish[0].becomeAlertForTest()
                if phase == 2 { game.fish[0].chargeIn = 0.01 }
                for event in game.run(limit: 3, until: { _, events in !events.dodges.isEmpty || events.contains { if case .charging = $0 { true } else { false } } }, chopping: true) {
                    if case .dodged(0, let style) = event { styles[phase, default: []].insert(style) }
                    if case .charging = event { charged.insert(phase) }
                }
            }
            game.fish[0].phase = .dizzy(remaining: 1, total: 2)
            game.toppings = []
            game.knife.state = .ready
            let events = game.land(game.fish[0].position)
            #expect(game.fish[0].hitsLeft == 5 - hit)
            for event in events { if case .bossPhase(_, let phase) = event { changes.append(phase) } }
        }
        #expect(changes == [1, 2])
        #expect(styles[0]?.contains(.whirl) == false && styles[1]?.contains(.whirl) == true)
        #expect(charged == [2])
        // Its moves are its own.
        #expect(Set(styles.values.joined()).isSubset(of: [.surge, .flop, .whirl]))
    }

    @Test func aChopInTheFlashStopsIt() {
        var game = Game(level: Level.all[19], seed: 8)
        game.fish[0].phase = .charging(remaining: 0.3, total: 1.1)
        game.toppings = []
        let events = game.land(game.fish[0].position)
        #expect(events.contains(.interrupted(fish: 0)))
        #expect(game.fish[0].isOpen)
    }

    @Test func withoutAChopTheBoardShakes() {
        var game = Game(level: Level.all[19], seed: 8)
        game.fish[0].phase = .charging(remaining: 0.3, total: 1.1)
        let events = game.run { $1.contains(.quake(fish: 0)) }
        #expect(!events.isEmpty && game.toppings.isEmpty && game.effects.wild > 0)
    }
}

extension Fish {
    fileprivate mutating func becomeAlertForTest() {
        phase = .alert
        position = Vec(500, 230)
        fake = nil
        mood = .calm
        stamina = 5
        hasTricked = true
        rolls.noise &+= 77
        thinkIn = 0
    }
}

extension Game {
    fileprivate mutating func run(limit: Double, until done: (Game, [GameEvent]) -> Bool, chopping: Bool) -> [GameEvent] {
        var all: [GameEvent] = []
        for i in 0..<Int(limit / tick) {
            all += step(tick)
            if done(self, all) || isOver { return all }
            if chopping, i == 6 { chop(at: fish[0].position) }
        }
        return all
    }
}
