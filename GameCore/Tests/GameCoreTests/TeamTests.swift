import Testing

@testable import GameCore

@Suite struct TeamTests {
    /// Two fish far apart: the first one is watched, the other has the role.
    private func pair(_ role: Role?, _ change: (inout Level) -> Void = { _ in }) -> Game {
        var game = board("r2 r2 r") {
            $0.atOnce = 2
            $0.smart = 0.5
            $0.roles = role.map { [1: $0] } ?? [:]
            change(&$0)
        }
        game.fish[0].position = Vec(250, 230)
        game.fish[1].position = Vec(800, 230)
        return game
    }

    private func rush(_ game: inout Game) -> [GameEvent] {
        game.touch(at: Vec(20, 20))
        game.rest(0.4)
        let place = game.fish[0].position
        game.touch(at: place + Vec(400, 150))
        var events: [GameEvent] = []
        for i in 1...10 {
            game.moveKnife(to: place + Vec(400 - 38 * Double(i), 150 - 15 * Double(i)))
            events += game.step(tick)
        }
        return events
    }

    @Test func theLookoutSeesAFeint() {
        var alone = pair(nil)
        check(rush(&alone).contains(.startled(fish: 0)))
        var watched = pair(.lookout)
        let events = rush(&watched)
        #expect(events.contains(.warned(fish: 0, by: 1)) && !events.contains(.startled(fish: 0)))
        // Take the lookout first, and the feint works again.
        var blind = pair(.lookout)
        blind.fish[1].phase = .stunned(remaining: 5)
        check(rush(&blind).contains(.startled(fish: 0)))
    }

    /// A helper takes the gifts away, but never the time a person needs.
    @Test func theHealerCutsTheBreakShort() {
        for (role, longest) in [(Role?.none, 1.0), (.healer, Fish.leastWindow)] {
            var game = pair(role) { $0.window = 0.6 }
            game.fish[1].calmFor = 0
            var events: [GameEvent] = []
            var healer = game.fish[1]
            var events0 = events
            let window = game.teamWindow(0, 0.6, &events0)
            events += events0
            healer.role = role
            #expect(window <= longest && window >= Fish.leastWindow)
            #expect(events.contains(.healed(fish: 0, by: 1)) == (role != nil))
        }
    }

    @Test func aCowardAloneIsHelpless() {
        var game = pair(.coward)
        var events: [GameEvent] = []
        check(game.teamWindow(1, 0.5, &events) == 0.5)
        game.fish[0].phase = .cut
        check(game.teamWindow(1, 0.5, &events) == 0.65)
    }

    @Test func aCowardHidesBehindSomebody() {
        var behind = 0
        for seed in 0..<40 {
            var game = board("r2 l2 r", seed: UInt64(seed)) {
                $0.atOnce = 2
                $0.smart = 0.6
                $0.moves = [.dive, .dart]
                $0.roles = [0: .coward]
            }
            game.begin()
            game.rest(0.3)
            game.chop(at: game.fish[0].position)
            if case .hide? = game.run(limit: 2, until: { !$1.dodges.isEmpty }).dodges.first { behind += 1 }
        }
        #expect(behind >= 15)
    }

    @Test func theBullyClearsTheBoard() {
        var game = pair(.bully)
        game.tools = [.salt: 2]
        check(game.use(.salt, at: Vec(700, 230)))
        let events = game.run { $1.contains { if case .toolStolen = $0 { true } else { false } } }
        #expect(!events.contains { if case .toolGone = $0 { true } else { false } } && game.props.isEmpty)
    }

    /// Each role comes alone first, on a level with company.
    @Test func rolesAreLearnedOneByOne() {
        var known: Set<Role> = []
        for level in Level.all {
            let new = Set(level.roles.values).subtracting(known)
            #expect(new.count <= 1, "level \(level.id)")
            #expect(level.roles.isEmpty || level.atOnce > 1)
            #expect(level.roles.keys.allSatisfy { $0 < level.fish.count && level.fish[$0].kind != .ho })
            known.formUnion(new)
        }
        #expect(known == Set(Role.allCases))
    }

    // MARK: The boss

    @Test func theBossLearnsWhatHitsIt() {
        for (force, counter) in [(Chop.Force.heavy, Technique.heavy), (.plain, .perfect)] {
            var game = board("h6")
            for _ in 0..<2 {
                game.lay(at: Vec(500, 230))
                game.land(Chop(at: Vec(500, 230), force: force))
                game.run { game, _ in if case .stunned = game.fish[0].phase { false } else { true } }
            }
            #expect(game.fish[0].bossPhase == 1 && game.fish[0].counter == counter)
            #expect(!game.fish[0].bossMoves().isEmpty)
        }
    }

    @Test(arguments: Technique.allCases) func everyPlanLeavesAMove(counter: Technique) {
        for taken in 0...5 {
            var fish = Fish(id: 0, kind: .ho, hits: 6, position: Board.centre, heading: 1)
            fish.hitsLeft = 6 - taken
            fish.counter = counter
            #expect(!fish.bossMoves().isEmpty)
        }
    }

    // MARK: Breath and hand

    @Test func wildChoppingTiresTheHandAndAPauseHelps() {
        var game = board("r9")
        game.fish[0].phase = .stunned(remaining: 99)
        func fall(_ game: Game) -> Double { if case .falling(_, let total) = game.knife.state { total } else { 0 } }
        var times: [Double] = []
        for _ in 0..<14 {
            game.chop(at: Vec(20, 20))
            game.run { game, _ in game.knife.isFalling }
            times.append(fall(game))
            game.run { game, _ in game.knife.state == .ready }
        }
        #expect(times.last! > times[0] * 1.1 && times.max()! <= game.kit.fall(.plain) * 1.2 + 1e-9)
        #expect(game.chops == 14, "a tired hand never drops a tap")
        game.rest(3.1)
        #expect(game.knife.tiredness == 0)
        // At a calm pace it never tires.
        for _ in 0..<5 {
            game.land(Vec(20, 20))
            game.rest(0.6)
        }
        #expect(game.knife.tiredness == 0)
    }
}

@Suite struct ToolTests {
    private func kitchen(_ tools: [Tool], _ fish: String = "r2", at place: Vec = Vec(500, 230), _ change: (inout Level) -> Void = { _ in }) -> Game {
        var game = board(fish, at: place, change)
        for tool in tools { game.tools[tool] = tool.uses }
        return game
    }

    @Test func theCookTakesTwoAndHardModeNone() {
        #expect(Game(level: Level.all[13], seed: 1, tools: Tool.allCases).tools.count == Tool.most)
        #expect(Game(level: Level.all[13], seed: 1, hard: true, tools: [.bait]).tools.isEmpty)
    }

    @Test func eachIsUsedUp() {
        var game = kitchen([.salt])
        check(game.use(.salt, at: Vec(200, 200)) && game.use(.salt, at: Vec(800, 200)) && !game.use(.salt, at: Vec(500, 200)))
        check(!game.use(.lid, at: Board.centre), "not taken along")
        _ = game.step(tick)
        #expect(game.props.count == 2)
        game.rest(Tool.salt.lasts + 0.1)
        #expect(game.props.isEmpty)
    }

    @Test func theTowelDriesTheBoard() {
        var game = kitchen([.towel], "l") { $0.oily = true }
        func reach(_ game: Game) -> Double { abs(game.fish[0].plan.landing.x - game.fish[0].position.x) }
        game.fish[0].position = Vec(300, 230)
        game.fish[0].heading = 1
        _ = game.step(tick)
        let wet = reach(game)
        game.toppings = [Topping(id: 1, kind: .sauce, position: Vec(560, 230), home: .zero)]
        check(game.use(.towel, at: Vec(500, 230)))
        _ = game.step(tick)
        #expect(reach(game) < wet * 0.8 && game.toppings.isEmpty)
    }

    @Test func theBaitWorksOnceOnEach() {
        var game = kitchen([.bait])
        game.tools[.bait] = 2
        check(game.use(.bait, at: Vec(700, 230)))
        game.run { $1.contains { if case .nibbled = $0 { true } else { false } } }
        #expect(game.fish[0].isOpen && game.props.isEmpty)
        var dice = SeededRandom(seed: 4)
        game.fish[0].becomeAlert(rng: &dice)
        check(game.use(.bait, at: Vec(700, 230)))
        game.rest(2)
        #expect(!game.fish[0].isOpen)
    }

    @Test func theTongsNeedADizzyFish() {
        var game = kitchen([.tongs])
        check(!game.use(.tongs, at: Vec(500, 230)) && game.tools[.tongs] == 2, "not wasted")
        game.fish[0].phase = .dizzy(remaining: 0.2, total: 0.4)
        check(game.use(.tongs, at: Vec(500, 230)))
        game.rest(0.2 + Tool.grip - 0.05)
        #expect(game.fish[0].isOpen)
        // They slip on a wet board, until somebody dries it.
        var wet = kitchen([.tongs, .towel]) { $0.oily = true }
        wet.fish[0].phase = .dizzy(remaining: 0.4, total: 0.4)
        check(!wet.use(.tongs, at: Vec(500, 230)))
        check(wet.use(.towel, at: Vec(500, 230)))
        _ = wet.step(tick)
        check(wet.use(.tongs, at: Vec(500, 230)))
    }

    @Test func aStoppedJumpDazes() {
        for (tool, place) in [(Tool.salt, Vec(620, 230)), (.lid, Vec(560, 230))] {
            var windows: [Double] = []
            for isThere in [false, true] {
                var game = kitchen([tool], "l2", at: Vec(300, 230))
                game.fish[0].heading = 1
                if isThere { check(game.use(tool, at: place)) }
                game.rest(0.1)
                game.chop(at: Vec(250, 230))
                #expect(game.untilDizzy().contains(.stopped(fish: 0, tool)) == isThere)
                if case .dizzy(_, let total) = game.fish[0].phase { windows.append(total) }
            }
            #expect(windows.count == 2 && windows[1] > windows[0] + 0.15, "\(tool) \(windows)")
        }
    }

    @Test func nobodyBitesUnderTheLookout() {
        for role in [Role?.none, .lookout] {
            var game = board("r2 r2 r") {
                $0.atOnce = 2
                $0.roles = role.map { [1: $0] } ?? [:]
            }
            game.tools[.bait] = 1
            check(game.use(.bait, at: Vec(500, 100)))
            let events = game.run(limit: 1) { $1.contains { if case .nibbled = $0 { true } else { false } } }
            // The lookout itself may be tempted, but not the one it watches over.
            #expect(events.contains { if case .nibbled(0, _) = $0 { true } else { false } } != (role != nil) || role == nil)
        }
    }

    /// No dodge ends in the salt or past the lid.
    @Test(arguments: FishKind.allCases, DodgeStyle.allCases) func saltAndLidHold(kind: FishKind, style: DodgeStyle) {
        var rng = SeededRandom(seed: 9)
        for x in [250.0, 400, 600, 750] {
            for _ in 0..<10 {
                var fish = Fish(id: 0, kind: kind, position: Vec(x, 230), heading: 1)
                fish.becomeAlert(rng: &rng)
                let far = Surroundings(knife: Vec(x < 500 ? 20 : 980, 20), isOily: false, speed: 1)
                var salted = far
                salted.salts = [Board.centre]
                let landing = fish.plan(style, salted).plan.landing
                #expect((landing - Board.centre).length >= Tool.salt.reach - 2, "\(landing)")
                var walled = far
                walled.walls = [Board.centre]
                let stop = fish.plan(style, walled).plan.landing
                if abs(stop.y - 230) < Tool.lid.reach { #expect((stop.x - 500) * (x - 500) > 0, "\(stop)") }
            }
        }
    }

    @Test func besideTheLidIsACorner() {
        var game = kitchen([.lid], "l2", at: Vec(300, 230))
        game.fish[0].heading = 1
        check(game.use(.lid, at: Vec(560, 230)))
        game.rest(0.1)
        game.chop(at: Vec(250, 230))
        check(game.untilDizzy().contains(.cornered(fish: 0)) && game.fish[0].position.x < 560)
    }

    @Test func theyOpenOneByOne() {
        #expect(Set(Tool.allCases.map(\.level)).count == Tool.allCases.count)
    }
}

/// What the tools are worth, measured with simulated people.
@Suite struct ToolBalanceTests {
    private func clear(_ id: Int, _ tools: [Tool], count: Int = 150) -> Double {
        (0..<count).map { play(Level.all[id - 1], seed: $0, .average, tools: tools) }.clear
    }

    /// Each helps somewhere, no level needs one, and no pair is the best on more
    /// than about a third of the levels.
    @Test func everyToolHasItsPlace() {
        let ids = [10, 12, 13, 14, 15, 16, 17, 18, 20]
        var best: [String: Int] = [:]
        var gain: [Tool: Double] = [:]
        for id in ids {
            let plain = clear(id, [])
            var single: [String] = []
            for tool in Tool.allCases {
                let share = clear(id, [tool])
                gain[tool] = max(gain[tool] ?? -1, share - plain)
                #expect(share > plain - 0.12, "\(tool) does harm on level \(id): \(plain) to \(share)")
                single.append("\(tool) \(Int(share * 100))")
            }
            var pairs: [(name: String, share: Double)] = []
            for (i, one) in Tool.allCases.enumerated() {
                for two in Tool.allCases.dropFirst(i + 1) { pairs.append(("\(one)+\(two)", clear(id, [one, two]))) }
            }
            pairs.sort { $0.share > $1.share }
            best[pairs[0].name, default: 0] += 1
            print("TOOL level \(id): none \(Int(plain * 100)), \(single.joined(separator: ", ")); \(pairs.prefix(4).map { "\($0.name) \(Int($0.share * 100))" }.joined(separator: ", "))")
        }
        for tool in Tool.allCases { #expect(gain[tool]! >= 0.02, "\(tool) helps nowhere") }
        #expect(best.values.max()! <= ids.count / 3 + 1, "\(best)")
    }
}
