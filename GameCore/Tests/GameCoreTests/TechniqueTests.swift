import Foundation
import Testing

@testable import GameCore

@Suite struct TechniqueTests {
    @Test func aPlainChopIsNoTechnique() {
        var game = board("r")
        game.lay(at: Vec(500, 230))
        let events = game.land(Vec(500, 230))
        #expect(events.hits == 1 && events.techniques.isEmpty)
    }

    @Test(arguments: [(0.0, true), (0.06, true), (0.16, false)]) func perfectIsTheFirstMoment(wait: Double, isPerfect: Bool) {
        var game = board("r")
        game.fish[0].phase = .dizzy(remaining: 1 - wait, total: 1)
        game.knife.state = .falling(remaining: tick / 2, total: 0.09)
        game.knife.chop = Chop(at: game.fish[0].position)
        game.knife.position = game.fish[0].position
        let events = game.step(tick)
        #expect(events.hits == 1)
        #expect(events.techniques.contains(.perfect) == isPerfect)
    }

    /// A blink too early still counts. A tenth of a second does not.
    @Test(arguments: [(0.03, 1), (0.10, 0)]) func aBlinkTooEarlyIsForgiven(early: Double, hits: Int) {
        var game = board("r")
        let plan = DodgePlan(style: .hop, first: .init(to: Vec(700, 230), duration: 0.36, height: 70))
        game.fish[0].phase = .dodging(plan: plan, from: Vec(500, 230), elapsed: 0.36 - early)
        game.knife.state = .falling(remaining: tick / 2, total: 0.09)
        game.knife.chop = Chop(at: Vec(700, 230))
        game.knife.position = Vec(700, 230)
        let events = game.step(tick)
        #expect(events.hits == hits)
    }

    /// The knife rushes in and stops. The fish jumps, and no chop is spent.
    private func rush(_ game: inout Game) -> [GameEvent] {
        let goal = game.fish[0].position + Vec(50, 0)
        game.touch(at: goal + Vec(400, 0))
        var events = game.step(tick)
        for i in 1...10 {
            game.moveKnife(to: goal + Vec(400 - 40 * Double(i), 0))
            events += game.step(tick)
        }
        return events
    }

    @Test func aFeintScaresWithoutAMissAndGetsOld() {
        var game = board("l", at: Vec(300, 230)) { $0.smart = 0.5 }
        // The clock starts with the first touch.
        game.touch(at: Vec(900, 60))
        var scares = 0
        var laughs = 0
        for _ in 0..<5 {
            game.run { game, _ in game.fish[0].phase == .alert && game.fish[0].calmFor > 0.3 }
            let events = rush(&game)
            if events.contains(.startled(fish: 0)) { scares += 1 }
            if events.causes.contains(.feint) { laughs += 1 }
        }
        #expect(scares == 2 && laughs >= 2)
        #expect(game.misses == 0 && game.chops == 0)
    }

    @Test func aHitAfterAFeintCountsAsOne() {
        var game = board("l", at: Vec(300, 230)) { $0.window = 0.8 }
        game.rest(0.1)
        game.touch(at: Vec(900, 400))
        game.rest(0.3)
        _ = rush(&game)
        game.untilDizzy()
        game.rest(0.2)
        #expect(game.land(game.fish[0].position).techniques.contains(.feint))
    }

    /// A slow finger never scares anybody.
    @Test func carryingTheKnifeSlowlyIsNoFeint() {
        var game = board("l", at: Vec(300, 230))
        game.touch(at: Vec(800, 230))
        for i in 1...120 {
            game.moveKnife(to: Vec(800 - 4 * Double(i), 230))
            let events = game.step(tick)
            #expect(events.dodges.isEmpty)
        }
    }

    @Test func anAngledBladeFitsATurnedFish() {
        let angle = 0.8
        let off = Vec(-sin(angle), cos(angle)) * 30.0
        for (force, lean, hits) in [(Chop.Force.plain, 0.0, 0), (.angled, -angle, 1), (.angled, angle, 0)] {
            var game = board("c")
            game.lay(at: Vec(500, 230), angle: angle)
            let events = game.land(Chop(at: Vec(500, 230) + off, force: force, angle: lean))
            #expect(events.hits == hits, "\(force) \(lean)")
            #expect(events.techniques.contains(.angled) == (hits == 1))
        }
    }

    @Test func aHeavyChopGoesThroughTwoLayersButNotTheBoss() {
        for (fish, left) in [("l2", 0), ("l3", 1), ("h6", 5)] {
            var game = board(fish)
            game.lay(at: Vec(500, 230))
            game.land(Chop(at: Vec(500, 230), force: .heavy))
            #expect(game.fish[0].hitsLeft == left)
        }
    }

    @Test func aHeavyChopTakesLongerAndShakesEverybody() {
        #expect(Kit().fall(.heavy) > Kit().fall(.plain) && Kit().recover(.heavy) > Kit().recover(.plain))
        var game = board("r", at: Vec(300, 230))
        #expect(game.land(Chop(at: Vec(540, 230), force: .heavy)).dodges.count == 1)
        var other = board("r", at: Vec(300, 230))
        #expect(other.land(Vec(540, 230)).dodges.isEmpty)
    }

    /// Reading the second hop: the blade meets the fish where it touches down.
    @Test(arguments: [(0.0, true), (0.06, true), (-0.06, true), (0.14, false)]) func aDoubleChopMeetsTheHopInTheMiddle(late: Double, hits: Bool) {
        var game = board("t2", at: Vec(400, 230))
        game.chop(at: Vec(400, 230))
        game.run { game, _ in if case .dodging = game.fish[0].phase { true } else { false } }
        guard case .dodging(let plan, _, _) = game.fish[0].phase else { return }
        var events: [GameEvent] = []
        for _ in 0..<200 {
            if case .dodging(_, _, let clock) = game.fish[0].phase, clock + Kit().fallTime >= plan.first.duration + late, game.knife.state == .ready {
                events += game.land(plan.first.to)
                break
            }
            events += game.step(tick)
        }
        #expect(events.techniques.contains(.double) == hits)
        #expect(events.hits == (hits ? 1 : 0))
    }

    @Test func aFishAtTheEdgeStaysDizzyLonger() {
        var game = board("r", at: Vec(720, 230), seed: 3)
        game.touch(at: Vec(640, 230))
        let events = { () -> [GameEvent] in
            game.chop(at: Vec(650, 230))
            return game.untilDizzy()
        }()
        #expect(events.contains(.cornered(fish: 0)))
        if case .dizzy(_, let total) = game.fish[0].phase { #expect(total > game.level.window + 0.1) }
        game.rest(0.2)
        #expect(game.land(game.fish[0].position).techniques.contains(.corner))
    }

    @Test func aSliceGoesThroughTwoFish() {
        var game = board("r r") { $0.atOnce = 2 }
        game.lay(0, at: Vec(500, 130))
        game.lay(1, at: Vec(500, 330))
        let events = game.land(.slice(from: Vec(500, 40), to: Vec(500, 420))) + game.dine()
        #expect(events.hits == 2 && events.contains(.twoAtOnce) && events.contains(.won))
        #expect(events.techniques.contains(.slice))
        #expect(game.twins == 1)
    }

    @Test func aSliceAlongTheBodyOnlyScratches() {
        var game = board("l")
        game.lay(at: Vec(500, 230))
        let events = game.land(.slice(from: Vec(350, 235), to: Vec(650, 225)))
        #expect(events.hits == 0 && events.scratches == 1)
    }

    @Test func aChopThatHitsNobodyWakesTheFish() {
        // In the air: it lands awake.
        var game = board("c", at: Vec(300, 230), seed: 2)
        game.chop(at: Vec(300, 230))
        game.rest(0.15)
        game.chop(at: Vec(900, 60))
        let events = game.run { $1.contains(.woke(fish: 0)) }
        #expect(!events.contains(.landed(fish: 0)) && events.causes.contains(.woke))
        // On the board: it comes round at once.
        var other = board("c")
        other.lay(at: Vec(300, 230))
        other.land(Vec(900, 60))
        other.rest(0.2)
        #expect(!other.fish[0].isOpen)
    }

    @Test func showingOffIsAChance() {
        var game = board("l") { $0.smart = 0.5 }
        game.land(Vec(20, 20))
        let events = game.run { game, _ in if case .showingOff = game.fish[0].phase { true } else { false } }
        #expect(events.causes.contains(.bored))
        game.rest(0.3)
        #expect(game.land(game.fish[0].position).hits == 1)
    }

    /// Each fake opening lasts long enough to see its tell, and a chop is dodged.
    @Test(arguments: Ruse.allCases) func aFakeOpeningIsNotOne(ruse: Ruse) {
        #expect(Fish.pretendTime >= 1)
        var game = board("t2")
        game.fish[0].phase = .pretending(ruse, remaining: 1)
        #expect(!game.fish[0].isOpen)
        let events = game.land(game.fish[0].position)
        #expect(events.hits == 0 && events.dodges.count == 1 && events.causes.contains(.fooled))
    }

    @Test func theLastHitOfALevelHasOneMoreTrick() {
        var game = board("r") { $0.smart = 0.6 }
        game.daze()
        game.run { game, _ in if case .pretending(.halves, _) = game.fish[0].phase { true } else { false } }
        // Once, then never again.
        for _ in 0..<5 {
            game.run { game, _ in game.fish[0].phase == .alert }
            game.fish[0].calmFor = 0
            game.daze()
            game.run { game, _ in !game.fish[0].isOpen }
            #expect(game.fish[0].phase == .alert)
        }
    }

    @Test func aFakeTellPointsTheOtherWayAndLastsHalfASecond() {
        var game = board("r") { $0.bluff = 1; $0.smart = 0.6 }
        game.fish[0].hasTricked = true
        game.daze()
        game.run { game, _ in game.fish[0].phase == .alert }
        var shown = 0.0
        while let fake = game.fish[0].fake ?? (shown == 0 ? game.step(tick).isEmpty ? game.fish[0].fake : nil : nil) {
            let way = game.fish[0].plan.first.to - game.fish[0].position
            #expect(fake.dot(way) < 0)
            _ = game.step(tick)
            shown += tick
        }
        #expect((0.4...0.7).contains(shown))
        #expect(game.fish[0].phase == .alert, "the true tell follows")
    }
}

@Suite struct NearMissTests {
    private func nearly(_ events: [GameEvent]) -> Nearly? {
        events.compactMap { if case .nearly(_, let one, _) = $0 { one } else { nil } }.first
    }

    /// Measured by hand: the blade is 100 beside the centre of a cá rô, whose
    /// nose is at 80.
    @Test(arguments: [100.0, 90, 120, 81]) func theGapIsTheRealOne(aside: Double) {
        var game = board("r2")
        game.lay(at: Vec(500, 230))
        guard case .gap(let gap)? = nearly(game.land(Vec(500 + aside, 230))) else {
            Issue.record("no gap shown")
            return
        }
        #expect(abs(gap - (aside - 80)) < 1.5)
    }

    @Test func offTheLineIsMeasuredFromTheLine() {
        var game = board("r2")
        game.lay(at: Vec(500, 230))
        guard case .off(let off)? = nearly(game.land(Vec(500, 230 + 26 + 9))) else {
            Issue.record("nothing shown")
            return
        }
        #expect(abs(off - 9) < 0.001)
    }

    @Test(arguments: [0.05, 0.12, 0.2]) func lateIsMeasuredFromTheEndOfTheWindow(late: Double) {
        var game = board("r2")
        game.fish[0].phase = .dizzy(remaining: 0.5, total: 2)
        let spot = game.fish[0].position
        game.rest(0.5 - Kit().fallTime + late)
        guard case .late(let shown)? = nearly(game.land(spot)) else {
            Issue.record("nothing shown")
            return
        }
        #expect(abs(shown - late) < 0.03)
    }

    @Test func earlyIsMeasuredToTheLanding() {
        var game = board("r2")
        let plan = DodgePlan(style: .hop, first: .init(to: Vec(700, 230), duration: 0.5, height: 70))
        game.fish[0].phase = .dodging(plan: plan, from: Vec(400, 230), elapsed: 0.25)
        guard case .early(let shown)? = nearly(game.land(Vec(700, 230))) else {
            Issue.record("nothing shown")
            return
        }
        #expect(abs(shown - (0.25 - Kit().fallTime)) < 0.02)
    }

    @Test func aFarMissSaysNothing() {
        var game = board("r2")
        game.lay(at: Vec(200, 230))
        #expect(nearly(game.land(Vec(800, 230))) == nil)
    }

    /// Never a fake miss: whatever the blade touches by the rules is a hit.
    @Test func aMissIsNeverAHit() {
        var rng = SeededRandom(seed: 4)
        for _ in 0..<600 {
            var game = board("c2")
            let angle = Double.random(in: -0.9...0.9, using: &rng)
            game.lay(at: Vec(500, 230), angle: angle)
            let blow = Chop(at: Vec(.random(in: 380...620, using: &rng), .random(in: 150...310, using: &rng)))
            let contact = game.fish[0].contact(with: blow, tolerance: FishKind.chep.middleTolerance)
            let events = game.land(blow)
            if case .hit = contact { #expect(events.hits == 1) } else { #expect(events.hits == 0) }
        }
    }
}

@Suite struct GestureTests {
    /// Points per second and noise of a real finger.
    private func finger(_ path: [(Vec, Double)], shake: Double = 0, seed: UInt64 = 1) -> Gesture.Move {
        var rng = SeededRandom(seed: seed)
        func shaky(_ point: Vec) -> Vec {
            shake == 0 ? point : point + Vec(.random(in: -shake...shake, using: &rng), .random(in: -shake...shake, using: &rng))
        }
        var gesture = Gesture(at: path[0].0, time: 0)
        for (point, _) in path.dropFirst().dropLast() { gesture.move(to: shaky(point)) }
        return gesture.end(at: shaky(path.last!.0), time: path.last!.1)
    }

    private func line(_ from: Vec, _ to: Vec, over time: Double) -> [(Vec, Double)] {
        (0...20).map { step -> (Vec, Double) in
            let part = Double(step) / 20
            let point: Vec = from + (to - from) * part
            return (point, time * part)
        }
    }

    /// Children and tired thumbs shake. A tap stays a tap.
    @Test(arguments: 0..<200) func aShakyTapIsATap(seed: Int) {
        var rng = SeededRandom(seed: UInt64(seed))
        let time = Double.random(in: 0.03...0.38, using: &rng)
        let spot = Vec(300, 200)
        let path = (0...10).map { (spot, time * Double($0) / 10) }
        #expect(finger(path, shake: 14, seed: UInt64(seed)) == .tap)
    }

    @Test(arguments: 0..<50) func aShakyLongPressIsAHold(seed: Int) {
        let path = (0...10).map { (Vec(300, 200), 0.6 * Double($0) / 10) }
        #expect(finger(path, shake: 14, seed: UInt64(seed)) == .hold)
    }

    @Test func swipesSlicesAndDrags() {
        let from = Vec(300, 200)
        #expect(finger(line(from, from + Vec(40, 60), over: 0.12), shake: 4) == .swipe)
        #expect(finger(line(from, from + Vec(0, -150), over: 0.2), shake: 4) == .swipe)
        #expect(finger(line(from, from + Vec(0, 220), over: 0.25), shake: 4) == .slice)
        #expect(finger(line(from, from + Vec(200, 0), over: 0.9), shake: 4) == .drag)
        // Out and back: a feint, not a tap.
        #expect(finger([(from, 0), (from + Vec(120, 0), 0.2), (from, 0.5)]) == .drag)
    }

    @Test func theRingFillsOnlyForAStillFinger() {
        var gesture = Gesture(at: .zero, time: 0)
        #expect(gesture.charge(at: 0.1) == 0)
        #expect(gesture.charge(at: 0.3) > 0 && gesture.charge(at: 0.3) < 1)
        #expect(gesture.charge(at: Gesture.holdTime) == 1)
        gesture.move(to: Vec(60, 0))
        #expect(gesture.charge(at: 1) == 0)
    }

    @Test func aBladeLiesAlongTheSwipe() {
        let eighth = Double.pi / 4
        let swipes: [(Vec, Vec, Double)] = [
            (.zero, Vec(0, 100), 0), (Vec(0, 100), .zero, 0), (.zero, Vec(50, 50), eighth), (Vec(0, 50), Vec(50, 0), -eighth),
        ]
        for (from, to, angle) in swipes {
            let lean = Chop.angled(from: from, to: to).angle
            #expect(abs(lean - angle) < 1e-9)
        }
    }
}
