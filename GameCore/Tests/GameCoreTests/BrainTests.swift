import Testing

@testable import GameCore

@Suite struct BrainTests {
    /// What a cá rô at this place would do, over many moods.
    private func choices(_ kind: FishKind, smart: Double, knife: Vec = Vec(500, 230), memory: Memory = Memory()) -> [DodgeStyle: Int] {
        let level = Level(99, .home, "r") {
            $0.smart = smart
            $0.moves = Set(DodgeStyle.allCases)
        }
        var rng = SeededRandom(seed: 5)
        var counts: [DodgeStyle: Int] = [:]
        for _ in 0..<400 {
            var fish = Fish(id: 0, kind: kind, position: Vec(500, 230), heading: 1)
            fish.becomeAlert(rng: &rng)
            fish.think(Surroundings(knife: knife, isOily: false, speed: 1), level: level, memory: memory)
            counts[fish.plan.style, default: 0] += 1
        }
        return counts
    }

    @Test(arguments: FishKind.allCases) func aSimpleFishOnlyKnowsItsOwnMove(kind: FishKind) {
        #expect(choices(kind, smart: 0) == [kind.signature: 400])
    }

    @Test(arguments: [FishKind.ro, .loc, .tre, .chep]) func aCleverFishUsesManyMoves(kind: FishKind) {
        #expect(choices(kind, smart: 0.8).count >= 5)
    }

    /// The memory really changes the answer.
    @Test func movesThatGotItHitAreAvoided() {
        let before = choices(.chep, smart: 0.8)
        let favourite = before.max { $0.value < $1.value }!.key
        var memory = Memory()
        for _ in 0..<3 { memory.wasHit(after: favourite, by: nil) }
        memory.habits = []
        #expect(choices(.chep, smart: 0.8, memory: memory)[favourite] ?? 0 < before[favourite]! / 3)
    }

    @Test func aHabitIsAnswered() {
        var memory = Memory()
        memory.habits = [.slice, .slice]
        let answers = Fish.answers(to: .slice)
        func share(_ counts: [DodgeStyle: Int]) -> Int { counts.filter { answers.contains($0.key) }.values.reduce(0, +) }
        #expect(share(choices(.ro, smart: 0.9, memory: memory)) > share(choices(.ro, smart: 0.9)) + 60)
        #expect(Memory().habit == nil)
    }

    @Test func aCleverFishStaysOutOfCorners() {
        func corners(_ smart: Double) -> Int {
            var count = 0
            for seed in 0..<150 {
                var game = board("r2", at: Vec(700, 230), seed: UInt64(seed)) {
                    $0.smart = smart
                    $0.moves = [.dive, .dart, .vault, .chain]
                }
                game.touch(at: Vec(640, 230))
                game.rest(0.3)
                game.chop(at: Vec(640, 230))
                if game.untilDizzy().contains(.cornered(fish: 0)) { count += 1 }
            }
            return count
        }
        #expect(corners(1) * 3 < corners(0))
    }

    @Test func sameSeedSameGame() {
        for id in [4, 12, 19, 20] {
            let runs = (0..<2).map { _ in play(Level.all[id - 1], seed: 33, .average) }
            #expect(runs[0].time == runs[1].time && runs[0].score == runs[1].score && runs[0].misses == runs[1].misses)
        }
    }

    /// Fair: a chop that waits for the blade tells the fish nothing.
    @Test(arguments: 1...20) func theFishDoNotKnowAboutAChopBeforeTheBladeMoves(id: Int) {
        for seed in 0..<10 {
            var quiet = Game(level: Level.all[id - 1], seed: UInt64(seed))
            quiet.land(Vec(990, 10))
            var asked = quiet
            // The blade is busy, so this one waits.
            asked.chop(at: asked.fish[0].position)
            while !asked.knife.isFalling, !asked.isOver {
                #expect(asked.fish.map(\.position) == quiet.fish.map(\.position))
                #expect(asked.fish.map(\.plan) == quiet.fish.map(\.plan))
                let events = asked.step(tick)
                if events.contains(where: { if case .chopStarted = $0 { true } else { false } }) { break }
                _ = quiet.step(tick)
            }
        }
    }

    /// Three clever fish must think in far less than a frame (8.3 ms at 120 Hz).
    @Test func thinkingIsCheap() {
        var game = Game(level: Level.all[18], seed: 3)
        var player = AutoPlayer(seed: 3, skill: .beginner)
        let clock = ContinuousClock()
        var steps = 0
        let time = clock.measure {
            while steps < 6000, !game.isOver {
                player.act(on: &game)
                _ = game.step(tick)
                steps += 1
            }
        }
        #expect(time / max(steps, 1) < .milliseconds(1))
    }
}

/// A person who hits the screen without thinking, for thousands of games.
@Suite struct RandomPlayTests {
    @Test(arguments: Array(1...20), 0..<5) func randomPlayNeverBreaksTheGame(id: Int, batch: Int) {
        for i in 0..<40 {
            let seed = UInt64(batch * 40 + i)
            if let problem = play(Level.all[id - 1], seed: seed) {
                Issue.record("level \(id) seed \(seed): \(problem)")
            }
        }
    }

    private func randomChop(_ rng: inout SeededRandom, near spot: Vec?) -> Chop {
        let point = spot ?? Vec(.random(in: -100...1100, using: &rng), .random(in: -100...560, using: &rng))
        switch Int.random(in: 0..<5, using: &rng) {
        case 0: return .slice(from: point, to: Vec(.random(in: -100...1100, using: &rng), .random(in: -100...560, using: &rng)))
        case 1: return Chop(at: point, force: .heavy)
        case 2: return Chop(at: point, force: .angled, angle: .random(in: -1.5...1.5, using: &rng))
        default: return Chop(at: point)
        }
    }

    /// Plays 20 seconds. Returns what went wrong. It does not use `#expect` on
    /// every step, because that would take minutes.
    private func play(_ level: Level, seed: UInt64) -> String? {
        var game = Game(level: level, seed: seed, hard: seed % 7 == 0, assisted: seed % 5 == 0)
        var rng = SeededRandom(seed: seed ^ 0xF15F)
        var time = 0.0
        var (misses, score, ends) = (0, 0, 0)
        var calm = [Double](repeating: 0, count: level.fish.count)
        while time < 20 {
            // Frames are not always even.
            let dt = Double.random(in: 0.002...0.05, using: &rng)
            switch Int.random(in: 0..<24, using: &rng) {
            case 0, 1: game.chop(randomChop(&rng, near: nil))
            case 2: game.chop(randomChop(&rng, near: game.fish.randomElement(using: &rng)!.position))
            case 3: game.touch(at: Vec(.random(in: -100...1100, using: &rng), .random(in: -100...560, using: &rng)))
            case 4: game.moveKnife(to: game.fish.randomElement(using: &rng)!.position)
            default: break
            }
            let events = game.step(dt)
            time += dt
            ends += events.count { $0 == .won || $0 == .lost }

            guard game.misses >= misses, game.score >= score else { return "misses or points went down" }
            (misses, score) = (game.misses, game.score)
            guard game.elapsed.isFinite, game.elapsed >= 0, game.elapsed <= time + 1e-6 else { return "time \(game.elapsed)" }
            let blade = game.knife.position
            guard (0...Board.width).contains(blade.x), (0...Board.height).contains(blade.y) else { return "knife left" }
            guard game.toppings.count <= Topping.most, game.pieces.count <= Piece.most else { return "too many things" }
            guard game.spent <= game.chops, game.spent >= 0, game.chopsLeft ?? 0 >= 0 else { return "chops \(game.spent)" }
            guard game.fish.count(where: { !$0.isCut }) <= level.atOnce else { return "too many fish" }
            for (i, fish) in game.fish.enumerated() {
                if case .entering = fish.phase { continue }
                let x = Board.xRange(for: fish.kind, angle: fish.angle)
                let y = Board.yRange(for: fish.kind, angle: fish.angle)
                guard x.lowerBound - 45 <= fish.position.x, fish.position.x <= x.upperBound + 45,
                    y.lowerBound - 80 <= fish.position.y, fish.position.y <= y.upperBound + 80
                else { return "\(fish.kind) at \(fish.position) left the board" }
                guard fish.height.isFinite, fish.height >= 0, fish.height <= 171 else { return "height \(fish.height)" }
                guard (0...fish.hits).contains(fish.hitsLeft), fish.isCut == (fish.hitsLeft == 0) else { return "hits \(fish.hitsLeft)" }
                // Nothing lasts for ever.
                calm[i] = fish.phase == .alert || fish.isCut ? 0 : calm[i] + dt
                guard calm[i] < 9 else { return "stuck in \(fish.phase)" }
            }
            let isDone = game.fish.count == level.fish.count && game.fish.allSatisfy(\.isCut) && game.feasts.isEmpty
            guard game.isWon == isDone || game.isSpared, ends == (game.isOver ? 1 : 0) else { return "wrong end" }
            if game.isOver { return nil }
        }
        return nil
    }
}

@Suite struct TauntTests {
    private static let counts: [String: Int] = {
        var counts: [String: Int] = [:]
        for cause in TauntCause.allCases {
            counts["any.\(cause.rawValue)"] = 3
            counts["loc.\(cause.rawValue)"] = 2
        }
        return counts
    }()

    @Test func noLineTwiceInAGameAndRarelyAcrossGames() {
        var deck = TauntDeck(counts: Self.counts, seed: 1)
        var last: Set<String> = []
        for _ in 0..<20 {
            deck.shuffle()
            var said: [String] = []
            for _ in 0..<9 { if let key = deck.deal(.loc, .near) { said.append(key) } }
            #expect(said.count == 5 && Set(said).count == 5)
            #expect(said[0].hasPrefix("taunt.loc.near") && said[4].hasPrefix("taunt.any.near"), "its own voice first")
            // One line each game: the next games use the others first.
            deck.shuffle()
            let one = deck.deal(.ro, .miss)!
            deck.shuffle()
            let two = deck.deal(.ro, .miss)!
            #expect(one != two)
            last.formUnion([one, two])
        }
        #expect(last.count == 3)
        #expect(deck.deal(.ro, .last) != nil)
        // Polite fish stay polite.
        var soft = TauntDeck(counts: ["loc.near": 3, "any.near": 3, "bold.near": 3, "soft.near": 1], seed: 1)
        #expect(soft.deal(.loc, .near, sass: .polite) == "taunt.soft.near.0")
        #expect(soft.deal(.loc, .near, sass: .polite) == nil)
        #expect(soft.deal(.loc, .near, sass: .unbearable)?.hasPrefix("taunt.bold") == true)
        var empty = TauntDeck(counts: [:], seed: 1)
        #expect(empty.deal(.ro, .near) == nil)
    }

    /// Each reason to talk really happens in play.
    @Test func everyCauseComesUp() {
        var seen: Set<TauntCause> = []
        for level in Level.all {
            for (skill, hard) in [(AutoPlayer.Skill.beginner, false), (.average, false), (.expert, true), (.only(.feint), false)] {
                for seed in 0..<12 {
                    var game = Game(level: level, seed: UInt64(seed), hard: hard, losses: seed)
                    var player = AutoPlayer(seed: UInt64(seed), skill: skill)
                    while !game.isOver, game.elapsed < 90 {
                        player.act(on: &game)
                        for event in game.step(tick) { if case .teased(_, let cause, _, _) = event { seen.insert(cause) } }
                    }
                }
            }
        }
        // Somebody who only looks, for a long time.
        var lazy = Game(level: Level.all[2], seed: 1)
        lazy.chop(at: Vec(20, 20))
        while !lazy.isOver, lazy.elapsed < 50 {
            for event in lazy.step(tick) { if case .teased(_, let cause, _, _) = event { seen.insert(cause) } }
        }
        // Somebody who rushes at the fish again and again, and never chops.
        var bluffer = Game(level: Level.all[4], seed: 1)
        bluffer.touch(at: Vec(20, 20))
        for _ in 0..<4000 where !bluffer.isOver {
            guard let calm = bluffer.fish.first(where: { $0.phase == .alert && $0.calmFor > 0.3 }) else {
                _ = bluffer.step(tick)
                continue
            }
            let side = calm.position.x > 500 ? -400.0 : 400
            bluffer.touch(at: calm.position + Vec(side, 0))
            for i in 0..<10 {
                bluffer.moveKnife(to: calm.position + Vec(side * (1 - Double(i + 1) / 10), 0))
                for event in bluffer.step(tick) { if case .teased(_, let cause, _, _) = event { seen.insert(cause) } }
            }
        }
        // The app says these itself, or they need a special player.
        let outside: Set<TauntCause> = [.retry, .back, .help, .spared, .bowl, .spill]
        let missing = Set(TauntCause.allCases).subtracting(seen).subtracting(outside)
        #expect(missing.isEmpty)
    }
}

@Suite struct DemoTests {
    /// The UI tests rely on these games.
    @Test(arguments: 1...20) func theDemoEndsAsWanted(id: Int) {
        for winning in [true, false] where winning || id >= 5 {
            let seed = AutoPlayer.demoSeed(winning: winning) { Game(level: Level.all[id - 1], seed: $0) }
            var game = Game(level: Level.all[id - 1], seed: seed)
            var player = AutoPlayer.demo(winning: winning)
            while !game.isOver, game.elapsed < 120 {
                player.act(on: &game)
                _ = game.step(1.0 / 120)
            }
            #expect(game.isWon == winning && game.isLost != winning)
        }
    }

    /// The pictures of the little knife need a game where it comes out.
    @Test(arguments: [5, 8], [true, false]) func aDemoCanShowTheLittleKnife(id: Int, isBeaten: Bool) {
        let isWanted = { (event: GameEvent) -> Bool in
            switch event {
            case .parried: !isBeaten
            case .trickBeaten: isBeaten
            default: false
            }
        }
        let seed = AutoPlayer.demoSeed(winning: true, isClumsy: !isBeaten, showing: { event, _ in isWanted(event) }) {
            Game(level: Level.all[id - 1], seed: $0, seenTricks: Set(Trick.allCases))
        }
        var game = Game(level: Level.all[id - 1], seed: seed, seenTricks: Set(Trick.allCases))
        var player = AutoPlayer.demo(winning: true, isClumsy: !isBeaten)
        var isShown = false
        while !game.isOver, game.elapsed < 120 {
            player.act(on: &game)
            isShown = game.step(1.0 / 120).contains(where: isWanted) || isShown
        }
        #expect(isShown && (game.isWon || !isBeaten))
    }
}
