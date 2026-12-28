import Foundation
import Testing

@testable import GameCore

/// The shapes alone, without a game.
@Suite struct ShapeTests {
    private static let stuffs: [Stuff] =
        FishKind.allCases.flatMap { [Stuff.fish(0, $0, heading: 1), .fish(0, $0, heading: -1)] }
        + ToppingKind.allCases.filter(\.makesPieces).map { .topping($0) }

    private func body(_ stuff: Stuff, at place: Vec = Vec(500, 230), angle: Double = 0) -> Piece {
        Piece(id: 0, stuff: stuff, outline: stuff.outline, faces: [], position: place, angle: angle)
    }

    @Test(arguments: stuffs) func everyOutlineIsConvexAndRunsCounterClockwise(stuff: Stuff) {
        let points = stuff.outline
        for i in points.indices {
            let (a, b, c) = (points[i], points[(i + 1) % points.count], points[(i + 2) % points.count])
            #expect((b - a).cross(c - b) > 0)
        }
    }

    /// Any angle, anywhere, through earlier cuts: no flesh appears or gets lost.
    @Test(arguments: stuffs) func theAreasAddUpAfterManyCuts(stuff: Stuff) {
        var rng = SeededRandom(seed: 3)
        for round in 0..<40 {
            let whole = body(stuff, angle: .random(in: -3...3, using: &rng))
            var pieces = [whole]
            var cuts = 0
            for _ in 0..<60 {
                let aim = pieces.randomElement(using: &rng)!
                let blade = Chop(
                    at: aim.middle + Vec(.random(in: -30...30, using: &rng), .random(in: -30...30, using: &rng)),
                    force: .angled, angle: .random(in: -1.6...1.6, using: &rng))
                pieces = pieces.flatMap { piece -> [Piece] in
                    guard piece.isTouched(by: blade) else { return [piece] }
                    switch Shape.slice(piece, by: blade) {
                    case .scraped: return [piece]
                    case .partly(let notch):
                        var piece = piece
                        piece.notches.append(notch)
                        return [piece]
                    case .through(let left, let right, let face):
                        cuts += 1
                        return [left, right].map {
                            Piece(id: 0, stuff: stuff, outline: $0, faces: piece.faces + [face], position: piece.position, angle: piece.angle)
                        }
                    }
                }
            }
            let sum = pieces.reduce(0) { $0 + $1.area }
            #expect(abs(sum - whole.area) < 1e-6 * whole.area, "round \(round)")
            #expect(abs(pieces.reduce(0) { $0 + $1.share } - 1) < 1e-6)
            #expect(pieces.allSatisfy { $0.share >= Piece.sliver * 0.999 }, "no slivers")
            #expect(cuts > 0 && pieces.count == cuts + 1)
        }
    }

    /// The piece turned and moved, and the blade still cuts where it is seen.
    @Test func theCutIsOnTheBladesLineOnTheBoard() {
        var rng = SeededRandom(seed: 8)
        for _ in 0..<300 {
            let piece = body(.fish(0, .loc, heading: -1), at: Vec(400, 200), angle: .random(in: -3...3, using: &rng))
            let blade = Chop(at: piece.middle + Vec(.random(in: -20...20, using: &rng), 5), force: .angled, angle: .random(in: -1.6...1.6, using: &rng))
            guard case .through(_, _, let face) = Shape.slice(piece, by: blade, isThrough: true) else { continue }
            for end in [face.0, face.1] {
                let off = (piece.onBoard(end) - blade.point).cross(blade.direction)
                #expect(abs(off) < 1e-6)
            }
        }
    }

    @Test func aBladeThatIsTooShortCutsInAndTheNextOneFinishes() {
        // Along a cá lóc: 250 long, and the edge has 118.
        var piece = body(.fish(0, .loc, heading: 1))
        func blade(_ x: Double) -> Chop { Chop(at: Vec(x, 230), force: .angled, angle: .pi / 2) }
        guard case .partly(let first) = Shape.slice(piece, by: blade(440)) else { Issue.record("it went through"); return }
        #expect(abs((first.1 - first.0).length - 118) < 1)
        piece.notches.append(first)
        // The same place again adds nothing.
        if case .through = Shape.slice(piece, by: blade(440)) { Issue.record("cut twice in one place") }
        guard case .through = Shape.slice(piece, by: blade(555)) else { Issue.record("not finished"); return }
        // A wide cleaver needs no second chop across the body.
        guard case .through = Shape.slice(body(.fish(0, .ho, heading: 1)), by: { var c = Chop(at: Vec(500, 230)); c.half = 75; return c }()) else {
            Issue.record("the cleaver stopped")
            return
        }
    }

    @Test func aBladeBesideItDoesNothing() {
        let piece = body(.fish(0, .ro, heading: 1))
        #expect(!piece.isTouched(by: Chop(at: Vec(700, 230))))
        #expect(!piece.isTouched(by: Chop(at: Vec(500, 400))))
        // A nick at the very nose is no slice.
        if case .through = Shape.slice(piece, by: Chop(at: Vec(577.5, 230))) { Issue.record("a sliver") }
    }
}

@Suite struct PhysicsTests {
    private func sliced(_ fish: String = "c", at place: Vec = Vec(500, 230), kit: Kit = Kit(), _ chops: [Chop]) -> Game {
        var game = board(fish, at: place, kit: kit)
        game.lay(at: place)
        game.land(Chop(at: place))
        for chop in chops where !game.isOver { game.land(chop) }
        return game
    }

    @Test func theHalvesPartAlongTheNormalAndComeToRest() {
        for angle in [0.0, 0.5, -0.9] {
            var game = board("c", at: Vec(500, 230))
            game.lay(at: Vec(500, 230))
            let blade = Chop(at: Vec(500, 230), force: .angled, angle: angle)
            game.land(blade)
            let start = game.pieces
            #expect(start.count == 2)
            let normal = Vec(cos(angle), -sin(angle))
            for piece in start { #expect(abs(piece.velocity.cross(normal)) < 1e-6 && piece.isMoving) }
            game.rest(0.8)
            let gap = (game.pieces[1].place - game.pieces[0].place).dot(normal)
            #expect(abs(gap) > abs((start[1].place - start[0].place).dot(normal)) + 5)
            #expect(game.pieces.allSatisfy { !$0.isMoving })
        }
    }

    /// A small piece flies further than a big one from the same blow.
    @Test func theLightSideFliesFurther() {
        var game = board("l", at: Vec(500, 230))
        game.lay(at: Vec(500, 230))
        game.land(Vec(585, 230))
        let sorted = game.pieces.sorted { $0.area < $1.area }
        #expect(sorted[0].velocity.length > sorted[1].velocity.length)
    }

    @Test func aHeavierBlowPushesHarderAndOilCarriesFurther() {
        func gap(_ force: Chop.Force, oily: Bool = false, blade: Double = 59) -> Double {
            var kit = Kit()
            kit.blade = blade
            var game = board("h", at: Vec(500, 230), kit: kit) { $0.oily = oily }
            game.lay(at: Vec(500, 230))
            game.land(Chop(at: Vec(500, 230), force: force))
            game.rest(0.85)
            return (game.pieces[0].place - game.pieces[1].place).length
        }
        #expect(gap(.heavy) > gap(.plain) + 2)
        #expect(gap(.plain, oily: true) > gap(.plain) + 2)
        #expect(gap(.plain, blade: 66) > gap(.plain, blade: 53))
    }

    /// Slices bump into each other and into bowls, and stay on the board.
    @Test(arguments: 0..<30) func nothingLeavesTheBoardOrLiesInsideAnother(seed: Int) {
        var rng = SeededRandom(seed: UInt64(seed))
        let place = Vec(seed % 2 == 0 ? 110 : 890, seed % 3 == 0 ? 60 : 400)
        var game = board("c2", at: place)
        game.lay(at: place)
        game.fish[0].hitsLeft = 1
        game.toppings = [Topping(id: 9, kind: .bowl, position: Vec(place.x < 500 ? 300 : 700, place.y), home: .zero)]
        game.land(Chop(at: place))
        while let feast = game.feasts.first, feast.remaining > 0.25 {
            let aim = game.pieces.max { $0.area < $1.area }!
            game.land(Chop(at: aim.middle, force: .angled, angle: .random(in: -1.5...1.5, using: &rng)))
        }
        let area = game.pieces.reduce(0) { $0 + $1.area }
        #expect(abs(area - Shape.area(FishKind.chep.outline(heading: 1))) < 0.01)
        game.dine()
        for _ in 0..<240 { game.settle(tick) }
        for piece in game.pieces {
            for corner in piece.corners {
                #expect((-2...1002).contains(corner.x) && (-2...462).contains(corner.y), "\(corner)")
            }
        }
        for (i, a) in game.pieces.enumerated() {
            for b in game.pieces.dropFirst(i + 1) {
                #expect(Shape.overlap(a.corners, b.corners)?.depth ?? 0 < 6)
            }
            #expect(Shape.overlap(a.corners, game.toppings[0].kind.outline.map { $0 + game.toppings[0].position })?.depth ?? 0 < 6)
        }
    }

    /// Two hundred fast chops of any sort, at a heap that keeps growing.
    @Test func twoHundredFastChops() {
        var rng = SeededRandom(seed: 77)
        var game = board("r2", at: Vec(150, 230))
        let clock = ContinuousClock()
        var steps = 0
        let time = clock.measure {
            for i in 0..<200 {
                if i % 8 == 0 {
                    game.toppings = [Topping(id: 1000 + i, kind: .tomato, position: Vec(.random(in: 500...900, using: &rng), 230), home: .zero)]
                }
                let spot = Vec(.random(in: 460...940, using: &rng), .random(in: 170...290, using: &rng))
                game.chop(Chop(at: spot, force: i % 3 == 0 ? .heavy : .angled, angle: .random(in: -1.5...1.5, using: &rng)))
                for _ in 0..<24 { _ = game.step(tick); steps += 1 }
                if game.pieces.count > Piece.most || !game.pieces.allSatisfy({ $0.place.x.isFinite && $0.angle.isFinite }) {
                    Issue.record("broken at \(i)")
                    return
                }
            }
        }
        #expect(game.pieces.count > 20)
        #expect(time / steps < .milliseconds(2), "a frame has 8.3 ms")
    }

    @Test func theSameChopsGiveTheSamePieces() {
        func heap() -> [Vec] {
            var game = sliced(kit: Kit(), [Chop(at: Vec(470, 230)), Chop(at: Vec(540, 235), force: .angled, angle: 0.7), Chop(at: Vec(520, 220))])
            game.rest(0.5)
            return game.pieces.map(\.place) + game.pieces.map { Vec($0.angle, $0.area) }
        }
        #expect(heap() == heap())
    }
}

@Suite struct FeastTests {
    /// The last hit is done and the slicing begins.
    private func opened(_ fish: String = "c", kit: Kit = Kit(), limit: Int = 0, _ blow: Chop.Force = .plain) -> Game {
        var game = board(fish, at: Vec(500, 230), kit: kit) { $0.chopLimit = limit }
        game.lay(at: Vec(500, 230))
        game.land(Chop(at: Vec(500, 230), force: blow))
        return game
    }

    @Test func manyChopsCutManySlicesAndCostNothing() {
        var game = opened()
        let spent = game.spent
        #expect(game.fish[0].isCut && !game.isWon && game.feasts.count == 1)
        var events: [GameEvent] = []
        for _ in 0..<4 {
            let big = game.pieces.max { $0.area < $1.area }!
            events += game.land(big.middle)
        }
        #expect(game.pieces.count == 6 && game.feasts[0].cuts == 5)
        #expect(game.spent == spent && game.misses == 0 && events.misses == 0)
        events += game.dine()
        #expect(game.isWon && events.contains(.won))
        #expect(game.plates.count == 1 && game.plates[0].slices == 6 && game.plates[0].points > 0)
    }

    /// Time enough for a person: at least five chops at a quick tapping pace.
    @Test func thereIsTimeForAFewChops() {
        var game = opened()
        var chops = 0
        // A chop that cannot land in time hits the empty board.
        while let feast = game.feasts.first, feast.remaining > 0.15 {
            let big = game.pieces.max { $0.area < $1.area }!
            game.land(big.middle)
            game.rest(0.02)
            chops += 1
        }
        #expect((5...12).contains(chops))
    }

    /// Time to read the lesson, for the first fish of a new player and no other.
    @Test func onlyTheVeryFirstFishLiesStillForLonger() {
        func times(isFirst: Bool) -> [Double] {
            let level = Level.all.first { $0.fish.count == 2 }!
            var game = Game(level: level, seed: 4, isFirstFeast: isFirst)
            var player = AutoPlayer.demo(winning: true)
            var totals: [Int: Double] = [:]
            while !game.isOver, game.elapsed < 60 {
                player.act(on: &game)
                _ = game.step(tick)
                for feast in game.feasts { totals[feast.fish] = feast.total }
            }
            return totals.sorted { $0.key < $1.key }.map(\.value)
        }
        let (new, old) = (times(isFirst: true), times(isFirst: false))
        #expect(new.count == 2 && old.count == 2)
        #expect(new[0] >= 3 && new[1] < 2 && old.allSatisfy { $0 < 2 })
    }

    @Test func aBetterHitGivesMoreTime() {
        let plain = opened().feasts[0].total
        #expect(opened(.init("c"), .heavy).feasts[0].total > plain)
        var game = board("c")
        game.fish[0].phase = .dizzy(remaining: 1, total: 1)
        game.knife.state = .falling(remaining: tick / 2, total: 0.09)
        game.knife.chop = Chop(at: game.fish[0].position)
        _ = game.step(tick)
        #expect(game.feasts[0].total > plain, "a perfect one")
        #expect(opened("h").feasts[0].total > plain)
    }

    /// Stopping keeps the plate. Bare wood costs all of it.
    @Test func greedHasAPrice() {
        var safe = opened()
        for x in [470.0, 530, 440, 560] { safe.land(Vec(x, 230)) }
        var greedy = safe
        safe.dine()
        #expect(safe.plates[0].points > 0 && !safe.plates[0].isSpoiled)
        let (misses, spent) = (greedy.misses, greedy.spent)
        let events = greedy.land(Vec(500, 110))
        #expect(events.contains(.feastSpoiled(fish: 0)) && greedy.feasts.isEmpty && greedy.isWon)
        #expect(greedy.plates[0].points == 0 && greedy.misses == misses && greedy.spent == spent)
        #expect(greedy.score < safe.score)
    }

    @Test func evenSlicesPayMoreThanMash() {
        let even = Feast.Plate(areas: [10, 10, 10, 10, 10, 10], ragged: 0, isSpoiled: false)
        let mash = Feast.Plate(areas: [45, 5, 5, 3, 1, 1], ragged: 4, isSpoiled: false)
        #expect(even.points > mash.points * 3 && even.isNeat && !mash.isNeat)
        #expect(Feast.Plate(areas: [10, 10], ragged: 0, isSpoiled: false).points == 0, "one cut is no art")
        #expect(Feast.Plate(areas: [], ragged: 0, isSpoiled: false).points == 0)
    }

    @Test func theLastChopOfTheLevelStillAllowsSlicing() {
        var game = board("c", at: Vec(500, 230)) { $0.chopLimit = 1 }
        game.lay(at: Vec(500, 230))
        game.land(Vec(500, 230))
        #expect(game.chopsLeft == 0 && !game.isLost)
        game.land(game.pieces[0].middle)
        #expect(game.pieces.count == 3)
        game.dine()
        #expect(game.isWon && !game.isLost)
    }

    /// Between two fish the slices are cleared away.
    @Test func theNextFishFindsACleanBoard() {
        var game = opened("c r")
        let events = game.dine()
        #expect(events.contains { if case .served(0, _) = $0 { true } else { false } })
        #expect(game.pieces.isEmpty && !game.isWon)
        #expect(game.run { $1.contains(.entered(fish: 1)) }.count > 0)
    }

    // MARK: A tough fish

    @Test func aSecondChopWhileItIsPinnedGoesDeeper() {
        var game = opened("l3")
        #expect(game.fish[0].hitsLeft == 2)
        let side = game.fish[0].position + Vec(70, 0)
        let events = game.land(side)
        #expect(events.hits == 1 && game.fish[0].hitsLeft == 1 && game.misses == 0)
        // No third one, and none beside the first.
        #expect(game.land(game.fish[0].position - Vec(70, 0)).hits == 0)
        var other = opened("l3")
        #expect(other.land(other.fish[0].position + Vec(10, 0)).hits == 0)
        #expect(other.fish[0].hitsLeft == 2)
    }

    /// The last layer needs an open fish, so pinning never ends a fight alone.
    @Test func aPinnedFishKeepsItsLastLayerAndFlees() {
        var game = opened("l2")
        game.land(game.fish[0].position + Vec(70, 0))
        #expect(game.fish[0].hitsLeft == 1 && !game.fish[0].isCut)
        game.run { game, _ in game.fish[0].isWatchingForTest }
        #expect(game.fish[0].hitsTaken == 1, "it keeps the wound")
    }
}

extension Fish {
    fileprivate var isWatchingForTest: Bool { isWatching }
}
