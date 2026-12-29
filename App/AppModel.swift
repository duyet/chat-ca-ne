import Foundation
import GameCore
import Observation

/// What a game screen plays.
struct Play: Hashable {
    var level = 1
    var isHard = false
    /// The practice board for one technique, in place of a level.
    var practice: Technique?
}

/// The saved progress, and what plays sounds and haptics.
@MainActor @Observable
final class AppModel {
    enum Screen: Equatable {
        case menu, levels, settings
        case kitchen(KitchenTab)
        case game(Play)
        /// What waits in the level, and what to take along.
        case prep(Play)
    }

    /// The app name, from Config/App.xcconfig.
    static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? ""

    private(set) var screen = Screen.menu
    private(set) var progress: GameCore.Progress
    private(set) var saveFailed = false
    /// Secrets found just now, shown one after the other.
    private(set) var finds: [Secret] = []
    @ObservationIgnored let feedback = Feedback()
    @ObservationIgnored private let store: ProgressStore
    @ObservationIgnored private var deck = TauntDeck(counts: Strings.shared.tauntCounts(), seed: .random(in: 0...UInt64.max))

    init() {
        let options = LaunchOptions.current
        store = ProgressStore(file: URL.applicationSupportDirectory.appending(path: "progress.json"))
        progress = options.fresh || options.levelsDone > 0 ? GameCore.Progress() : store.load()
        for level in 0..<options.levelsDone {
            var outcome = Outcome(
                run: UInt64(level + 1), level: level + 1,
                record: Record(time: 9.4 + Double(level) * 1.7, misses: 2 + level % 4, score: 400 + level * 210))
            outcome.isWon = true
            progress.finish(outcome)
        }
        for secret in Secret.allCases.prefix(options.secrets) { progress.discover(secret) }
        for _ in 0..<options.upgrades { progress.upgrade(progress.knife) }
        for loss in 0..<options.losses {
            progress.finish(Outcome(run: UInt64(1000 + loss), level: options.level ?? 1, record: Record(time: 9, misses: 12)))
        }
        if let level = options.level { screen = .game(Play(level: level, isHard: options.isHard)) }
        if let practice = options.practice { screen = .game(Play(practice: practice)) }
        applySettings()
        playMusic()
        Art.preload()
        feedback.prepare()
    }

    /// Changes the progress and saves it at once. The change works on a copy,
    /// because it may read the progress too, and Swift stops the app for that.
    func update(_ change: (inout GameCore.Progress) -> Void) {
        var changed = progress
        change(&changed)
        progress = changed
        applySettings()
        do {
            try store.save(progress)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }

    func go(to screen: Screen) {
        feedback.play(.tap)
        self.screen = screen
        playMusic()
    }

    /// Won just now. The next level begins with a look into the bag.
    @ObservationIgnored var newTool: Tool?

    /// The packing page was there since the app started.
    @ObservationIgnored var hasPacked = false

    /// At once, with the knife and the tools of the last time. Only the first
    /// tools and a new one are worth a stop.
    func start(_ play: Play) {
        let isFirst = !hasPacked && !progress.seenGuides.contains(.tools) && !progress.tools.isEmpty
        go(to: !play.isHard && (isFirst || newTool != nil) ? .prep(play) : .game(play))
    }

    /// Until level 2 is won there is only one thing to do: play.
    var isBeginner: Bool { progress.levelsDone < 2 }

    /// Where a player goes who leaves a game.
    func leave(_ play: Play) { go(to: play.practice != nil ? .kitchen(.practice) : isBeginner ? .menu : .levels) }

    var hasTools: Bool { Tool.allCases.contains(where: progress.owns) }

    /// A skill or a better knife waits in the kitchen.
    var hasNews: Bool {
        Skill.allCases.contains(where: progress.cook.canTrain) || KnifeStyle.allCases.contains(where: progress.cook.canUpgrade)
    }

    /// What the cook takes along. Hard mode and the practice board know no help.
    func tools(for play: Play) -> [Tool] {
        guard !play.isHard, play.practice == nil else { return [] }
        let demo = LaunchOptions.current.tools
        return demo.isEmpty ? progress.tools : demo
    }

    /// Each place has its own tune. The menu shares the river's.
    private func playMusic() {
        switch screen {
        case .game(let play) where play.practice == nil, .prep(let play): feedback.playMusic(Level.find(play.level)?.setting ?? .river)
        default: feedback.playMusic(.river)
        }
    }

    // MARK: Secrets

    func discover(_ secret: Secret) {
        guard !progress.hasFound(secret) else { return }
        var new: [Secret] = []
        update { new = $0.discover(secret) }
        celebrate(new)
    }

    /// Shows what was found, over any screen, without stopping anything.
    func celebrate(_ new: [Secret]) {
        guard !new.isEmpty else { return }
        let isBusy = !finds.isEmpty
        finds += new
        guard !isBusy else { return }
        Task {
            while !finds.isEmpty {
                feedback.play(.secret)
                try? await Task.sleep(for: .seconds(2.8))
                finds.removeFirst()
            }
        }
    }

    private func applySettings() {
        feedback.soundOn = progress.soundOn
        feedback.musicOn = progress.musicOn
        feedback.hapticsOn = progress.hapticsOn
        feedback.voicesOn = progress.voicesOn
    }

    // MARK: Words

    func choose(_ language: Language) {
        Strings.shared.choose(language)
        deck = TauntDeck(counts: Strings.shared.tauntCounts(), seed: .random(in: 0...UInt64.max))
    }

    /// Before each game, so no line comes twice in it.
    func shuffleTaunts() { deck.shuffle() }

    /// A new line for this fish, or nil when it has said them all.
    func taunt(_ kind: FishKind, _ cause: TauntCause, number: Int, isLate: Bool) -> String? {
        guard let key = deck.deal(kind, cause, sass: progress.sass, isLate: isLate) else { return nil }
        return cause.hasNumber ? tr(key, number) : tr(key)
    }
}
