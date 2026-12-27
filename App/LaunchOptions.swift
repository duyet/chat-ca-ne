import Foundation

/// Launch arguments for the UI tests. A release build ignores them.
struct LaunchOptions {
    /// Opens this level at once.
    var level: Int?
    /// The simulated player from GameCore plays.
    var autoPlay = false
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

    static let current: LaunchOptions = {
        var options = LaunchOptions()
        #if DEBUG
            let defaults = UserDefaults.standard
            let arguments = ProcessInfo.processInfo.arguments
            let level = defaults.integer(forKey: "demoLevel")
            options.level = level > 0 ? level : nil
            let scale = defaults.double(forKey: "demoTimeScale")
            options.timeScale = scale > 0 ? scale : 1
            options.levelsDone = defaults.integer(forKey: "demoLevelsDone")
            options.autoPlay = arguments.contains("--demo-auto")
            options.hidesResult = arguments.contains("--demo-hide-result")
            options.measures = arguments.contains("--demo-measure")
            options.fresh = arguments.contains("--demo-fresh")
        #endif
        return options
    }()
}
