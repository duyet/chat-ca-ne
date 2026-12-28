import Testing

@testable import GameCore

/// How hard the levels are, measured with simulated people. The numbers are
/// printed, so a change of the rules shows up in the log.
@Suite struct BalanceTests {
    static let ids = Array(1...20)

    private func runs(_ id: Int, _ skill: AutoPlayer.Skill, count: Int = 60, hard: Bool = false, kit: Kit = Kit(), assisted: Bool = false) -> [Run] {
        (0..<count).map { play(Level.all[id - 1], seed: $0, skill, kit: kit, hard: hard, assisted: assisted) }
    }

    @Test(arguments: ids) func anExpertClearsEveryLevel(id: Int) {
        let runs = runs(id, .expert)
        #expect(runs.clear >= 0.6, "level \(id): \(runs.clear)")
        // Seconds, not a blink.
        #expect(runs.middle(\.time) > 2)
    }

    @Test(arguments: 1...3) func aBeginnerClearsTheFirstLevels(id: Int) {
        let runs = runs(id, .beginner)
        #expect(runs.clear >= 0.9, "level \(id): \(runs.clear)")
    }

    /// An average player wins early levels at once, and loses the late ones
    /// several times before winning.
    @Test(arguments: ids) func anAveragePlayerNeedsMoreTriesLater(id: Int) {
        let runs = runs(id, .average, count: 200)
        let tries = 1 / max(runs.clear, 0.001)
        let wins = runs.filter(\.isWon)
        print(
            "BALANCE level \(id): tries \((tries * 10).rounded() / 10), won in \(Int(wins.middle(\.time))) s with \(Int(wins.middle { Double($0.misses) })) misses")
        switch id {
        case ...3: #expect(tries <= 1.1)
        case ...8: #expect(tries <= 2.2)
        case ...13: #expect((1.2...5).contains(tries))
        default: #expect((4.5...13).contains(tries), "level \(id): \(tries) tries")
        }
        if id >= 10 { #expect(wins.middle(\.time) >= 12) }
    }

    @Test(arguments: [15, 18, 20]) func theHelpAfterManyLossesHelps(id: Int) {
        #expect(runs(id, .average, count: 120, assisted: true).clear > runs(id, .average, count: 120).clear + 0.25)
    }

    @Test(arguments: ids) func hardModeIsHarderAndAnExpertCanWinIt(id: Int) {
        let expert = runs(id, .expert, count: 120, hard: true).clear
        let average = runs(id, .average, count: 120, hard: true).clear
        print("HARD level \(id): expert \(Int(expert * 100))%, average \(Int(average * 100))%")
        #expect(expert >= 0.15)
        #expect(average < expert || id <= 2)
    }

    /// One good trick is not enough: a player who mixes them does clearly better.
    @Test(arguments: 14...20) func oneTechniqueAloneIsWorse(id: Int) {
        let mixed = runs(id, .expert).middle { Double($0.score) }
        for technique in Technique.allCases {
            let single = runs(id, .only(technique)).middle { Double($0.score) }
            #expect(single < mixed * 0.88, "level \(id), only \(technique): \(single) of \(mixed)")
        }
    }

    // MARK: Hammering

    private static let periods = [0.2, 0.28, 0.4, 0.5, 0.6, 0.7, 0.8]
    private static let strongest: Kit = {
        var kit = Kit()
        kit.fallTime = 0.07
        kit.recoverTime = 0.14
        kit.aim = 1.2
        kit.perfect = 0.14
        kit.breaks = true
        return kit
    }()

    /// Tapping one spot without looking never wins.
    @Test(arguments: ids, periods) func hammeringOneSpotNeverWins(id: Int, period: Double) {
        let level = Level.all[id - 1]
        for spot in [Vec(500, 210), Vec(250, 210), Vec(750, 290), Vec(500, 330)] {
            for kit in [Kit(), Self.strongest] {
                let clear = (0..<12).map { mash(level, seed: $0, period: period, at: spot, kit: kit) }.clear
                #expect(clear <= 0.09, "level \(id), every \(period) s at \(spot): \(clear)")
            }
        }
    }

    /// Tapping everywhere may win the two levels that teach, after a long while.
    @Test(arguments: ids, periods) func hammeringEverywhereAlmostNeverWins(id: Int, period: Double) {
        for kit in [Kit(), Self.strongest] {
            let runs = (0..<30).map { mash(Level.all[id - 1], seed: $0, period: period, at: nil, kit: kit) }
            if id <= 2 {
                #expect(runs.filter(\.isWon).middle(\.time) > 15 || runs.clear < 0.1)
            } else {
                #expect(runs.clear <= 0.04, "level \(id), every \(period) s: \(runs.clear)")
            }
        }
    }
}
