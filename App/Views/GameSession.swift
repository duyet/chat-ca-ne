import GameCore
import Observation
import UIKit

/// One try at a level: the scene, the clock and what covers them.
@MainActor @Observable
final class GameSession {
    enum Stage: Equatable {
        case playing, paused
        /// The fish is cut and the card is about to come.
        case finishing
        case won(Record, isBest: Bool)
    }

    let level: Level
    let scene: GameScene
    private(set) var stage = Stage.playing
    /// Tenths of a second, so the clock redraws ten times a second and no more.
    private(set) var tenths = 0
    private(set) var misses = 0
    private(set) var showsHint = true
    private(set) var measured: String?
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private var hintTask: Task<Void, Never>?

    init(number: Int, model: AppModel, calm: Bool) {
        level = Level.all[number - 1]
        self.model = model
        scene = GameScene(level: level, knife: model.progress.knife, calm: calm, seed: .random(in: 0...UInt64.max))
        // The first level teaches by showing, until it has been won once.
        scene.showsHand = number == 1 && model.progress.best[1] == nil
        scene.onEvent = { [weak self] in self?.handle($0) }
        scene.onTick = { [weak self] in self?.tick($0) }
        scene.onFirstTouch = { [weak self] in self?.hideHint(after: 1.2) }
        scene.onMeasured = { [weak self] in self?.measured = $0 }
    }

    func resume() {
        guard stage == .paused else { return }
        stage = .playing
        scene.isRunning = true
    }

    func pause() {
        guard stage == .playing else { return }
        stage = .paused
        scene.isRunning = false
    }

    private func tick(_ game: Game) {
        let now = Int(game.elapsed * 10)
        if now != tenths { tenths = now }
        if game.misses != misses { misses = game.misses }
    }

    private func hideHint(after seconds: Double) {
        hintTask?.cancel()
        hintTask = Task {
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled { showsHint = false }
        }
    }

    private func handle(_ event: GameEvent) {
        let feedback = model.feedback
        switch event {
        case .chopStarted: feedback.play(.swing)
        case .dodged(_, let style):
            switch style {
            case .hopAway: feedback.play(.hop)
            case .slide: feedback.play(.slide)
            case .doubleHop: feedback.play(.doubleHop)
            case .leap: feedback.play(.leap)
            }
        case .landed: feedback.play(.dizzy)
        case .missed: feedback.play(.chop)
        case .flipped: feedback.play(.flip)
        case .teased: feedback.play(.tease)
        case .bossHit: feedback.play(.bossHit)
        case .cut: feedback.play(.cut)
        case .needsHelp:
            scene.showsHand = true
            showsHint = true
            hideHint(after: 3.5)
        case .won: finish()
        }
    }

    private func finish() {
        tick(scene.game)
        stage = .finishing
        showsHint = false
        let record = Record(time: scene.game.elapsed, misses: scene.game.misses)
        let isFirst = model.progress.best[level.id] == nil
        var isBest = false
        // Saved now, not when the card shows: the app may be closed at any time.
        model.update { isBest = $0.finish(level: level.id, record) }
        guard !LaunchOptions.current.hidesResult else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.95))
            model.feedback.play(isBest && !isFirst ? .record : .win)
            stage = .won(record, isBest: isBest && !isFirst)
        }
    }
}
