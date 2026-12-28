import Foundation
import Testing

@testable import GameCore

typealias Saved = GameCore.Progress

@Suite struct ProgressTests {
    private func load(_ text: String) throws -> Saved {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("chatcane-\(UUID().uuidString)")
        let file = folder.appendingPathComponent("progress.json")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data(text.utf8).write(to: file)
        return ProgressStore(file: file).load()
    }

    private func text(_ progress: Saved) throws -> String {
        String(decoding: try JSONEncoder().encode(progress), as: UTF8.self)
    }

    private func win(_ level: Int, run: UInt64 = .random(in: 1...UInt64.max), time: Double = 20, misses: Int = 3, score: Int = 500, isServed: Bool = false) -> Outcome {
        var outcome = Outcome(run: run, level: level, record: Record(time: time, misses: misses, score: score))
        outcome.isWon = true
        outcome.isServed = isServed
        return outcome
    }

    /// Every lesson comes once in the life of a player, also after a restart.
    @Test func toolsOpenAndTwoComeAlong() throws {
        var progress = GameCore.Progress()
        func win(_ level: Int) -> Reward {
            var outcome = Outcome(run: UInt64(level), level: level, record: Record(time: 9, misses: 1, score: 100))
            outcome.isWon = true
            return progress.finish(outcome)
        }
        progress.take(.lid)
        #expect(progress.tools.isEmpty, "not won yet")
        #expect(win(6).newTool == .towel && win(7).newTool == .bait && win(9).newTool == .salt && win(10).newTool == nil)
        #expect(progress.tools == [.towel, .bait] && progress.owns(.salt) && !progress.owns(.tongs))
        // A third takes the place of the first, and a second tap puts one back.
        progress.take(.salt)
        #expect(progress.tools == [.bait, .salt])
        progress.take(.bait)
        #expect(progress.tools == [.salt])
        let copy = try JSONDecoder().decode(GameCore.Progress.self, from: JSONEncoder().encode(progress))
        #expect(copy == progress)
        // A file from before the tools, and one with a tool nobody knows.
        #expect(try JSONDecoder().decode(GameCore.Progress.self, from: Data(#"{"version":2}"#.utf8)).tools.isEmpty)
        #expect(try JSONDecoder().decode(GameCore.Progress.self, from: Data(#"{"version":2,"tools":["fork","lid"]}"#.utf8)).tools.isEmpty)
    }

    @Test(arguments: Guide.allCases) func aLessonIsNewOnlyOnce(guide: Guide) throws {
        var progress = GameCore.Progress()
        let answers = [progress.learn(guide), progress.learn(guide)]
        #expect(answers == [true, false])
        #expect(progress.seenGuides == [guide], "and the others are still to come")
        var saved = try JSONDecoder().decode(GameCore.Progress.self, from: JSONEncoder().encode(progress))
        let isNewAgain = saved.learn(guide)
        #expect(!isNewAgain)
        // The last build saved no lessons.
        #expect(try JSONDecoder().decode(GameCore.Progress.self, from: Data(#"{"version":2}"#.utf8)).seenGuides.isEmpty)
    }

    @Test func finishingALevelOpensTheNext() {
        var progress = Saved()
        #expect(progress.isUnlocked(level: 1) && !progress.isUnlocked(level: 2))
        progress.finish(win(1))
        #expect(progress.isUnlocked(level: 2) && !progress.isUnlocked(level: 3))
        #expect(progress.nextLevel == 2)
    }

    @Test func onlyABetterRunReplacesTheBest() {
        var progress = Saved()
        check(progress.finish(win(1, score: 500)).isBest)
        check(!progress.finish(win(1, time: 5, score: 400)).isBest)
        check(progress.finish(win(1, time: 19, score: 500)).isBest)
        check(progress.finish(win(1, time: 60, score: 900)).isBest)
        #expect(progress.best[1]?.score == 900)
        #expect(progress.best[1]?.knife == .thep)
        #expect(progress.best[1]?.cookLevel != nil)
    }

    @Test func aLossIsCountedAndOpensNothing() {
        var progress = Saved()
        var loss = win(1)
        loss.isWon = false
        for run in 1...3 {
            loss.run = UInt64(run)
            let reward = progress.finish(loss)
            #expect(reward.xp > 0, "a lost try still teaches a little")
        }
        #expect(progress.losses[1] == 3)
        #expect(progress.tally.worstLosingStreak == 3)
        #expect(!progress.isUnlocked(level: 2))
        progress.finish(win(1))
        #expect(progress.losses[1] == nil && progress.tally.losingStreak == 0 && progress.tally.worstLosingStreak == 3)
    }

    /// The app may be killed after saving and try to book the same run again.
    @Test func oneRunPaysOnce() throws {
        var progress = Saved()
        progress.finish(win(1, run: 42))
        let paid = progress
        progress.finish(win(1, run: 42))
        #expect(progress == paid)
        var again = try load(try text(progress))
        #expect(again == progress)
        again.finish(win(1, run: 42))
        #expect(again == progress)
    }

    @Test func hardModeKeepsItsOwnRecords() {
        var progress = Saved()
        var hard = win(3, score: 9000)
        hard.isHard = true
        progress.finish(hard)
        #expect(progress.hard[3]?.score == 9000)
        #expect(progress.best[3] == nil && progress.stars[3] == nil)
    }

    @Test func playingAgainTeachesLess() {
        var progress = Saved()
        let first = progress.finish(win(5))
        let second = progress.finish(win(5))
        #expect(second.xp < first.xp / 2 && second.scales < first.scales)
    }

    @Test func starsNeedAWinFewMissesAndPoints() {
        let level = Level.all[3]
        #expect(level.stars(score: 0, isServed: false) == [true, false, false])
        #expect(level.stars(score: level.scoreGoal - 1, isServed: true) == [true, true, false])
        #expect(level.stars(score: level.scoreGoal, isServed: false) == [true, false, true])
        var progress = Saved()
        progress.finish(win(4, misses: 0, score: level.scoreGoal, isServed: true))
        progress.finish(win(4, misses: 99, score: 0))
        #expect(progress.stars[4] == 3, "a level keeps its most stars")
    }

    /// Three stars must be hard but not luck.
    @Test(arguments: 1...20) func threeStarsArePossibleOnEveryLevel(id: Int) {
        let level = Level.all[id - 1]
        func full(_ skill: AutoPlayer.Skill) -> Int {
            (0..<60).map { play(level, seed: $0, skill) }.count {
                $0.isWon && $0.isServed && $0.score >= level.scoreGoal
            }
        }
        #expect(full(.expert) >= 15, "level \(id)")
        #expect(full(.average) <= 40, "level \(id)")
    }

    // MARK: Old and broken files

    @Test func build1KeepsLevelsStarsAndKnives() throws {
        let progress = try load(
            #"{"best":{"1":{"time":2,"misses":1},"2":{"time":5,"misses":3},"3":{"time":4.5,"misses":2},"4":{"time":9,"misses":9}},"stars":{"1":3,"2":1,"3":2},"knife":"tre","soundOn":false}"#)
        #expect(Set(progress.best.keys) == [1, 2, 5, 6])
        #expect(progress.best.values.allSatisfy { $0.isOld })
        #expect(progress.stars == [1: 3, 2: 1, 5: 2, 6: 1])
        #expect(progress.knife == .tre)
        #expect(!progress.soundOn && progress.musicOn)
        // Everything up to the next level is open, the new ones in between too.
        let open = (1...20).filter { progress.isUnlocked(level: $0) }
        #expect(open == Array(1...7))
        #expect(progress.nextLevel == 3)
        #expect(progress.cook.level > 1 && progress.cook.scales == 48)
        // A conversion happens once.
        let again = try load(try text(progress))
        #expect(again == progress)
    }

    @Test func aFinishedBuild1StaysFinished() throws {
        let best = (1...10).map { #""\#($0)":{"time":5,"misses":2}"# }.joined(separator: ",")
        var progress = try load(#"{"best":{\#(best)},"knife":"vang"}"#)
        #expect(progress.hasFinishedGame)
        #expect(progress.knife == .vang)
        // The old time was for one fish. Any new win replaces it.
        let reward = progress.finish(win(20, time: 80, score: 100))
        #expect(reward.isBest)
        #expect(progress.best[20]?.time == 80 && progress.best[20]?.isOld == false)
    }

    @Test func savedProgressComesBack() throws {
        var progress = Saved()
        for level in 1...12 { progress.finish(win(level, score: 1000 * level)) }
        progress.train(.quick)
        progress.upgrade(.thep)
        progress.choose(.tre)
        progress.sass = .unbearable
        progress.voicesOn = false
        let back = try load(try text(progress))
        #expect(back == progress)
    }

    @Test func brokenPartsDoNotCostTheRest() throws {
        let progress = try load(
            #"{"version":2,"best":{"1":{"time":-4,"misses":2},"2":{"time":6,"misses":-1},"3":{"time":6,"misses":1,"score":7},"4":"x","77":{"time":1,"misses":1}},"knife":"laser","musicOn":false,"coins":7,"dishes":["ro-hot","nope"],"cook":{"xp":-5,"scales":-9,"upgrades":{"thep":99,"laser":2},"skills":{"quick":3}}}"#)
        #expect(Array(progress.best.keys) == [3])
        #expect(progress.knife == .thep && !progress.musicOn)
        #expect(progress.dishes == ["ro-hot"])
        #expect(progress.cook.xp == 0 && progress.cook.scales == 0)
        #expect(progress.cook.upgrades(of: .thep) == KnifeStyle.mostUpgrades)
        #expect(progress.cook.skills.isEmpty, "no points, no ranks")
    }

    @Test func aFileCutAnywhereNeverCrashes() throws {
        var progress = Saved()
        for level in 1...10 { progress.finish(win(level)) }
        let text = try text(progress)
        for length in stride(from: 0, to: text.count, by: 9) {
            let cut = try load(String(text.prefix(length)))
            #expect(cut == Saved())
        }
        let broken = try load("not json")
        #expect(broken == Saved())
    }

    @Test func theFishBookFillsWithTheLevels() {
        var progress = Saved()
        #expect(FishKind.allCases.filter { progress.hasCaught($0) }.isEmpty)
        progress.finish(win(5))
        #expect(FishKind.allCases.filter { progress.hasCaught($0) } == [.loc])
        for level in 1...20 { progress.finish(win(level)) }
        #expect(FishKind.allCases.filter { progress.hasCaught($0) } == FishKind.allCases)
    }
}

@Suite struct CookTests {
    @Test func theCurveGoesUpToThirty() {
        #expect(Cook.xp(for: 1) == 0)
        for level in 1..<Cook.mostLevel { #expect(Cook.xp(for: level + 1) > Cook.xp(for: level)) }
        var cook = Cook()
        cook.learn(10_000_000)
        #expect(cook.level == Cook.mostLevel && cook.towardsNext == 1)
        #expect(cook.pointsLeft == 29)
    }

    /// A player who plays through once, losing as often as the simulated one.
    @Test func aboutLevelTwentyAfterTheLastLevel() {
        var progress = Saved()
        var run: UInt64 = 0
        for level in Level.all {
            var tries = 0
            while progress.best[level.id] == nil, tries < 60 {
                run += 1
                tries += 1
                var game = Game(level: level, seed: run, kit: progress.kit, losses: progress.losses[level.id] ?? 0)
                var player = AutoPlayer(seed: run &+ 5, skill: .average)
                while !game.isOver, game.elapsed < 240 {
                    player.act(on: &game)
                    _ = game.step(tick)
                }
                progress.finish(Outcome(game, run: run))
            }
        }
        print("PACE cook level \(progress.cook.level), \(progress.cook.scales) scales, \(progress.tally.tries) tries, \(progress.dishes.count) dishes")
        #expect((16...24).contains(progress.cook.level))
        #expect((250...900).contains(progress.cook.scales))
    }

    @Test func upgradesCostScalesAndNeverMoreThanThere() {
        var cook = Cook()
        cook.earn(29)
        check(!cook.upgrade(.thep))
        #expect(cook.scales == 29)
        cook.earn(1)
        check(cook.upgrade(.thep))
        #expect(cook.scales == 0 && cook.upgrades(of: .thep) == 1)
        check(!cook.upgrade(.thep))
        #expect(cook.upgrades(of: .thep) == 1)
        cook.earn(100_000)
        while cook.upgrade(.thep) {}
        #expect(cook.upgrades(of: .thep) == 5 && cook.price(of: .thep) == nil)
        check(!cook.upgrade(.vang), "not open yet")
    }

    @Test func randomShoppingKeepsTheBooksRight() {
        var rng = SeededRandom(seed: 3)
        for _ in 0..<200 {
            var cook = Cook()
            var income = 0
            var spent = 0
            for _ in 0..<120 {
                let amount = Int.random(in: -20...60, using: &rng)
                cook.earn(amount)
                income += max(0, amount)
                cook.learn(.random(in: 0...150, using: &rng))
                let knife = KnifeStyle.allCases.randomElement(using: &rng)!
                let price = cook.price(of: knife) ?? 0
                if cook.upgrade(knife) { spent += price }
                cook.train(Skill.allCases.randomElement(using: &rng)!)
                if rng.chance(0.05) { cook.forgetSkills() }
            }
            #expect(cook.scales == income - spent && cook.scales >= 0)
            #expect(cook.pointsLeft >= 0 && cook.skills.values.allSatisfy { $0 <= 3 })
        }
    }

    @Test func forgettingSkillsGivesEveryPointBack() {
        var cook = Cook()
        cook.learn(Cook.xp(for: 6))
        for _ in 0..<9 { cook.train(.focus) }
        #expect(cook.rank(.focus) == 3 && cook.pointsLeft == 2)
        cook.forgetSkills()
        #expect(cook.pointsLeft == 5 && cook.kit(with: .thep) == KnifeStyle.thep.kit(upgrades: 0))
    }

    static func full(_ knife: KnifeStyle) -> Kit {
        var kit = knife.kit(upgrades: 5)
        for skill in Skill.allCases { skill.apply(3, to: &kit) }
        return kit
    }

    /// Everything maxed is a help, not a new game.
    @Test(arguments: KnifeStyle.allCases) func gainsStaySmall(knife: KnifeStyle) {
        let start = knife.kit(upgrades: 0)
        let full = Self.full(knife)
        #expect(full.fallTime >= start.fallTime * 0.8 && full.fallTime >= 0.06)
        #expect(full.recoverTime >= start.recoverTime * 0.75)
        #expect(full.aim <= start.aim + 0.2 && full.perfect <= 0.16 && full.extraChops <= 3 && full.bonus <= 0.13)
        #expect(knife.kit(upgrades: 99) == knife.kit(upgrades: 5))
    }

    /// The report asked for: starting, half and full knives on late levels.
    @Test(arguments: [14, 17, 20]) func betterKnivesHelpALittle(id: Int) {
        let level = Level.all[id - 1]
        for knife in KnifeStyle.allCases {
            let kits = [knife.kit(upgrades: 0), knife.kit(upgrades: 3), Self.full(knife)]
            let clear = kits.map { kit in (0..<150).map { play(level, seed: $0, .average, kit: kit) }.clear }
            print("KNIFE \(knife.rawValue) level \(id): \(clear.map { "\(Int($0 * 100))%" }.joined(separator: " > "))")
            #expect(clear[2] > clear[0])
            #expect(clear[0] > 0.04, "the first version of each knife is enough")
            #expect(clear[2] < 0.95, "skill still matters")
        }
    }
}
