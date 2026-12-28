import Foundation
import Testing

@testable import GameCore

/// A won try that shows nothing special.
private func plainWin(_ level: Int, _ change: (inout Outcome) -> Void = { _ in }) -> Outcome {
    var run = Outcome(run: .random(in: 1...UInt64.max), level: level, record: Record(time: 20, misses: 3, score: 900))
    run.isWon = true
    run.chopsLeft = 4
    run.firstChop = 1
    change(&run)
    return run
}

/// The steps of docs/secrets.md, and what they must reveal.
private let steps: [Secret: @Sendable (inout GameCore.Progress) -> Void] = [
    .golden: { p in
        p.finish(plainWin(5) { $0.record.misses = 0 })
        #expect(p.guest(at: Level.all[3], isHard: false) == .golden)
        p.finish(plainWin(4) { $0.caught = .golden })
    },
    .ghost: { p in
        for _ in 0..<5 { p.finish(plainWin(9) { $0.isWon = false }) }
        #expect(p.guest(at: Level.all[8], isHard: false) == .ghost)
        p.finish(plainWin(9) { $0.caught = .ghost })
    },
    .pearl: { p in
        p.finish(plainWin(8) { $0.techniques = [.perfect: 4] })
        #expect(p.guest(at: Level.all[12], isHard: false) == .pearl)
        p.finish(plainWin(13) { $0.caught = .pearl })
    },
    .punk: { p in
        #expect(p.guest(at: Level.all[4], isHard: true) == .punk)
        p.finish(plainWin(5) { ($0.isHard, $0.caught) = (true, .punk) })
    },
    .mercy: { $0.finish(plainWin(4) { $0.isSpared = true }) },
    .bossMercy: { $0.finish(plainWin(20) { $0.isSpared = true }) },
    .midnight: { p in for secret in Secret.allCases.filter({ $0 != .midnight }).prefix(Secret.forMidnight) { p.discover(secret) } },
    .feast: { $0.finish(plainWin(20) { $0.isHard = true }) },
    .driedFish: { $0.finish(plainWin(4) { $0.eaten = 3 }) },
    .hotSour: { $0.finish(plainWin(12) { $0.chopped = [.tomato: 1, .lime: 1, .chilli: 1] }) },
    .dipping: { $0.finish(plainWin(17) { $0.chopped = [.sauce: 1, .onion: 1, .herbs: 1] }) },
    .salad: { $0.finish(plainWin(6) { $0.chopped = [.tomato: 4, .herbs: 2] }) },
    .lumberjack: { $0.finish(plainWin(17) { $0.worstStreak = 8 }) },
    .lastChop: { $0.finish(plainWin(5) { $0.chopsLeft = 0 }) },
    .flawless: { $0.finish(plainWin(10) { $0.record.misses = 0 }) },
    .lightning: { $0.finish(plainWin(9) { $0.record.time = 8.5 }) },
    .showman: { $0.finish(plainWin(15) { $0.techniques = [.feint: 1, .perfect: 1, .angled: 1, .heavy: 1, .double: 1] }) },
    .spiller: { $0.finish(plainWin(6) { ($0.isWon, $0.chopped) = (false, [.sauce: 3]) }) },
    .lefty: { $0.finish(plainWin(5) { $0.isLeftOnly = true }) },
    .monk: { $0.finish(plainWin(5) { $0.firstChop = 31 }) },
    .comeback: { p in
        for _ in 0..<10 { p.finish(plainWin(14) { $0.isWon = false }) }
        p.finish(plainWin(14))
    },
    .duck: { $0.discover(.duck) }, .bottle: { $0.discover(.bottle) }, .tickle: { $0.discover(.tickle) }, .knock: { $0.discover(.knock) },
]

@Suite struct SecretTests {
    @Test(arguments: Secret.allCases) func theStepsRevealIt(secret: Secret) throws {
        var progress = GameCore.Progress()
        for level in 1...20 { progress.finish(plainWin(level)) }
        #expect(progress.secrets == [], "a normal game reveals nothing")
        let play = try #require(steps[secret])
        play(&progress)
        #expect(progress.hasFound(secret))
        // Paid once, and still there after a new start of the app.
        let (xp, scales) = (progress.cook.xp, progress.cook.scales)
        #expect(progress.discover(secret) == [] && progress.cook.xp == xp && progress.cook.scales == scales)
        let copy = try JSONDecoder().decode(GameCore.Progress.self, from: JSONEncoder().encode(progress))
        #expect(copy == progress)
    }

    /// Every recipe can be cooked in some level.
    @Test func theFoodForEachRecipeComesTogether() {
        for recipe: Set<ToppingKind> in [[.tomato, .lime, .chilli], [.sauce, .onion, .herbs]] {
            #expect(Level.all.contains { recipe.isSubset(of: $0.toppings) })
        }
    }

    /// The rules count what the secrets ask for.
    @Test func theGameKeepsTheFacts() {
        var game = Game(level: Level.all[4], seed: 3, guest: .punk)
        #expect(game.fish[0].guise == nil, "the guest comes last")
        var player = AutoPlayer(seed: 3, skill: .expert)
        while !game.isOver, game.elapsed < 90 {
            player.act(on: &game)
            _ = game.step(tick)
        }
        #expect(game.isWon && game.caught == .punk && game.fish.last?.guise == .punk)
        #expect(game.firstChop.map { $0 > 0 && $0 < 5 } == true)
        #expect(!game.isLeftOnly)
    }

    /// Doing nothing is a way to win, but not while a new player reads.
    @Test func holdingBack() {
        for (level, isSpared) in [(1, false), (2, false), (3, true), (20, true)] {
            var game = Game(level: Level.all[level - 1], seed: 1)
            for _ in 0..<Int(61 / tick) { _ = game.step(tick) }
            #expect(game.isSpared == isSpared && game.isWon == isSpared, "level \(level)")
        }
        var late = Game(level: Level.all[4], seed: 1)
        for _ in 0..<Int(31 / tick) { _ = late.step(tick) }
        #expect(late.elapsed == 0, "waiting is not playing time")
        late.chop(at: late.fish[0].position)
        _ = late.step(tick)
        #expect(Outcome(late, run: 1).firstChop > 30)
    }

    @Test func hiddenLevelsStayApart() {
        var progress = GameCore.Progress()
        for level in 1...3 { progress.finish(plainWin(level)) }
        #expect(!progress.isUnlocked(level: 101) && !progress.isUnlocked(level: 102))
        progress.finish(plainWin(20) { $0.isHard = true })
        #expect(progress.isUnlocked(level: 102))
        progress.finish(plainWin(102))
        #expect(progress.best[102] != nil && progress.levelsDone == 3 && progress.nextLevel == 4)
        #expect(!progress.isUnlocked(level: 6))
        #expect(!progress.cook.owns(.kho))
        progress.finish(plainWin(4) { $0.eaten = 3 })
        progress.choose(.kho)
        #expect(progress.knife == .kho)
    }

    /// Normal play finds one now and then, and never all of them or none.
    @Test func howOftenTheyTurnUp() {
        var found: [Secret: Int] = [:]
        var (early, runs) = (0, 0)
        for seed in 0..<30 {
            var progress = GameCore.Progress()
            for level in Level.all {
                for attempt in 0..<8 where progress.best[level.id] == nil {
                    var game = Game(
                        level: level, seed: UInt64(seed * 1000 + level.id * 10 + attempt), losses: progress.losses[level.id] ?? 0,
                        guest: progress.guest(at: level, isHard: false))
                    var player = AutoPlayer(seed: UInt64(seed + attempt * 77), skill: .average)
                    while !game.isOver, game.elapsed < 90 {
                        player.act(on: &game)
                        _ = game.step(tick)
                    }
                    runs += 1
                    let reward = progress.finish(Outcome(game, run: UInt64(runs)))
                    if level.id <= 2 { early += reward.secrets.count }
                    for secret in reward.secrets { found[secret, default: 0] += 1 }
                }
            }
        }
        #expect(early == 0, "the first levels stay simple")
        for (secret, count) in found.sorted(by: { $0.value > $1.value }) { print("SECRET \(secret): \(count) of 30 players") }
        let each = Double(found.values.reduce(0, +)) / 30
        print("SECRET \(each) for each player of the whole game")
        #expect(each > 0.5 && each < 9)
        #expect(found[.mercy] == nil && found[.bossMercy] == nil && found[.monk] == nil)
    }

    @Test func hiddenLevelsAreHardAndFair() {
        for level in Level.hidden {
            var wins = 0
            for seed in 0..<60 {
                var game = Game(level: level, seed: UInt64(seed))
                var player = AutoPlayer(seed: UInt64(seed), skill: .average)
                while !game.isOver, game.elapsed < 120 {
                    player.act(on: &game)
                    _ = game.step(tick)
                }
                wins += game.isWon ? 1 : 0
            }
            print("SECRET level \(level.id): average player wins \(wins) of 60")
            #expect((4...45).contains(wins))
        }
    }
}
