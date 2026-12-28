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
    /// Stops the game a moment after this happened: "parry", "beaten", "slices",
    /// "taunt", "dodge", "foods".
    var freeze: String?
    /// The lessons come also while the simulated player plays.
    var guides = true
    /// Where the search for a game that shows it starts.
    var seed: UInt64 = 1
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

    /// Lays the game out in a window of this size, and later in the next one.
    var sizes: [Vec] = []
    /// Seconds between two sizes.
    var sizeWait = 6.0
    /// A fold "across" the screen or "down" its middle.
    var fold: String?

    /// Only a clumsy player chops into the little knife.
    var isClumsy: Bool { freeze == "parry" }

    /// Whether this is what the picture should show.
    func wants(_ event: GameEvent, in game: Game) -> Bool {
        switch (freeze, event) {
        // Not while the first hint still covers the board.
        case ("dodge", .dodged(let id, _)): game.elapsed > 3.5 && isFlying(id, in: game)
        case ("foods", .toppingCame): game.elapsed > 3 && game.toppings.count >= 3 && game.chops <= 18 && game.pieces.count < 5 && game.fish.contains { !$0.isCut && $0.position.x > 100 }
        case ("slices", .pieceGone(let piece, let parts)): parts.count > 1 && isNeat(piece, in: game)
        case ("taunt", .teased(let id, let cause, _, _)):
            game.elapsed > 3 && game.feasts.isEmpty && !game.isOver && (isHard || isLaughing(id, cause, in: game))
        case ("parry", .parried(_, let place)): (110...260).contains(place.y)
        case ("beaten", .trickBeaten): true
        case ("parry", _), ("beaten", _), ("dodge", _), ("foods", _), ("slices", _), ("taunt", _): false
        default: true
        }
    }

    /// It got away high through the air, in the middle of the board.
    private func isFlying(_ id: Int, in game: Game) -> Bool {
        guard let fish = game.fish.first(where: { $0.id == id }), case .dodging(let plan, _, _) = fish.phase else { return false }
        return plan.first.height >= 40 && (250...750).contains(fish.position.x) && (100...260).contains(fish.position.y)
    }

    /// The blade went into the wood beside the fish.
    private func isLaughing(_ id: Int, _ cause: TauntCause, in game: Game) -> Bool {
        guard let fish = game.fish.first(where: { $0.id == id }), !fish.isCut, [.near, .miss, .streak].contains(cause) else { return false }
        return game.pieces.isEmpty && game.chops <= 9 && (250...750).contains(fish.position.x) && fish.position.y < 260
            && (80...330).contains(abs(game.knife.position.x - fish.position.x))
    }

    /// Five slices or more of a fish that lies straight in the middle.
    private func isNeat(_ piece: Piece, in game: Game) -> Bool {
        guard game.elapsed > 3, let fish = game.fish.first(where: { $0.id == piece.stuff.fish }) else { return false }
        return game.pieces.count { $0.stuff.fish == fish.id } >= 5 && abs(fish.angle) < 0.3
            && abs(fish.position.x - Board.width / 2) < 200 && abs(fish.position.y - 200) < 70
    }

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
            options.sizes = (defaults.string(forKey: "demoSizes") ?? "").split(separator: ",").compactMap {
                let sides = $0.split(separator: "x").compactMap { Double($0) }
                return sides.count == 2 ? Vec(sides[0], sides[1]) : nil
            }
            let wait = defaults.double(forKey: "demoSizeWait")
            options.sizeWait = wait > 0 ? wait : 6
            options.freeze = defaults.string(forKey: "demoFreeze")
            options.seed = UInt64(max(1, defaults.integer(forKey: "demoSeed")))
            options.fold = defaults.string(forKey: "demoFold")
            options.isHard = arguments.contains("--demo-hard")
            options.loses = arguments.contains("--demo-lose")
            options.autoPlay = options.loses || arguments.contains("--demo-auto")
            options.guides = !options.autoPlay || arguments.contains("--demo-guides")
            options.hidesResult = arguments.contains("--demo-hide-result")
            options.measures = arguments.contains("--demo-measure")
            options.fresh = arguments.contains("--demo-fresh")
        #endif
        return options
    }()
}
