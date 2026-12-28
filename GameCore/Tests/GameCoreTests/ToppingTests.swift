import Testing

@testable import GameCore

extension Game {
    /// Puts one topping on the board, and no others.
    fileprivate mutating func put(_ kind: ToppingKind, at place: Vec) {
        toppings = [Topping(id: 900, kind: kind, position: place, home: place)]
    }
}

@Suite struct ToppingTests {
    private static let soft = ToppingKind.allCases.filter { !$0.isSolid }

    private func chopped(_ kind: ToppingKind, _ force: Chop.Force = .plain, fish: String = "r2") -> (Game, [GameEvent]) {
        var game = board(fish, at: Vec(200, 230))
        game.put(kind, at: Vec(700, 230))
        let events = game.land(Chop(at: Vec(700, 230), force: force))
        return (game, events)
    }

    /// The player aims at it: that is no miss, breaks no combo and costs no chop.
    @Test(arguments: soft) func choppingAToppingIsAChoice(kind: ToppingKind) {
        let (game, events) = chopped(kind, .heavy)
        #expect(events.contains { if case .toppingChopped(let one) = $0 { one.kind == kind } else { false } })
        #expect(events.misses == 0 && game.misses == 0 && game.spent == 0)
        #expect(game.chopped == [kind: 1] && game.toppings.isEmpty)
        #expect((game.score > 0) == !kind.isTrap)
        #expect(game.pieces.count == (kind.makesPieces ? 2 : 0))
    }

    /// A miss changes nothing the blade did not touch.
    @Test func aMissTouchesNothingElse() {
        var rng = SeededRandom(seed: 12)
        for round in 0..<300 {
            var game = board("r2", at: Vec(150, 230), seed: UInt64(round))
            game.toppings = [
                Topping(id: 1, kind: .tomato, position: Vec(420, 120), home: .zero),
                Topping(id: 2, kind: .herbs, position: Vec(620, 330), home: .zero),
                Topping(id: 3, kind: .bowl, position: Vec(830, 200), home: .zero),
            ]
            game.land(Vec(420, 120))
            // The pieces slide apart first.
            game.rest(0.8)
            let before = game
            // Beside everything, sometimes by a hair.
            let point = Vec(.random(in: 300...950, using: &rng), .random(in: 0...460, using: &rng))
            let blow = Chop(at: point)
            let isClear = !before.toppings.contains { $0.isTouched(by: blow) }
                && !before.pieces.contains { $0.isTouched(by: blow) }
            guard isClear else { continue }
            let events = game.land(blow)
            #expect(events.misses == 1)
            #expect(game.toppings.map(\.id) == before.toppings.map(\.id))
            #expect(game.toppings.map(\.position) == before.toppings.map(\.position))
            #expect(game.pieces == before.pieces && game.effects == before.effects)
        }
    }

    /// Every vegetable can be cut, and cut again, and nothing gets lost.
    @Test(arguments: ToppingKind.allCases.filter(\.makesPieces)) func piecesAddUpToTheWhole(kind: ToppingKind) {
        var rng = SeededRandom(seed: 5)
        var (game, _) = chopped(kind, .heavy)
        if kind == .coconut { game.land(Chop(at: Vec(700, 230), force: .heavy)) }
        let whole = Shape.area(kind.outline)
        for _ in 0..<40 {
            game.rest(0.8)
            let sum = game.pieces.reduce(0) { $0 + $1.area }
            #expect(abs(sum - whole) < 1e-6 * whole)
            let count = game.pieces.count
            guard count < 12, let next = game.pieces.filter({ $0.share > Piece.crumb }).randomElement(using: &rng) else { break }
            game.fish[0].calmFor = 0
            game.land(Chop(at: next.middle, force: .angled, angle: .random(in: -1.5...1.5, using: &rng)))
            #expect(game.pieces.count > count, "it can be cut again")
        }
        #expect(game.pieces.count > 4)
        #expect(game.misses == 0)
        #expect(game.chopped == [kind: 1], "pieces are not new ingredients")
    }

    /// The cut face lies where the blade was.
    @Test func theCutIsWhereTheBladeWas() {
        var game = board("r2", at: Vec(200, 230))
        game.put(.tomato, at: Vec(700, 230))
        game.land(Vec(715, 230))
        for piece in game.pieces {
            #expect(piece.faces.count == 1)
            #expect(abs(piece.faces[0].0.x - 15) < 1e-9 && abs(piece.faces[0].1.x - 15) < 1e-9)
        }
        #expect(game.pieces.map(\.share).min()! < 0.35)
    }

    @Test func manyPiecesAreSweptAway() {
        var (game, _) = chopped(.tomato)
        for i in 0..<60 {
            game.put(.tomato, at: Vec(650 + Double(i % 5) * 40, 150 + Double(i % 3) * 60))
            game.land(game.toppings[0].position)
        }
        #expect(game.pieces.count <= Piece.most)
    }

    /// Standing there and chopping salad does not win stars.
    @Test func saladDoesNotPayForever() {
        var game = board("r2", at: Vec(150, 230))
        var scores: [Int] = []
        for _ in 0..<40 {
            game.put(.tomato, at: Vec(700, 230))
            game.pieces = []
            game.land(Vec(700, 230))
            scores.append(game.score)
        }
        #expect(scores.last == scores[Topping.mostPaid])
        #expect(game.score < 500)
    }

    @Test func aFishLeftInPeaceEatsAPiece() {
        var game = board("r2", at: Vec(200, 230))
        game.put(.tomato, at: Vec(330, 230))
        game.fish[0].phase = .sulking(remaining: 0.3)
        game.land(Vec(330, 230))
        let count = game.pieces.count
        let events = game.run { _, events in events.contains { if case .ate = $0 { true } else { false } } }
        #expect(!events.isEmpty && game.pieces.count == count - 1)
    }

    // MARK: Effects

    @Test func eachEffectComesAndGoes() {
        let effects: [(ToppingKind, KeyPath<Effects, Double> & Sendable)] = [
            (.chilli, \.wild), (.ice, \.cold), (.sauce, \.spill), (.onion, \.tears), (.lime, \.juice),
        ]
        for (kind, key) in effects {
            var (game, _) = chopped(kind)
            #expect(game.effects[keyPath: key] > 0)
            game.rest(kind.lasts + 0.5)
            #expect(game.effects[keyPath: key] == 0)
        }
    }

    @Test func chilliDoublesPointsAndIceSlowsFish() {
        func hit(_ change: (inout Game) -> Void) -> (Int, Double) {
            var game = board("r")
            change(&game)
            _ = game.step(tick)
            let time = game.fish[0].plan.duration
            game.lay(at: Vec(500, 230))
            game.land(Vec(500, 230))
            return (game.score, time)
        }
        let plain = hit { _ in }
        let hot = hit { $0.effects.wild = 5 }
        let cold = hit { $0.effects.cold = 5 }
        #expect(hot.0 == plain.0 * 2 && hot.1 < plain.1)
        #expect(cold.0 == plain.0 && cold.1 > plain.1 * 1.3)
    }

    @Test func pepperMakesTheNextLandingLonger() {
        var game = board("r2")
        game.fish[0].isSneezy = true
        #expect(game.daze().contains(.sneezed(fish: 0)))
        if case .dizzy(_, let total) = game.fish[0].phase { #expect(total >= game.level.window + 0.25) }
        #expect(!game.fish[0].isSneezy)
    }

    @Test func herbsFeedTheComboAndTheJarEndsIt() {
        let (herbs, _) = chopped(.herbs)
        #expect(herbs.combo == 1)
        var game = herbs
        game.put(.sauce, at: Vec(700, 330))
        let events = game.land(Vec(700, 330))
        #expect(game.combo == 0 && events.contains(.comboLost) && game.effects.spill > 0)
        #expect(ToppingKind.allCases.filter(\.isTrap) == [.sauce, .egg])
    }

    @Test(arguments: [ToppingKind.bowl, .chopsticks]) func solidThingsStopTheBladeUntilAHeavyChop(kind: ToppingKind) {
        var game = board("r2")
        game.lay(at: Vec(500, 230))
        game.put(kind, at: Vec(500, 200))
        let stopped = game.land(Vec(500, 220))
        #expect(stopped.hits == 0 && stopped.contains { if case .blocked = $0 { true } else { false } })
        #expect(game.toppings.count == 1)
        game.lay(at: Vec(500, 230))
        let broken = game.land(Chop(at: Vec(500, 220), force: .heavy))
        #expect(broken.hits == 1 && game.toppings.isEmpty)
        #expect(broken.contains { if case .broke = $0 { true } else { false } })
    }

    @Test func aSlidingFishStopsAtABowlAndPushesTheRest() {
        for kind in [ToppingKind.bowl, .tomato] {
            var game = board("l2", at: Vec(200, 230), seed: 3)
            game.fish[0].heading = 1
            game.put(kind, at: Vec(470, 230))
            game.daze()
            if kind == .bowl {
                #expect(game.fish[0].position.x < 400)
                #expect(game.toppings[0].position.x == 470)
            } else {
                #expect(game.fish[0].position.x > 450)
                #expect(game.toppings[0].position.x > 500)
                #expect(game.pieces.isEmpty, "pushed, not cut")
            }
        }
    }

    @Test func aStolenToppingGoesIntoTheDishWithTheFish() {
        var game = board("r")
        game.put(.herbs, at: Vec(700, 230))
        let plan = DodgePlan(style: .grab, first: .init(to: Vec(700, 230), duration: 0.4, height: 60))
        game.fish[0].phase = .dodging(plan: plan, from: Vec(500, 230), elapsed: 0)
        #expect(game.untilDizzy().contains { if case .toppingStolen(_, by: 0) = $0 { true } else { false } })
        #expect(game.fish[0].loot == .herbs && game.toppings.isEmpty)
        game.rest(0.2)
        game.land(game.fish[0].position)
        #expect(game.chopped == [.herbs: 1])
    }

    // MARK: Food from build 3

    private func isNotched(_ events: [GameEvent]) -> Bool { events.contains { if case .toppingNotched = $0 { true } else { false } } }

    /// Hard food holds the blade once. That is still no miss.
    @Test(arguments: [ToppingKind.carrot, .lotus, .lemongrass]) func hardFoodTakesTwoPlainChops(kind: ToppingKind) {
        var (game, events) = chopped(kind)
        #expect(isNotched(events) && game.chopped == [:] && game.toppings.count == 1 && game.pieces.isEmpty)
        #expect(game.misses == 0 && game.spent == 0)
        events = game.land(Vec(700, 230))
        #expect(game.chopped == [kind: 1] && game.pieces.count == 2 && game.toppings.isEmpty)
    }

    @Test func aCoconutTakesTwoHeavyOnes() {
        var (game, events) = chopped(.coconut)
        #expect(events.contains { if case .blocked = $0 { true } else { false } } && events.misses == 1)
        #expect(isNotched(game.land(Chop(at: Vec(700, 230), force: .heavy))))
        events = game.land(Chop(at: Vec(700, 230), force: .heavy))
        #expect(game.chopped == [.coconut: 1] && game.effects.cold > 0 && game.pieces.count == 2)
    }

    /// Whatever runs from the blade is never cut by it.
    @Test(arguments: [ToppingKind.cucumber, .shrimp]) func someFoodRunsFromABladeBesideIt(kind: ToppingKind) {
        var game = board("r2", at: Vec(150, 230))
        game.put(kind, at: Vec(700, 230))
        let events = game.land(Vec(700, 130))
        #expect(events.misses == 1 && game.chopped == [:])
        game.rest(0.8)
        #expect((game.toppings[0].position - Vec(700, 230)).length > 30 && game.toppings[0].velocity == .zero)
        // Far away it stays.
        game.put(kind, at: Vec(700, 230))
        game.land(Vec(400, 230))
        #expect(game.toppings[0].position == Vec(700, 230))
    }

    @Test func aSlidingFishMashesTofu() {
        var game = board("l2", at: Vec(200, 230), seed: 3)
        game.fish[0].heading = 1
        game.put(.tofu, at: Vec(470, 230))
        let events = game.daze()
        #expect(events.contains { if case .toppingMashed = $0 { true } else { false } } && game.toppings.isEmpty && game.pieces.isEmpty)
    }

    @Test func noodlesHoldAFish() {
        var game = board("r2")
        let plan = DodgePlan(style: .hop, first: .init(to: Vec(700, 230), duration: 0.3, height: 60))
        game.put(.noodles, at: Vec(700, 230))
        game.fish[0].phase = .dodging(plan: plan, from: Vec(500, 230), elapsed: 0)
        #expect(game.untilDizzy().contains { if case .tangled(0, _) = $0 { true } else { false } })
        if case .dizzy(_, let total) = game.fish[0].phase { #expect(total >= game.level.window + 0.3) }
        #expect(game.toppings.isEmpty)
    }

    @Test func aMushroomGivesAChopBackTwiceAtMost() {
        var game = board("r2", at: Vec(150, 230)) { $0.chopLimit = 10 }
        for _ in 0..<3 { game.land(Vec(500, 60)) }
        for left in [8, 9, 9] {
            game.put(.mushroom, at: Vec(700, 230))
            game.pieces = []
            game.land(Vec(700, 230))
            #expect(game.chopsLeft == left)
        }
    }

    @Test func taroSoaksUpEveryMess() {
        var game = board("r2", at: Vec(200, 230))
        (game.effects.spill, game.effects.juice, game.effects.tears, game.effects.slime) = (5, 5, 5, 5)
        game.put(.taro, at: Vec(700, 230))
        game.land(Vec(700, 230))
        #expect(game.effects.spill == 0 && game.effects.juice == 0 && game.effects.tears == 0 && game.effects.slime == 0)
    }

    @Test func okraIsSlipperyAndLemongrassSmells() {
        #expect(chopped(.okra).0.effects.isSlippery)
        #expect(chopped(.lemongrass, .heavy).0.effects.scent > 0)
        #expect(chopped(.shallot).0.combo == 1)
    }

    /// Fish land near garlic less often.
    @Test func garlicKeepsFishAway() {
        func near(_ kind: ToppingKind) -> Int {
            (0..<200).count { seed in
                var game = board("r2", seed: UInt64(seed)) {
                    $0.smart = 1
                    $0.moves = [.hop, .dart, .dive, .vault]
                }
                game.put(kind, at: Vec(seed % 2 == 0 ? 680 : 320, 230))
                let place = game.toppings[0].position
                // It picks its dodge while the knife is up, so it needs a moment to smell.
                game.touch(at: game.knife.position)
                game.rest(0.3)
                game.daze()
                return (game.fish[0].position - place).length < 210
            }
        }
        let (garlic, tomato) = (near(.garlic), near(.tomato))
        #expect(garlic < tomato * 3 / 4, "\(garlic) of \(tomato)")
    }

    @Test func aFishLicksAnOpenPineapple() {
        var game = board("r2", at: Vec(400, 230))
        game.fish[0].phase = .alert
        game.put(.pineapple, at: Vec(760, 230))
        game.land(Chop(at: Vec(790, 230), force: .heavy))
        guard case .showingOff = game.fish[0].phase else { return check(false, "\(game.fish[0].phase)") }
    }

    @Test func lotusPaysForEverySlice() {
        var (game, _) = chopped(.lotus, .heavy)
        let score = game.score
        game.rest(0.8)
        game.land(game.pieces[0].middle)
        #expect(game.pieces.count == 3 && game.score > score)
    }

    /// Three at most, never on a fish.
    @Test(arguments: 3...20) func toppingsKeepTheirDistance(id: Int) {
        for seed in 0..<6 {
            var game = Game(level: Level.all[id - 1], seed: UInt64(seed))
            game.touch(at: Vec(5, 5))
            var seen = 0
            for _ in 0..<Int(55 / tick) {
                for event in game.step(tick) {
                    guard case .toppingCame(let new) = event, let one = game.toppings.first(where: { $0.id == new }) else { continue }
                    seen += 1
                    for fish in game.fish where !fish.isCut {
                        let away = fish.position - one.position
                        #expect(abs(away.x) > fish.kind.halfLength + one.kind.halfWidth || abs(away.y) > fish.kind.halfHeight + one.kind.halfHeight)
                    }
                }
                if game.toppings.count > Topping.most { Issue.record("too many") }
            }
            #expect(seen > 0 || Level.all[id - 1].toppings.isEmpty)
        }
    }
}

@Suite struct DishTests {
    @Test func theTasteIsWhatWasChoppedMost() {
        #expect(Dish.cooked(from: .loc, with: [:]).flavour == .plain)
        #expect(Dish.cooked(from: .loc, with: [.chilli: 2, .lime: 1]).id == "loc-hot")
        #expect(Dish.cooked(from: .ro, with: [.tomato: 1, .lime: 1, .chilli: 1]).flavour == .sour)
        #expect(Dish.all.count == 31 && Set(Dish.all.map(\.id)).count == 31)
        for dish in Dish.all { #expect(Dish(id: dish.id) == dish) }
        // A taste that this fish has no dish for gives way to the next one.
        #expect(Dish.cooked(from: .loc, with: [.noodles: 2, .lime: 1]).flavour == .sour)
        #expect(Dish.cooked(from: .tre, with: [.noodles: 1]).id == "tre-noodle")
    }

    /// Some level can end with this fish after this food was chopped.
    @Test func everyDishCanBeCooked() {
        for dish in Dish.all where dish.flavour != .plain {
            let isThere = (Level.all + Level.hidden).contains { level in
                let last = level.fish.contains { $0.kind == .ho } ? [.ho] : level.fish.suffix(level.atOnce).map(\.kind)
                return last.contains(dish.kind) && level.toppings.contains { $0.traits.flavour == dish.flavour }
            }
            #expect(isThere, "\(dish.id)")
        }
    }
}
