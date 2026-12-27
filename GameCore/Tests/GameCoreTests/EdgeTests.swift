import Testing

@testable import GameCore

private let dt = 1.0 / 120

/// One fish on one of the real levels.
struct Casting: Sendable, CustomTestStringConvertible {
    let level: Level
    let fish: Int
    var kind: FishKind { level.fish[fish].kind }
    var testDescription: String { "level \(level.id) \(kind.rawValue)" }

    static let all = Level.all.flatMap { level in level.fish.indices.map { Casting(level: level, fish: $0) } }
}

extension Game {
    fileprivate func isDizzy(_ i: Int) -> Bool { if case .dizzy = fish[i].phase { true } else { false } }

    /// Steps until `done`, or fails the test after ten seconds.
    fileprivate mutating func wait(_ done: (Game) -> Bool) {
        for _ in 0..<1200 {
            if done(self) { return }
            _ = step(dt)
        }
        Issue.record("nothing happened in ten seconds")
    }

    /// Scares one fish, waits until it is dizzy and the blade is ready again.
    fileprivate mutating func daze(_ i: Int) {
        chop(at: fish[i].position)
        wait { $0.isDizzy(i) }
        wait { $0.knife.state == .ready }
    }

    /// Chops and steps until the blade has landed.
    fileprivate mutating func land(_ point: Vec) -> [GameEvent] {
        chop(at: point)
        var events: [GameEvent] = []
        for _ in 0..<240 {
            events += step(dt)
            if case .recovering = knife.state, events.contains(where: { if case .chopStarted = $0 { true } else { false } }) {
                break
            }
        }
        return events
    }
}

@Suite struct EdgeTests {
    /// The whole body can be cut, from close to the tail to close to the nose.
    @Test(arguments: Casting.all, [-0.94, -0.5, 0.0, 0.5, 0.94])
    func theWholeBodyCanBeCut(cast: Casting, along: Double) {
        var game = Game(level: cast.level, seed: 11)
        game.daze(cast.fish)
        let fish = game.fish[cast.fish]
        _ = game.land(fish.position + Vec(along * cast.kind.halfLength * fish.heading, 0))
        #expect(game.fish[cast.fish].hitsLeft == cast.kind.hits - 1)
    }

    @Test(arguments: Casting.all, [-1.0, 1.0])
    func justPastTheNoseOrTailIsAMiss(cast: Casting, side: Double) {
        var game = Game(level: cast.level, seed: 11)
        game.daze(cast.fish)
        let events = game.land(game.fish[cast.fish].position + Vec(side * cast.kind.halfLength * 0.97, 0))
        #expect(game.fish[cast.fish].hitsLeft == cast.kind.hits)
        #expect(!events.contains(.flipped(fish: cast.fish)))
        #expect(events.contains { if case .missed = $0 { true } else { false } })
    }

    @Test(arguments: Casting.all, [-1.0, 1.0])
    func theMiddleLineIsTheSameWidthOnEverySide(cast: Casting, side: Double) {
        let tolerance = cast.level.tolerance(for: cast.kind)
        for (off, cuts) in [(tolerance - 0.5, true), (tolerance + 0.5, false)] {
            var game = Game(level: cast.level, seed: 11)
            game.daze(cast.fish)
            let events = game.land(game.fish[cast.fish].position + Vec(0, side * off))
            #expect((game.fish[cast.fish].hitsLeft < cast.kind.hits) == cuts)
            #expect(events.contains(.flipped(fish: cast.fish)) == !cuts)
        }
    }

    /// Even when the blade follows the fish through the air.
    @Test(arguments: Casting.all, 0..<10)
    func aFishInTheAirIsNeverHit(cast: Casting, seed: Int) {
        var game = Game(level: cast.level, seed: UInt64(seed))
        for _ in 0..<600 {
            let wasDizzy = game.isDizzy(cast.fish)
            let before = game.fish[cast.fish].hitsLeft
            if !wasDizzy { game.chop(at: game.fish[cast.fish].position) }
            let events = game.step(dt)
            guard game.fish[cast.fish].hitsLeft < before else { continue }
            // A hit needs a fish on the board: it landed before, or at the
            // latest in this step and ahead of the blade.
            #expect(wasDizzy || events.first == .landed(fish: cast.fish))
        }
    }

    @Test func ofTwoQuickTapsTheSecondWaitsAndBothLand() {
        var game = Game(level: Level.all[0], seed: 1)
        game.chop(at: Vec(40, 40))
        _ = game.step(dt)
        game.chop(at: Vec(960, 40))
        var landed: [GameEvent] = []
        for _ in 0..<120 { landed += game.step(dt).filter { if case .missed = $0 { true } else { false } } }
        #expect(landed == [.missed(Vec(40, 40)), .missed(Vec(960, 40))])
    }

    @Test func aBurstOfTapsKeepsOnlyTheLastOne() {
        var game = Game(level: Level.all[0], seed: 1)
        game.chop(at: Vec(40, 40))
        _ = game.step(dt)
        for x in 1...20 { game.chop(at: Vec(Double(x) * 45, 40)) }
        for _ in 0..<240 { _ = game.step(dt) }
        #expect(game.misses == 2)
    }

    @Test func aFallingBladeDoesNotFollowTheFinger() {
        var game = Game(level: Level.all[0], seed: 1)
        game.chop(at: Vec(40, 40))
        _ = game.step(dt)
        game.moveKnife(to: Vec(900, 400))
        #expect(game.knife.position == Vec(40, 40))
    }

    @Test(arguments: [
        (Vec(-500, -500), Vec(0, 0)), (Vec(5000, 5000), Vec(1000, 460)), (Vec(-1, 230), Vec(0, 230)),
        (Vec(1000, 0), Vec(1000, 0)),
    ])
    func theKnifeStaysOnTheBoard(finger: Vec, knife: Vec) {
        var game = Game(level: Level.all[0], seed: 1)
        game.moveKnife(to: finger)
        #expect(game.knife.position == knife)
        let events = game.land(finger)
        #expect(events.contains(.missed(knife)))
    }

    /// Steam only hides things.
    @Test func steamChangesNothingInPlay() {
        let steamy = Level.all[5]
        let clear = Level(
            id: 6, title: "", hint: "", setting: .stall, fish: steamy.fish, speed: steamy.speed,
            window: steamy.window, aimHelp: steamy.aimHelp)
        var a = Game(level: steamy, seed: 4)
        var b = Game(level: clear, seed: 4)
        for i in 0..<1200 {
            if i % 90 == 0 {
                a.chop(at: a.fish[0].position)
                b.chop(at: b.fish[0].position)
            }
            let (one, other) = (a.step(dt), b.step(dt))
            #expect(one == other)
        }
        #expect(a.fish[0].position == b.fish[0].position)
    }

    @Test func aCutFishIsLeftAloneWhileTheOtherPlaysOn() {
        var game = Game(level: Level.all[8], seed: 3)
        game.daze(0)
        let events = game.land(game.fish[0].position)
        #expect(events.contains { if case .cut(fish: 0, _) = $0 { true } else { false } })
        #expect(!game.isWon)
        let place = game.fish[0].position
        for _ in 0..<10 {
            let events = game.land(place)
            #expect(!events.contains { if case .dodged(fish: 0, _) = $0 { true } else { false } })
            for _ in 0..<60 { _ = game.step(dt) }
        }
        #expect(game.fish[0].position == place)
        #expect(game.fish[0].isCut)
        #expect(!game.fish[1].isCut || game.isWon)
    }

    @Test func theBossDodgesFasterAfterEachHit() {
        var game = Game(level: Level.all[9], seed: 8)
        var leaps: [Int: Double] = [:]
        for hits in 0..<3 {
            // The shortest dodge of each kind it can do at this pace.
            for _ in 0..<40 {
                game.wait { $0.fish[0].phase == .alert }
                if game.fish[0].plan.style == .slide { leaps[hits] = game.fish[0].plan.duration }
                game.daze(0)
            }
            _ = game.land(game.fish[0].position)
            #expect(game.fish[0].hitsTaken == hits + 1)
        }
        #expect(leaps[0]! > leaps[1]! && leaps[1]! > leaps[2]!)
        #expect(game.isWon)
    }

    @Test func helpComesBackEveryFiveMissesAndStaysUnderTheCap() {
        var game = Game(level: Level.all[9], seed: 1)
        var helped: [Int] = []
        for _ in 0..<40 {
            if game.land(Vec(0, 0)).contains(.needsHelp) { helped.append(game.misses) }
            #expect(game.level.dizzyWindow(misses: game.misses) <= Level.windowCap)
            game.wait { $0.knife.state == .ready }
        }
        #expect(helped == [5, 10, 15, 20, 25, 30, 35, 40])
    }

    @Test func nothingHappensAfterTheWin() {
        var game = Game(level: Level.all[0], seed: 1)
        game.daze(0)
        let events = game.land(game.fish[0].position)
        #expect(events.last == .won)
        let time = game.elapsed
        let misses = game.misses
        game.chop(at: Vec(10, 10))
        game.moveKnife(to: Vec(10, 10))
        for _ in 0..<240 {
            let later = game.step(dt)
            #expect(later.isEmpty)
        }
        #expect(game.elapsed == time && game.misses == misses)
    }
}

/// A person who hits the screen without thinking, for thousands of games.
@Suite struct RandomPlayTests {
    @Test(arguments: Level.all.map(\.id), 0..<10)
    func randomPlayNeverBreaksTheGame(id: Int, batch: Int) {
        for i in 0..<40 {
            let seed = UInt64(batch * 40 + i)
            if let problem = play(Level.all[id - 1], seed: seed) {
                Issue.record("level \(id) seed \(seed): \(problem)")
            }
        }
    }

    private func name(_ phase: FishPhase) -> String {
        switch phase {
        case .alert: "alert"
        case .dodging: "dodging"
        case .dizzy: "dizzy"
        case .flipping: "flipping"
        case .stunned: "stunned"
        case .cut: "cut"
        }
    }

    /// Plays 12 seconds. Returns what went wrong. It does not use `#expect` on
    /// every step, because that would take minutes.
    private func play(_ level: Level, seed: UInt64) -> String? {
        var game = Game(level: level, seed: seed)
        var rng = SeededRandom(seed: seed ^ 0xF15F)
        var time = 0.0
        var misses = 0
        var wins = 0
        var busy = [Double](repeating: 0, count: level.fish.count)
        var phases = [String](repeating: "", count: level.fish.count)
        while time < 12 {
            // Frames are not always even.
            let dt = Double.random(in: 0.002...0.05, using: &rng)
            switch Int.random(in: 0..<20, using: &rng) {
            case 0, 1:
                game.chop(at: Vec(.random(in: -100...1100, using: &rng), .random(in: -100...560, using: &rng)))
            case 2: game.chop(at: game.fish.randomElement(using: &rng)!.position)
            case 3: game.moveKnife(to: Vec(.random(in: -100...1100, using: &rng), .random(in: -100...560, using: &rng)))
            default: break
            }
            let events = game.step(dt)
            time += dt
            wins += events.count { $0 == .won }

            guard game.misses >= misses else { return "misses went down" }
            misses = game.misses
            guard game.elapsed.isFinite, game.elapsed >= 0, game.elapsed <= time + 1e-6 else {
                return "impossible time \(game.elapsed) after \(time)"
            }
            let blade = game.knife.position
            guard (0...Board.width).contains(blade.x), (0...Board.height).contains(blade.y) else {
                return "knife left the board"
            }
            for (i, fish) in game.fish.enumerated() {
                let x = Board.xRange(for: fish.kind)
                let y = Board.yRange(for: fish.kind)
                guard x.contains(fish.position.x), y.contains(fish.position.y) else {
                    return "fish at \(fish.position) left the board"
                }
                guard fish.height.isFinite, fish.height >= 0, fish.height <= 171 else { return "height \(fish.height)" }
                guard (0...fish.kind.hits).contains(fish.hitsLeft), fish.isCut == (fish.hitsLeft == 0) else {
                    return "hits \(fish.hitsLeft)"
                }
                let phase = name(fish.phase)
                busy[i] = phase == phases[i] && phase != "alert" && phase != "cut" ? busy[i] + dt : 0
                phases[i] = phase
                // The longest dodge is 0.95 s and the longest window is 1 s.
                guard busy[i] < 1.1 else { return "stuck in \(fish.phase)" }
            }
            guard game.isWon == game.fish.allSatisfy(\.isCut), wins == (game.isWon ? 1 : 0) else { return "wrong win" }
            if game.isWon {
                return game.elapsed > 0.3 ? nil : "won in \(game.elapsed) seconds"
            }
        }
        return nil
    }
}
