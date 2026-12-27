import Foundation
import GameCore
import Observation

/// The saved progress, and what plays sounds and haptics.
@MainActor @Observable
final class AppModel {
    enum Screen: Equatable {
        case menu, levels, knives, book, settings
        case game(Int)
    }

    /// The app name, from Config/App.xcconfig.
    static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? ""

    private(set) var screen = Screen.menu
    private(set) var progress: GameCore.Progress
    private(set) var saveFailed = false
    @ObservationIgnored let feedback = Feedback()
    @ObservationIgnored private let store: ProgressStore

    init() {
        let options = LaunchOptions.current
        store = ProgressStore(file: URL.applicationSupportDirectory.appending(path: "progress.json"))
        progress = options.fresh || options.levelsDone > 0 ? GameCore.Progress() : store.load()
        for level in 0..<options.levelsDone {
            progress.finish(level: level + 1, Record(time: 6.4 + Double(level) * 1.7, misses: 3 + level % 4))
        }
        if let level = options.level { screen = .game(level) }
        applySettings()
        playMusic()
        Art.preload()
    }

    /// Changes the progress and saves it at once.
    func update(_ change: (inout GameCore.Progress) -> Void) {
        change(&progress)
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

    /// Each place has its own tune. The menu shares the river's.
    private func playMusic() {
        if case .game(let number) = screen {
            feedback.playMusic(Level.all[number - 1].setting)
        } else {
            feedback.playMusic(.river)
        }
    }

    private func applySettings() {
        feedback.soundOn = progress.soundOn
        feedback.musicOn = progress.musicOn
        feedback.hapticsOn = progress.hapticsOn
    }
}
