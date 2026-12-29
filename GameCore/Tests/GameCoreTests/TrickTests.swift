import Foundation
import Testing

@testable import GameCore

@Suite struct TrickTests {
    /// One fish that already holds its little knife, head to the right.
    private func armed(_ fish: String = "l2", limit: Int = 9) -> Game {
        var game = board(fish, at: Vec(500, 230)) { $0.chopLimit = limit }
        game.fish[0].heading = 1
        game.fish[0].phase = .tricking(.parry, elapsed: Trick.tell + 0.05)
        return game
    }

    private func isBeaten(_ events: [GameEvent]) -> Bool { events.contains(.trickBeaten(fish: 0, .parry)) }

    /// A plain chop at the head rings on the little knife. It costs that chop,
    /// and it is no hit and no miss.
    @Test func thePlainChopIsParried() {
        var game = armed()
        let events = game.land(game.fish[0].position + Vec(60, 0))
        #expect(events.contains(.parried(fish: 0, at: Vec(560, 230))) && events.hits == 0 && events.misses == 0)
        #expect(game.spent == 1 && game.fish[0].hitsLeft == 2 && !isBeaten(events))
        guard case .tricking = game.fish[0].phase else { return check(false, "it still holds the knife") }
    }

    @Test func aHeavyChopBreaksTheLittleKnife() {
        var game = armed()
        let events = game.land(Chop(at: game.fish[0].position + Vec(60, 0), force: .heavy))
        #expect(isBeaten(events) && game.fish[0].isOpen && game.score >= Trick.points)
        // And now there is time to hit it.
        #expect(game.land(game.fish[0].position).hits == 1)
    }

    @Test(arguments: [1.0, -1.0]) func theTailIsBare(heading: Double) {
        var game = armed()
        game.fish[0].heading = heading
        let events = game.land(game.fish[0].position + Vec(-70 * heading, 0))
        #expect(isBeaten(events) && events.hits == 1 && !events.contains { if case .parried = $0 { true } else { false } })
    }

    @Test func itSwingsAtAFeint() {
        var game = armed()
        game.touch(at: Vec(850, 230))
        var events: [GameEvent] = []
        for i in 1...10 {
            game.moveKnife(to: Vec(850 - 28 * Double(i), 230))
            events += game.step(tick)
        }
        #expect(isBeaten(events) && game.fish[0].isOpen && game.spent == 0)
    }

    /// Whoever waits loses a moment and nothing else.
    @Test func itPutsTheKnifeAway() {
        var game = armed()
        game.touch(at: Vec(20, 20))
        game.run { game, _ in game.fish[0].phase == .alert }
        #expect(game.spent == 0 && game.misses == 0 && game.beaten == nil)
    }

    /// While the knife comes out, the fish dodges as ever.
    @Test func theTellIsNoOpening() {
        var game = armed()
        game.fish[0].phase = .tricking(.parry, elapsed: 0.1)
        let events = game.land(game.fish[0].position)
        #expect(events.dodges.count == 1 && events.hits == 0)
    }

    // MARK: The other tricks

    private func busy(_ trick: Trick, since: Double = 0.02, _ fish: String = "l2", at place: Vec = Vec(400, 230)) -> Game {
        var game = board(fish, at: place) { $0.chopLimit = 12 }
        game.fish[0].heading = 1
        // One step before the tell ends, so the props come out.
        game.fish[0].phase = .tricking(trick, elapsed: Trick.tell - tick / 2)
        game.begin()
        game.rest(since)
        return game
    }

    private func beaten(_ events: [GameEvent], _ trick: Trick) -> Bool { events.contains(.trickBeaten(fish: 0, trick)) }
    private func foiled(_ events: [GameEvent]) -> Bool { events.contains { if case .foiled = $0 { true } else { false } } }

    /// Whatever stops a blade costs one chop, never the hit points or the combo.
    @Test func aStoppedBladeCostsOneChop() {
        for trick in [Trick.lid, .thief] {
            var game = busy(trick)
            let events = game.land(game.fish[0].position)
            #expect(foiled(events) && events.hits == 0 && events.misses == 0 && game.spent == 1, "\(trick)")
        }
    }

    @Test(arguments: [(Trick.lid, 0.75), (.lid, -0.75), (.thief, 0.7)]) func theWeakSpotBeatsIt(trick: Trick, offset: Double) {
        var game = busy(trick)
        let events = game.land(game.fish[0].position + Vec(offset * 125, 0))
        #expect(beaten(events, trick) && game.fish[0].isOpen)
        #expect(game.land(game.fish[0].position).hits == 1)
    }

    @Test(arguments: [Trick.phone, .whistle, .banner, .boat, .rope]) func whoeverActsHitsIt(trick: Trick) {
        var game = busy(trick)
        let events = game.land(game.fish[0].position)
        #expect(beaten(events, trick) && events.hits == 1)
    }

    @Test func theUmbrellaWaits() {
        var early = busy(.umbrella, since: 0.4)
        #expect(early.fish[0].height > 80)
        let events = early.land(early.fish[0].position)
        #expect(events.hits == 0 && events.misses == 1)
        early.run { game, _ in game.fish[0].phase == .alert }
        #expect(early.beaten == nil, "a wasted chop warned it")
        var patient = busy(.umbrella)
        #expect(beaten(patient.run { game, _ in game.fish[0].isOpen }, .umbrella) && patient.spent == 0)
    }

    @Test func theRubberFishSqueaks() {
        var game = busy(.decoy)
        let decoy = game.fish[0].decoy!
        #expect(decoy == Vec(400, 230) && abs(game.fish[0].position.x - decoy.x) > 250)
        check(foiled(game.land(decoy)) && game.spent == 1)
        check(beaten(game.land(game.fish[0].position), .decoy) && game.fish[0].decoy == nil)
    }

    @Test func theCaughtBladeIsShakenFree() {
        var game = busy(.clamp)
        check(game.land(game.fish[0].position).contains(.caught(fish: 0)))
        game.land(game.fish[0].position)
        #expect(game.spent == 1, "it is caught only once")
        var events: [GameEvent] = []
        for i in 0..<20 {
            game.moveKnife(to: Vec(400 + (i % 2 == 0 ? 40 : 0), 230))
            events += game.step(tick)
        }
        #expect(beaten(events, .clamp) && game.fish[0].isOpen && game.fish[0].shaken == nil)
    }

    @Test func theRopeIsOnlySafeInTheAir() {
        var game = busy(.rope, since: 0.45)
        #expect(game.fish[0].height > 25)
        check(game.land(game.fish[0].position).hits == 0)
    }

    @Test func thePhoneCallEndsWithoutTheFish() {
        var game = busy(.phone)
        let events = game.run { $1.contains(.sneakedOff(fish: 0)) }
        #expect(events.dodges.count == 1 && game.spent == 0 && game.fish[0].breath > 0.7)
    }

    @Test func theDuelTakesThreeAnswers() {
        var game = busy(.duel, "h6", at: Vec(500, 230))
        // Too early: it rings, and costs a chop.
        check(foiled(game.land(game.fish[0].position)) && game.spent == 1)
        for blow in 1...3 {
            game.run { game, _ in
                if game.knife.state == .ready, case .tricking(_, let elapsed) = game.fish[0].phase {
                    let since = (elapsed - Trick.tell).truncatingRemainder(dividingBy: Trick.beat)
                    return since > 0.42 && since < 0.5
                }
                return false
            }
            let events = game.land(game.fish[0].position)
            #expect(events.contains { if case .clashed(_, _, blow) = $0 { true } else { false } }, "blow \(blow)")
        }
        #expect(game.beaten == .duel && game.spent == 1 && game.fish[0].isOpen)
    }

    /// Every trick ends on its own, and leaves nothing behind.
    @Test(arguments: Trick.allCases) func everyTrickEnds(trick: Trick) {
        var game = busy(trick, trick.isBoss ? "h6" : "l2")
        game.touch(at: Vec(20, 20))
        game.rest(trick.hold + 2.5)
        let one = game.fish[0]
        if case .tricking = one.phase { check(false, "it never ends") }
        #expect(one.decoy == nil && one.shaken == nil && one.blows == 0 && game.spent == 0)
        #expect(Board.xRange(for: one.kind).contains(one.position.x))
    }

    // MARK: When it comes


    private struct Count {
        var games = 0
        var came = 0
    }

    /// Plays many games and checks each trick at the moment it begins.
    private func watch(_ level: Level, seen: Set<Trick>, last: Trick? = nil, games: Int = 60, hard: Bool = false) -> Count {
        var count = Count()
        for seed in 0..<games {
            var game = Game(level: level, seed: UInt64(seed), hard: hard, lastTrick: last, seenTricks: seen)
            var player = AutoPlayer(seed: UInt64(seed), skill: .average)
            var came = 0
            while !game.isOver, game.elapsed < 90 {
                player.act(on: &game)
                for case .trickBegan(let id, let trick) in game.step(tick) {
                    came += 1
                    if (game.fish[id].kind == .ho) != trick.isBoss { Issue.record("the boss has its own") }
                    if game.chopsLeft ?? 9 < 2 { Issue.record("with \(game.chopsLeft!) chops left") }
                    if !game.feasts.isEmpty || game.knife.isFalling { Issue.record("while the player was busy") }
                    if !level.tricks.contains(trick) || trick == last { Issue.record("not here") }
                    if game.fish.reduce(0, { $0 + $1.hitsTaken }) == 0 { Issue.record("before the first hit") }
                }
            }
            if came > 1 { Issue.record("twice in one game") }
            count.games += 1
            count.came += min(came, 1)
        }
        return count
    }

    @Test func rareButNotTooRare() {
        var all = Count()
        for level in Level.all where !level.tricks.isEmpty {
            let one = watch(level, seen: Set(Trick.allCases))
            all.games += one.games
            all.came += one.came
        }
        let share = Double(all.came) / Double(all.games)
        print("TRICK in \(Int(share * 100))% of the games on levels that have one")
        #expect((0.15...0.45).contains(share))
        #expect(Level.all.count { !$0.tricks.isEmpty } <= 10, "not in every level")
    }

    @Test func neverWhereItDoesNotBelong() {
        #expect(Level.all.prefix(2).allSatisfy { $0.tricks.isEmpty })
        for level in Level.all + Level.hidden where level.tricks.isEmpty {
            #expect(watch(level, seen: [], games: 6).came == 0)
        }
        for trick in Trick.allCases {
            var level = Level.all.first { $0.tricks.contains(trick) }!
            level.tricks = [trick]
            #expect(watch(level, seen: Set(Trick.allCases), last: trick).came == 0, "never twice in a row")
        }
        for technique in Technique.allCases {
            var rng = SeededRandom(seed: 1)
            #expect(TrickPlan.draw(for: .practice(technique), last: nil, seen: [], rng: &rng) == nil)
        }
    }

    /// The first one comes on purpose, where the player has room to learn it.
    @Test func theFirstOneIsPlanned() {
        for trick in Trick.allCases {
            let debuts = Level.all.filter { $0.debut == trick }
            if trick.isWild {
                // It surprises whoever got past the first tricks.
                #expect(debuts.isEmpty && Level.all.first { $0.tricks.contains(trick) }?.id ?? 0 >= 10)
                continue
            }
            #expect(debuts.count == 1 && Level.all.first { $0.tricks.contains(trick) }?.id == debuts[0].id)
            let count = watch(debuts[0], seen: [])
            #expect(count.came >= count.games * 9 / 10)
        }
    }

    @Test func theSameSeedGivesTheSameTrick() {
        func moments() -> [Double] {
            (UInt64(0)..<20).flatMap { seed in
                var game = Game(level: Level.all[7], seed: seed, seenTricks: [.parry])
                var player = AutoPlayer(seed: seed, skill: .average)
                var found: [Double] = []
                while !game.isOver, game.elapsed < 60 {
                    player.act(on: &game)
                    for case .trickBegan in game.step(tick) { found.append(game.elapsed) }
                }
                return found + [Double(game.score)]
            }
        }
        #expect(moments() == moments())
    }

    @Test func beatingItPaysOnceAndIsRemembered() throws {
        var progress = GameCore.Progress()
        var run = Outcome(run: 1, level: 5, record: Record(time: 20, misses: 2, score: 100))
        (run.trick, run.beaten) = (.parry, .parry)
        #expect(progress.finish(run).newTrick == .parry)
        run.run = 2
        #expect(progress.finish(run).newTrick == nil)
        #expect(progress.beatenTricks == [.parry] && progress.seenTricks == [.parry] && progress.lastTrick == .parry)
        #expect(try JSONDecoder().decode(GameCore.Progress.self, from: JSONEncoder().encode(progress)) == progress)
        run.run = 3
        (run.trick, run.beaten) = (nil, nil)
        progress.finish(run)
        #expect(progress.lastTrick == nil, "after a game without one it may come again")
    }
}

@Suite struct OrderTests {
    private func game(_ order: Order, _ change: (inout Game) -> Void = { _ in }) -> Game {
        var game = board("c c", at: Vec(500, 230)) { $0.order = order }
        change(&game)
        return game
    }

    private func finish(_ game: inout Game) -> [GameEvent] {
        game.lay(at: Vec(500, 230))
        game.toppings = []
        return game.land(Vec(500, 230))
    }

    @Test func eachOrderCountsWhatItSays() {
        #expect(game(.misses(1)).orderState.isMet && !game(.slices(3)).orderState.isMet)
        var chops = game(.chops(1))
        chops.land(Vec(20, 20))
        #expect(chops.orderState.isMet)
        #expect(chops.land(Vec(20, 20)).contains(.orderBroken) && !chops.orderState.isMet)
        var time = game(.time(1))
        time.touch(at: Vec(20, 20))
        #expect(time.run { $1.contains(.orderBroken) }.count(where: { $0 == .orderBroken }) == 1)
        #expect(time.elapsed > 1 && time.elapsed < 1.02)
    }

    @Test func slicesAndNeatPlates() {
        var many = game(.slices(4))
        _ = finish(&many)
        for x in [450.0, 550] { many.land(Vec(x, 230)) }
        #expect(many.dine().contains(.orderMet) && many.orderState.done == 4)
        var neat = game(.neat(1))
        _ = finish(&neat)
        #expect(!neat.dine().contains(.orderMet), "two halves are no plate")
        #expect(neat.orderState.goal == 1 && neat.orderState.done == 0)
    }

    @Test func foodToCutAndFoodToLeave() {
        for (order, isMet) in [(Order.cut(.tomato, 1), true), (.avoid(.tomato), false)] {
            var game = game(order)
            game.toppings = [Topping(id: 9, kind: .tomato, position: Vec(850, 230), home: .zero)]
            let events = game.land(Vec(850, 230))
            #expect(events.contains(isMet ? .orderMet : .orderBroken) && game.orderState.isMet == isMet)
        }
    }

    /// An order can always be filled where it is asked for, and the plans differ.
    @Test func everyOrderIsPossible() {
        for level in Level.all + Level.hidden {
            if let food = level.order.topping { #expect(level.toppings.contains(food), "level \(level.id)") }
            if case .chops(let most) = level.order { #expect(most < level.chopLimit && most >= level.totalHits) }
        }
        #expect(Set(Level.all.map(\.order.name)).count == 7)
        for (one, next) in zip(Level.all, Level.all.dropFirst()) { #expect(one.order != next.order) }
    }
}

/// The pictures of the UI tests rely on these games.
@Suite struct TrickDemoTests {
    @Test(arguments: Trick.allCases) func eachCanBeShown(trick: Trick) {
        let level = Level.all[trick.isBoss ? 19 : 14].only(trick)
        func shown(_ event: GameEvent) -> Bool { if case .trickBegan(_, trick) = event { true } else { false } }
        let seed = AutoPlayer.demoSeed(winning: true, showing: { event, _ in shown(event) }) { Game(level: level, seed: $0) }
        var game = Game(level: level, seed: seed)
        var player = AutoPlayer.demo(winning: true)
        var isShown = false
        while !game.isOver, game.elapsed < 120 {
            player.act(on: &game)
            isShown = game.step(tick).contains(where: shown) || isShown
        }
        #expect(isShown && game.isWon)
    }
}
