import Foundation
import GameCore

/// Launch arguments for the UI tests. A release build ignores them.
struct LaunchOptions {
    /// Opens this level at once.
    var level: Int?
    var isHard = false
    /// Opens the practice board for this technique.
    var practice: Technique?
    /// The simulated player from GameCore plays, and wins or loses.
    var autoPlay = false
    var loses = false
    /// Slows the game down so a screenshot can catch a moment.
    var timeScale = 1.0
    /// Leaves the cut fish on screen without the result card.
    var hidesResult = false
    /// Measures frame times and memory.
    var measures = false
    /// Starts without saved progress.
    var fresh = false
    /// Starts with this many levels finished, not saved.
    var levelsDone = 0
    /// Starts with this many upgrades of the knife, as far as the scales go.
    var upgrades = 0
    /// Plays with this knife, owned or not.
    var knife: KnifeStyle?
    /// Starts with this many cuts on the board.
    var chops = 0
    /// Starts with this many secrets found.
    var secrets = 0
    /// Starts with this many losses in a row on the opened level.
    var losses = 0

    static let current: LaunchOptions = {
        var options = LaunchOptions()
        #if DEBUG
            let defaults = UserDefaults.standard
            let arguments = ProcessInfo.processInfo.arguments
            let level = defaults.integer(forKey: "demoLevel")
            options.level = level > 0 ? level : nil
            options.practice = defaults.string(forKey: "demoPractice").flatMap(Technique.init)
            let scale = defaults.double(forKey: "demoTimeScale")
            options.timeScale = scale > 0 ? scale : 1
            options.levelsDone = defaults.integer(forKey: "demoLevelsDone")
            options.upgrades = defaults.integer(forKey: "demoUpgrades")
            options.secrets = defaults.integer(forKey: "demoSecrets")
            options.knife = defaults.string(forKey: "demoKnife").flatMap(KnifeStyle.init)
            options.chops = defaults.integer(forKey: "demoChops")
            options.losses = defaults.integer(forKey: "demoLosses")
            options.isHard = arguments.contains("--demo-hard")
            options.loses = arguments.contains("--demo-lose")
            options.autoPlay = options.loses || arguments.contains("--demo-auto")
            options.hidesResult = arguments.contains("--demo-hide-result")
            options.measures = arguments.contains("--demo-measure")
            options.fresh = arguments.contains("--demo-fresh")
        #endif
        return options
    }()
}
