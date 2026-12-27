import GameCore
import SpriteKit
import SwiftUI

/// One level on screen: the scene, the clock and the cards over it.
@MainActor @Observable
final class GameSession {
    enum Stage: Equatable {
        case intro, playing, paused
        /// The fish is cut and the card is about to come.
        case finishing
        case won(Record, isBest: Bool)
    }

    let level: Level
    let scene: GameScene
    private(set) var stage = Stage.intro
    private(set) var time = 0.0.tenths
    private(set) var misses = 0
    @ObservationIgnored private let model: AppModel

    init(number: Int, model: AppModel, calm: Bool) {
        level = Level.all[number - 1]
        self.model = model
        scene = GameScene(level: level, knife: model.progress.knife, calm: calm, seed: .random(in: 0...UInt64.max))
        scene.onEvent = { [weak self] in self?.handle($0) }
        scene.onTick = { [weak self] in self?.tick($0) }
    }

    func start() {
        stage = .playing
        scene.isRunning = true
    }

    func pause() {
        guard stage == .playing else { return }
        stage = .paused
        scene.isRunning = false
    }

    private func tick(_ game: Game) {
        let text = game.elapsed.tenths
        if text != time { time = text }
        if game.misses != misses { misses = game.misses }
    }

    private func handle(_ event: GameEvent) {
        let feedback = model.feedback
        switch event {
        case .chopStarted: break
        case .dodged: feedback.play(.dodge)
        case .landed: feedback.play(.land)
        case .missed: feedback.play(.chop)
        case .flipped: feedback.play(.flip)
        case .teased: feedback.play(.tease)
        case .bossHit: feedback.play(.bossHit)
        case .cut: feedback.play(.cut)
        case .won: finish()
        }
    }

    private func finish() {
        scene.isRunning = false
        tick(scene.game)
        stage = .finishing
        let record = Record(time: scene.game.elapsed, misses: scene.game.misses)
        var isBest = false
        // Saved now, not when the card shows: the app may be closed at any time.
        model.update { isBest = $0.finish(level: level.id, record) }
        model.feedback.play(.win)
        guard !LaunchOptions.current.hidesResult else { return }
        Task {
            try? await Task.sleep(for: .seconds(1.1))
            stage = .won(record, isBest: isBest)
        }
    }
}

struct GameView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.scenePhase) private var scenePhase
    let number: Int
    @State private var session: GameSession?

    var body: some View {
        GeometryReader { space in
            ZStack {
                Color(Palette.tile).ignoresSafeArea()
                if let session {
                    SpriteView(scene: session.scene, preferredFramesPerSecond: 120)
                        .ignoresSafeArea()
                        .accessibilityElement()
                        .accessibilityLabel("Thớt cá. Chạm để chặt, kéo để di chuyển dao.")
                        .accessibilityIdentifier("board")
                        .accessibilityAddTraits(.allowsDirectInteraction)
                    hud(session)
                    cards(session)
                }
            }
            .onAppear { newSession(space.safeAreaInsets) }
            .onChange(of: space.safeAreaInsets) { _, insets in session?.scene.insets = UIEdgeInsets(insets) }
        }
        .defersSystemGestures(on: .all)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { session?.pause() }
        }
    }

    private func newSession(_ insets: EdgeInsets? = nil) {
        let old = session?.scene.insets ?? .zero
        let new = GameSession(number: number, model: model, calm: calm)
        new.scene.insets = insets.map(UIEdgeInsets.init) ?? old
        session = new
        if LaunchOptions.current.autoPlay { new.start() }
    }

    private func hud(_ session: GameSession) -> some View {
        VStack {
            HStack(spacing: 12) {
                RoundIcon(name: "pause.fill", label: "Tạm dừng") { session.pause() }
                    .accessibilityIdentifier("pause")
                Text("Màn \(session.level.id): \(session.level.title)")
                    .rounded(.headline, .heavy).foregroundStyle(Color.cream).lineLimit(1)
                Spacer()
                pill("clock.fill", session.time, "Thời gian \(session.time) giây", "time")
                pill("scissors", "Hụt \(session.misses)", "\(session.misses) nhát hụt", "misses")
            }
            .padding(.top, 6)
            Spacer()
        }
    }

    private func pill(_ icon: String, _ text: String, _ label: String, _ id: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(text).monospacedDigit()
        }
        .rounded(.headline, .heavy)
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(Color.cream, in: .capsule)
        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    @ViewBuilder
    private func cards(_ session: GameSession) -> some View {
        switch session.stage {
        case .intro:
            card(title: "Màn \(session.level.id)", lines: [session.level.hint]) {
                Button("Vào bếp!") { session.start() }
                    .buttonStyle(ChunkyButton())
                    .accessibilityIdentifier("start")
            }
        case .paused:
            card(title: "Tạm dừng", lines: ["Cá đang đợi bạn đó."]) {
                Button("Chơi tiếp") { session.start() }.buttonStyle(ChunkyButton())
                Button("Chơi lại") { newSession() }.buttonStyle(ChunkyButton(color: .cream, ink: .ink))
                Button("Ra menu") { model.go(to: .menu) }.buttonStyle(ChunkyButton(color: .cream, ink: .ink))
            }
        case .won(let record, let isBest):
            card(title: isBest ? "Kỷ lục mới!" : "Chặt trúng rồi!", lines: result(record, isBest: isBest)) {
                if session.level.id < Level.all.count {
                    Button("Màn tiếp") { model.go(to: .game(session.level.id + 1)) }
                        .buttonStyle(ChunkyButton())
                        .accessibilityIdentifier("next")
                }
                Button("Chơi lại") { newSession() }.buttonStyle(ChunkyButton(color: .cream, ink: .ink))
                Button("Ra menu") { model.go(to: .menu) }.buttonStyle(ChunkyButton(color: .cream, ink: .ink))
            }
        case .playing, .finishing:
            EmptyView()
        }
    }

    private func result(_ record: Record, isBest: Bool) -> [String] {
        var lines = ["\(record.time.tenths) giây, hụt \(record.misses) nhát"]
        if !isBest, let best = model.progress.best[number] {
            lines.append("Nhanh nhất: \(best.time.tenths) giây")
        }
        if number == Level.all.count { lines.append("Bạn đã qua hết mọi màn. Đúng là đầu bếp!") }
        return lines
    }

    private func card(title: String, lines: [String], @ViewBuilder buttons: () -> some View) -> some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 12) {
                Text(title).rounded(.largeTitle, .black).accessibilityAddTraits(.isHeader)
                ForEach(lines, id: \.self) { Text($0).rounded(.title3).multilineTextAlignment(.center) }
                HStack(spacing: 12) { buttons() }.padding(.top, 6)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 22)
            .frame(maxWidth: 560)
            .card()
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension UIEdgeInsets {
    init(_ insets: EdgeInsets) {
        self.init(top: insets.top, left: insets.leading, bottom: insets.bottom, right: insets.trailing)
    }
}
