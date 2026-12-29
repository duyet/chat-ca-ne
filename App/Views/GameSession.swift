import GameCore
import Observation
import SwiftUI

/// One try at a level: the scene, the numbers above it and what covers them.
@MainActor @Observable
final class GameSession {
    enum Stage: Equatable {
        case playing, paused
        /// The window changed. Nothing moves until the player can go on.
        case waiting(Wait)
        /// It is over and the card is about to come.
        case finishing
        case won(Record, Reward)
        case lost(Loss)
    }

    struct Call: Equatable {
        var text: String
        var icon: String
        var isGood = true
    }

    enum Wait: Equatable {
        /// Seconds before the game goes on.
        case count(Int)
        /// The board would be too small to play fairly.
        case noRoom
    }

    struct Loss: Equatable {
        /// Hits that were still needed.
        var missing: Int
        var kind: FishKind
        /// Where the winner dances. The card stays off it.
        var isFishLeft: Bool
        var line: String?
        /// Many losses in a row: offers quiet help.
        var offer: String?
    }

    let play: Play
    let level: Level
    let scene: GameScene
    let isAssisted: Bool
    /// What the cook took along, in the order of the buttons.
    let tools: [Tool]
    private(set) var toolsLeft: [Tool: Int] = [:]
    /// The tool in the hand. The next touch of the board puts it there.
    private(set) var armed: Tool? {
        didSet { scene.armed = armed }
    }
    private(set) var stage = Stage.playing
    /// Tenths of a second, so the clock redraws ten times a second and no more.
    private(set) var tenths = 0
    private(set) var misses = 0
    private(set) var chopsLeft: Int?
    /// How often the technique of the practice board worked.
    private(set) var practised = 0
    private(set) var showsHint = true
    /// What this level wants to teach, or a lesson.
    private(set) var hint: String
    /// The lesson in the place of the hint, so there is only one at a time.
    private(set) var guide: Guide?
    /// The lesson is over the lower edge, because its fish is near the upper one.
    private(set) var isHintLow = false
    /// The words over the board about what just happened.
    private(set) var call: Call?
    /// The call is over the lower edge, because a fish is sliced near the upper one.
    private(set) var isCallLow = false
    /// How far the customer's order is.
    private(set) var order: Order.State
    private(set) var measured: String?
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let losses: Int
    @ObservationIgnored private let teaches: Bool
    @ObservationIgnored private let levelHint: String
    @ObservationIgnored private var hintTask: Task<Void, Never>?
    @ObservationIgnored private var callTask: Task<Void, Never>?
    @ObservationIgnored private var countTask: Task<Void, Never>?
    @ObservationIgnored private var isFair = true
    @ObservationIgnored private var introduced: Set<ToppingKind> = []
    @ObservationIgnored private var lastWords: String?
    @ObservationIgnored private var wasTired = false
    @ObservationIgnored private var lastSaid = -9.0
    /// What a fish wants to say once the other words are gone, and since when.
    @ObservationIgnored private var waiting: (fish: Int, cause: TauntCause, number: Int, since: Double)?

    init(_ play: Play, model: AppModel, calm: Bool, isAssisted: Bool = false) {
        self.play = play
        self.model = model
        self.isAssisted = isAssisted
        tools = model.tools(for: play)
        let found = play.practice.map(Level.practice) ?? Level.find(play.level) ?? Level.all[0]
        level = LaunchOptions.current.trick.map(found.only) ?? found
        losses = play.practice == nil ? model.progress.losses[play.level] ?? 0 : 0
        var setup = GameScene.Setup(level: level)
        setup.knife = model.progress.knife
        setup.upgrades = model.progress.cook.upgrades(of: model.progress.knife)
        setup.kit = model.progress.kit
        setup.isHard = play.isHard
        setup.isAssisted = isAssisted
        setup.losses = losses
        setup.lastTrick = model.progress.lastTrick
        setup.seenTricks = model.progress.seenTricks
        setup.tools = tools
        if play.practice == nil { setup.guest = model.progress.guest(at: level, isHard: play.isHard) }
        teaches = play.practice == nil && LaunchOptions.current.guides
        setup.isFirstFeast = teaches && !model.progress.seenGuides.contains(.feast)
        setup.calm = calm
        #if DEBUG
            if let knife = LaunchOptions.current.knife { setup.knife = knife }
            if LaunchOptions.current.autoPlay {
                let copy = setup
                setup.seed = AutoPlayer.demoSeed(
                    winning: !LaunchOptions.current.loses, isClumsy: LaunchOptions.current.isClumsy,
                    showing: { LaunchOptions.current.wants($0, in: $1) }
                ) { seed in
                    Game(
                        level: copy.level, seed: seed, kit: copy.kit, hard: copy.isHard, assisted: copy.isAssisted,
                        losses: copy.losses, guest: copy.guest, lastTrick: copy.lastTrick, seenTricks: copy.seenTricks,
                        isFirstFeast: copy.isFirstFeast, tools: copy.tools)
                }
            }
        #endif
        scene = GameScene(setup)
        model.feedback.knife = setup.knife
        chopsLeft = scene.game.chopsLeft
        order = scene.game.orderState
        toolsLeft = scene.game.tools
        let lesson = setup.level.teaches
        levelHint = tr(lesson.map { "technique.\($0.rawValue).how" } ?? "level.\(setup.level.id).hint")
        hint = levelHint
        model.shuffleTaunts()
        let isNew = model.progress.best[play.level] == nil && !play.isHard
        // The hand shows how, until the level has been won once.
        scene.showsHand = play.practice != nil || (isNew && (play.level == 1 || (level.teaches != nil && losses != 1)))
        scene.hasHint = true
        // The first level that has nothing else to say.
        if teaches, level.teaches == nil, model.progress.levelsDone > 0, !model.progress.seenGuides.contains(.order) {
            guide = .order
            hint = tr("guide.order")
        } else if teaches, !tools.isEmpty, !model.progress.seenGuides.contains(.tools) {
            guide = .tools
            hint = tr("guide.tools")
        } else if teaches, isNew, losses == 0, let role = level.newRole {
            hint = tr("role.\(role.rawValue).about")
        }
        scene.onEvent = { [weak self] in self?.handle($0) }
        scene.onTick = { [weak self] in self?.tick($0) }
        scene.onFirstTouch = { [weak self] in self?.start() }
        scene.onCharged = { [weak self] in self?.model.feedback.play(.charged) }
        scene.onMeasured = { [weak self] in self?.measured = $0 }
    }

    /// Takes the tool in the hand, or puts it back.
    func arm(_ tool: Tool) {
        guard stage == .playing, toolsLeft[tool, default: 0] > 0 else { return }
        armed = armed == tool ? nil : tool
        model.feedback.play(.tap)
    }

    /// Late levels and hard mode have bolder fish.
    private var isLate: Bool { play.isHard || level.id >= 13 }

    func resume() {
        guard stage == .paused else { return }
        guard isFair else {
            stage = .waiting(.noRoom)
            return
        }
        stage = .playing
        scene.isRunning = true
        if scene.game.hasStarted, let fish = scene.game.fish.first(where: { !$0.isCut }) { say(fish.id, .back, number: 0) }
    }

    func pause() {
        guard stage == .playing || isWaiting else { return }
        countTask?.cancel()
        stage = .paused
        scene.isRunning = false
    }

    private var isWaiting: Bool { if case .waiting = stage { true } else { false } }

    /// The window has a new size, or a fold moved in it. The game stands still
    /// and keeps everything as it is, also a blade on its way down.
    func windowChanged(_ edges: Edges, isFair: Bool) {
        scene.edges = edges
        self.isFair = isFair
        guard stage == .playing || isWaiting else { return }
        countTask?.cancel()
        // Also lets go of a finger that was down.
        scene.isRunning = false
        guard isFair else {
            stage = .waiting(.noRoom)
            return
        }
        guard scene.game.hasStarted else {
            stage = .playing
            scene.isRunning = true
            return
        }
        stage = .waiting(.count(3))
        countTask = Task {
            for left in [3, 2, 1] {
                stage = .waiting(.count(left))
                model.feedback.play(.tap)
                try? await Task.sleep(for: .seconds(0.6 / LaunchOptions.current.timeScale))
                guard !Task.isCancelled else { return }
            }
            stage = .playing
            scene.isRunning = true
        }
    }

    private func start() {
        if let guide, guide == .order || guide == .tools { model.update { _ = $0.learn(guide) } }
        hideHint(after: level.teaches == nil && guide == nil ? 1.2 : 2.6)
        guard losses > 0, let fish = scene.game.fish.first else { return }
        say(fish.id, .retry, number: losses + 1)
    }

    private func tick(_ game: Game) {
        let now = Int(game.elapsed * 10)
        if now != tenths { tenths = now }
        if game.misses != misses { misses = game.misses }
        if game.chopsLeft != chopsLeft { chopsLeft = game.chopsLeft }
        let state = game.orderState
        if state != order { order = state }
        if game.tools != toolsLeft { toolsLeft = game.tools }
        if teaches, !wasTired, game.knife.tiredness > 0.5, guide == nil {
            wasTired = true
            teach(.tired, about: nil)
        }
    }

    private func hideHint(after seconds: Double) {
        hintTask?.cancel()
        hintTask = Task {
            try? await Task.sleep(for: .seconds(seconds / LaunchOptions.current.timeScale))
            guard !Task.isCancelled else { return }
            showsHint = false
            guide = nil
            scene.teachesSlicing = false
            markWords()
            speakUp()
        }
    }

    /// Tells the scene which edge of the board is under words now.
    private func markWords() {
        let (hasCall, hasHint) = (call != nil && !showsHint, showsHint)
        scene.hasHint = (hasCall && !isCallLow) || (hasHint && !isHintLow)
        scene.hasLowHint = (hasCall && isCallLow) || (hasHint && isHintLow)
    }

    /// Says something once in the life of the player, and the game goes on.
    private func teach(_ new: Guide, about id: Int?) {
        guard mayTeach, !model.progress.seenGuides.contains(new) else { return }
        model.update { _ = $0.learn(new) }
        tell(new, tr("guide.\(new.rawValue)"), about: id)
    }

    /// How to beat a trick, the first time it comes.
    private func explain(_ trick: Trick, about id: Int) {
        if trick == .parry { return teach(.parry, about: id) }
        guard mayTeach, !model.progress.seenTricks.contains(trick) else { return }
        tell(.parry, tr("trick.\(trick.rawValue).how"), about: id)
    }

    /// The first words were there long enough to read once the first fish is caught.
    private var mayTeach: Bool { teaches && (guide == nil || guide == .order || guide == .tools) }

    private func tell(_ new: Guide, _ words: String, about id: Int?) {
        guide = new
        hint = words
        showsHint = true
        // With room for the slices, their bar and their number.
        isHintLow = scene.game.fish.contains { $0.id == id && $0.position.y > 200 }
        markWords()
        scene.teachesSlicing = new == .feast
        scene.hush()
        AccessibilityNotification.Announcement(hint).post()
        hideHint(after: 3.4)
    }

    // MARK: Events

    private func handle(_ event: GameEvent) {
        let feedback = model.feedback
        // Points and a parry have their own words.
        if call != nil, scene.hasWords(low: isCallLow) { dropCall() }
        switch event {
        case .chopStarted: feedback.play(.swing)
        case .dodged(_, let style): feedback.play(style.sound)
        case .touched: feedback.play(.hop, pitch: 1.3)
        case .landed: feedback.play(.dizzy)
        case .cornered: feedback.play(.boing)
        case .sneezed: feedback.play(.sneeze)
        case .missed: feedback.play(.chop, pitch: chopPitch)
        case .nearly: feedback.play(.near)
        case .scratched: feedback.play(.scratch)
        case .teased(let fish, let cause, _, let number): say(fish, cause, number: number)
        case .hit: feedback.play(.bossHit, pitch: chopPitch)
        case .cut: feedback.play(.cut, pitch: chopPitch)
        case .feastBegan(let id):
            teach(.feast, about: id)
            if level.id <= 6 || play.practice != nil { show(Call(text: tr("feast.go"), icon: "scissors")) }
        case .technique(let technique): praise(technique)
        case .scored(_, let combo, _): if combo > 1 { feedback.play(.combo, pitch: Float(1 + 0.12 * Double(min(combo, 8)))) }
        case .comboLost: feedback.play(.comboLost)
        case .bossPhase, .quake: feedback.play(.quake)
        case .charging: feedback.play(.charge)
        case .interrupted: feedback.play(.stopped)
        case .toppingChopped(let topping): feedback.play(topping.kind.sound)
        case .pieceGone(let piece, let parts): if !parts.isEmpty { feedback.play(piece.sound) }
        case .notched, .toppingNotched: feedback.play(.stuck)
        case .toppingMashed: feedback.play(.squash)
        case .tangled: feedback.play(.squash, pitch: 0.8)
        case .chopGiven: show(Call(text: tr("call.given"), icon: "plus.circle.fill"), with: .shine)
        case .feastSpoiled: feedback.play(.spoiled)
        case .served(_, let plate):
            if guide == .feast { hideHint(after: 0.3) }
            if plate.points > 0 { feedback.play(.served, pitch: plate.isNeat ? 1.2 : 1) }
        case .trickBegan(let id, let trick):
            feedback.play(trick.sound)
            explain(trick, about: id)
            // What it does, or what it shouts when no blade can be stopped.
            show(Call(text: trick.stopsBlades ? trick.name : tr("trick.\(trick.rawValue).call"), icon: "exclamationmark.bubble.fill"))
        case .parried:
            dropCall()
            feedback.play(.parry)
        case .foiled(_, let trick, _):
            dropCall()
            feedback.play(trick == .decoy ? .squeak : (trick == .thief ? .flutter : .clank))
        case .caught: feedback.play(.squash, pitch: 1.4)
        case .clashed(_, _, let blow): feedback.play(.parry, pitch: Float(0.85 + 0.12 * Double(blow)))
        case .sneakedOff: feedback.play(.ring, pitch: 0.8)
        case .toolPlaced(let tool, _):
            armed = nil
            if guide == .tools { hideHint(after: 0.3) }
            feedback.play(tool.sound)
        case .toolGone: break
        case .toolStolen: feedback.play(.snap)
        case .nibbled: feedback.play(.munch)
        case .stopped: feedback.play(.boing, pitch: 0.8)
        case .gripped: feedback.play(.clank, pitch: 1.2)
        case .healed: feedback.play(.shine, pitch: 1.2)
        case .warned: feedback.play(.whistle, pitch: 1.2)
        case .adapted(_, let technique):
            guard let technique else { break }
            show(Call(text: tr("call.adapted", technique.name), icon: "shield.fill", isGood: false), with: .charge)
        case .trickBeaten:
            if guide == .parry { hideHint(after: 0) }
            show(Call(text: tr("trick.beaten"), icon: "sparkles"), with: .stopped)
        case .orderMet: show(Call(text: tr("order.met"), icon: "hand.thumbsup.fill"), with: .orderMet)
        case .orderBroken: show(Call(text: tr("order.broken"), icon: "hand.thumbsdown.fill", isGood: false), with: .orderBroken)
        case .ate: feedback.play(.munch)
        case .toppingStolen: feedback.play(.snap)
        case .toppingCame(let id): introduce(id)
        case .toppingLeft: break
        case .blocked: feedback.play(.clank)
        case .broke: feedback.play(.smash)
        case .needsHelp:
            guard guide == nil else { break }
            hint = levelHint
            isHintLow = false
            scene.showsHand = true
            showsHint = true
            scene.hush()
            markWords()
            hideHint(after: 3.5)
        case .won: finish()
        case .lost: lose()
        case .startled, .woke, .twoAtOnce, .entered, .spared: break
        }
    }

    /// The cleaver booms and the fruit knife clicks, a wet board sounds duller,
    /// and no two chops are quite the same.
    private var chopPitch: Float {
        let knife: Float =
            switch model.progress.knife {
            case .thep: 1
            case .tre: 0.8
            case .vang: 1.22
            // Stiff and hollow.
            case .kho: 0.7
            }
        let wood: Float =
            switch level.setting {
            case .home: 1
            case .river: 0.93
            case .stall: 0.88
            case .tet: 1.04
            case .restaurant: 1.1
            }
        return knife * wood * .random(in: 0.95...1.05)
    }

    /// Lets a fish say a line. The body language is up to the scene.
    private func say(_ id: Int, _ cause: TauntCause, number: Int) {
        guard let fish = scene.game.fish.first(where: { $0.id == id }) else { return }
        // The card shows the last word of a lost game.
        let isEnd = cause == .lost || cause == .close
        // Not on top of the line before, unless something really happened.
        let isSmall = [.near, .miss, .bored, .salad, .woke, .feint].contains(cause)
        guard !isSmall || scene.game.elapsed - lastSaid > 1.3 else { return }
        // One text at a time: it waits for a lesson or a call, if it is worth it.
        if !isEnd, showsHint || (call != nil && LaunchOptions.current.freeze != "taunt") {
            if !isSmall { waiting = (id, cause, number, scene.game.elapsed) }
            return
        }
        // Only in a test that wants the picture of a taunt.
        if !isEnd, call != nil { call = nil }
        guard let text = model.taunt(fish.kind, cause, number: number, isLate: isLate) else { return }
        if isEnd {
            lastWords = text
        } else {
            guard scene.say(text, id) else { return }
            lastSaid = scene.game.elapsed
        }
        model.feedback.speak(fish.kind, cause.tone)
    }

    /// What had to wait, while it still makes sense.
    private func speakUp() {
        guard let (fish, cause, number, since) = waiting, !showsHint, call == nil else { return }
        waiting = nil
        guard stage == .playing, scene.game.elapsed - since < 2.8, scene.game.fish.contains(where: { $0.id == fish && !$0.isCut }) else { return }
        say(fish, cause, number: number)
    }

    /// Says the name of a food that lies on a board for the first time.
    private func introduce(_ id: Int) {
        guard model.progress.best[level.id] == nil, call == nil, let kind = scene.game.toppings.first(where: { $0.id == id })?.kind,
            level.toppings.contains(kind), !introduced.contains(kind),
            !Level.all.prefix(max(0, level.id - 1)).contains(where: { $0.toppings.contains(kind) })
        else { return }
        introduced.insert(kind)
        show(Call(text: tr("food.new", kind.name), icon: "carrot.fill"))
    }

    private func praise(_ technique: Technique) {
        if technique == play.practice { practised += 1 }
        model.feedback.play(.technique(technique))
        // Praise alone does not cut a fish short.
        guard play.practice != nil || !scene.isTalking else { return }
        show(Call(text: tr("technique.\(technique.rawValue).call"), icon: technique.icon))
    }

    private func show(_ new: Call, with sound: Sound? = nil) {
        if let sound { model.feedback.play(sound) }
        // Only in a test that wants the picture of a taunt.
        if LaunchOptions.current.freeze == "taunt", scene.isTalking { return }
        scene.hush()
        call = new
        // Not over the fish that is being sliced, and not over the big boss.
        isCallLow = scene.hasWords(low: false) || scene.game.fish.contains { fish in
            (fish.kind == .ho && !fish.isCut && fish.position.y > 260)
                || (fish.position.y > 200 && scene.game.feasts.contains { $0.fish == fish.id })
        }
        markWords()
        callTask?.cancel()
        callTask = Task {
            try? await Task.sleep(for: .seconds(1.1))
            // A picture keeps it.
            guard !Task.isCancelled, measured == nil else { return }
            call = nil
            markWords()
            speakUp()
        }
    }

    private func dropCall() {
        callTask?.cancel()
        call = nil
        markWords()
    }

    // MARK: The end

    /// Books the try. Saved now, not when the card shows: the app may be closed
    /// at any time.
    private func book() -> Reward {
        tick(scene.game)
        stage = .finishing
        showsHint = false
        armed = nil
        scene.showsHand = false
        waiting = nil
        var reward = Reward()
        let outcome = Outcome(scene.game, run: .random(in: 1...UInt64.max))
        model.update { reward = $0.finish(outcome) }
        if let tool = reward.newTool { model.newTool = tool }
        if !reward.secrets.isEmpty {
            let secrets = reward.secrets
            Task {
                // First the end of the game, then the surprise.
                try? await Task.sleep(for: .seconds(1.6))
                model.celebrate(secrets)
            }
        }
        return reward
    }

    private func finish() {
        let reward = book()
        let game = scene.game
        guard !LaunchOptions.current.hidesResult else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.95))
            model.feedback.play(reward.levelsUp > 0 ? .levelUp : (reward.isBest && !reward.isFirstWin ? .record : .win))
            stage = .won(Record(time: game.elapsed, misses: game.misses, score: game.score), reward)
        }
    }

    private func lose() {
        _ = book()
        let game = scene.game
        let winner = game.fish.first { !$0.isCut }
        let kind = winner?.kind ?? .loc
        var loss = Loss(
            missing: game.hitsMissing, kind: kind, isFishLeft: (winner?.position.x ?? 0) < Board.width / 2, line: lastWords)
        if !play.isHard, !isAssisted, model.progress.losses[play.level] ?? 0 >= Level.lossesBeforeAssist {
            loss.offer = model.taunt(kind, .help, number: 0, isLate: isLate) ?? tr("button.help")
        }
        guard !LaunchOptions.current.hidesResult else { return }
        Task {
            // Just long enough to see the last blade miss.
            try? await Task.sleep(for: .seconds(0.4))
            model.feedback.play(.lose)
            // The card says the last words.
            scene.hush()
            stage = .lost(loss)
        }
    }
}

extension DodgeStyle {
    fileprivate var sound: Sound {
        switch self {
        case .hop, .dive, .dart, .grab: .hop
        case .slide, .skid, .surge, .hide: .slide
        case .doubleHop, .chain: .doubleHop
        case .leap, .vault, .flop: .leap
        case .spin, .roll, .whirl: .spin
        case .bounce: .boing
        }
    }
}

extension Trick {
    /// A blade can end on it. The others are about the right moment.
    fileprivate var stopsBlades: Bool { [.parry, .lid, .decoy, .thief, .clamp, .duel].contains(self) }

    fileprivate var sound: Sound {
        switch self {
        case .parry, .duel: .draw
        case .umbrella, .thief, .banner, .rope: .flutter
        case .lid: .clank
        case .decoy: .squeak
        case .boat: .splash
        case .clamp: .boing
        case .phone: .ring
        case .whistle: .whistle
        }
    }
}

extension Tool {
    fileprivate var sound: Sound {
        switch self {
        case .towel: .flutter
        case .bait: .squash
        case .salt: .crisp
        case .tongs: .snap
        case .lid: .clank
        }
    }
}

extension ToppingKind {
    fileprivate var sound: Sound {
        switch self {
        case .tomato, .lime, .onion, .shallot, .cucumber, .okra, .taro: .veg
        case .ice, .carrot, .lotus, .lemongrass: .crunch
        case .chilli, .herbs, .pepper, .garlic: .crisp
        case .tofu, .mushroom, .noodles, .shrimp: .squash
        case .sauce, .bowl, .egg, .pineapple, .coconut: .smash
        case .chopsticks: .snap
        case .golden: .shine
        }
    }
}

extension Piece {
    /// Behind the head the blade meets thick bone, and further back flesh.
    fileprivate var sound: Sound {
        guard case .fish(_, let kind, let heading) = stuff else { return stuff.topping?.sound ?? .veg }
        return middle(heading) > 0.3 * kind.halfLength ? .bone : .slice
    }

    private func middle(_ heading: Double) -> Double {
        outline.map(\.x).reduce(0, +) / Double(outline.count) * heading
    }
}

extension TauntCause {
    fileprivate var tone: Tone {
        switch self {
        case .hurt, .scratch, .spill, .disarmed, .outwitted: .hurt
        case .perfect, .last, .finally, .spared: .small
        case .streak, .lost, .close, .fooled, .bowl, .parried, .foiled, .adapt: .laugh
        default: .tease
        }
    }
}
