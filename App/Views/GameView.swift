import GameCore
import SpriteKit
import SwiftUI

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
                    SpriteView(
                        scene: session.scene, preferredFramesPerSecond: 120,
                        options: [.ignoresSiblingOrder, .shouldCullNonVisibleNodes]
                    )
                    .id(ObjectIdentifier(session))
                    .ignoresSafeArea()
                    .accessibilityElement()
                    .accessibilityLabel("Thớt cá. Chạm để chặt, kéo để di chuyển dao.")
                    .accessibilityIdentifier("board")
                    .accessibilityAddTraits(.allowsDirectInteraction)
                    GameHud(session: session)
                    GameCards(session: session, retry: { newSession(space.safeAreaInsets) })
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

    private func newSession(_ insets: EdgeInsets) {
        let new = GameSession(number: number, model: model, calm: calm)
        new.scene.insets = UIEdgeInsets(insets)
        session = new
    }
}

/// The strip above the board. Its parts redraw on their own.
private struct GameHud: View {
    let session: GameSession

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                RoundIcon(name: "pause.fill", label: "Tạm dừng") { session.pause() }
                    .accessibilityIdentifier("pause")
                Text("Màn \(session.level.id)")
                    .rounded(.headline, .heavy)
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 14)
                    .frame(height: 40)
                    .background(Color.cream, in: .capsule)
                    .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
                Spacer()
                HudClock(session: session)
                HudMisses(session: session)
            }
            HudHint(session: session)
            Spacer()
            #if DEBUG
                if let measured = session.measured {
                    Text(measured).font(.caption2).accessibilityIdentifier("measured")
                }
            #endif
        }
        .padding(.top, 6)
        .padding(.horizontal, 6)
    }
}

private struct HudClock: View {
    let session: GameSession

    var body: some View {
        let time = (Double(session.tenths) / 10).tenths
        Pill(icon: "clock.fill", text: time, label: "Thời gian \(time) giây", id: "time")
    }
}

private struct HudMisses: View {
    let session: GameSession

    var body: some View {
        Pill(icon: "xmark", text: "\(session.misses)", label: "\(session.misses) nhát hụt", id: "misses")
    }
}

private struct HudHint: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let session: GameSession

    var body: some View {
        Text(session.level.hint)
            .rounded(.headline, .heavy)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(Color.cream, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
            .opacity(session.showsHint ? 1 : 0)
            .animation(calm ? nil : .easeOut(duration: 0.2), value: session.showsHint)
            .allowsHitTesting(false)
            .accessibilityHidden(!session.showsHint)
    }
}

private struct Pill: View {
    let icon: String
    let text: String
    let label: String
    let id: String

    var body: some View {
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
}

/// The pause card and the result card.
private struct GameCards: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    let session: GameSession
    let retry: () -> Void

    var body: some View {
        ZStack {
            switch session.stage {
            case .paused: paused.transition(entrance)
            case .won(let record, let isBest): won(record, isBest: isBest).transition(entrance)
            case .playing, .finishing: EmptyView()
            }
        }
        .animation(calm ? nil : .spring(duration: 0.35, bounce: 0.35), value: session.stage)
    }

    private var entrance: AnyTransition { calm ? .opacity : .scale(scale: 0.8).combined(with: .opacity) }

    private var paused: some View {
        panel {
            Text("Tạm dừng").rounded(.largeTitle, .black).accessibilityAddTraits(.isHeader)
            HStack(spacing: 12) {
                Button("Chơi tiếp") { session.resume() }.buttonStyle(ChunkyButton())
                Button("Chơi lại", action: retry).buttonStyle(ChunkyButton(color: .cream, ink: .ink))
                Button("Ra menu") { model.go(to: .menu) }.buttonStyle(ChunkyButton(color: .cream, ink: .ink))
            }
        }
    }

    private func won(_ record: Record, isBest: Bool) -> some View {
        let isLast = session.level.id == Level.all.count
        return panel {
            HStack(spacing: 18) {
                Image("\(session.level.fish[0].kind.rawValue)-whole")
                    .resizable().scaledToFit().frame(width: 130, height: 92)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(isBest ? "Kỷ lục mới!" : (isLast ? "Đúng là đầu bếp!" : "Chặt trúng rồi!"))
                        .rounded(.title, .black)
                        .foregroundStyle(isBest ? Color.chili : Color.ink)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 14) {
                        Label("\(record.time.tenths) giây", systemImage: "clock.fill")
                        Label("\(record.misses) hụt", systemImage: "xmark")
                    }
                    .rounded(.title3, .heavy)
                    if !isBest, let best = model.progress.best[session.level.id], best != record {
                        Text("Nhanh nhất: \(best.time.tenths) giây").rounded(.subheadline)
                    }
                }
            }
            HStack(spacing: 12) {
                if !isLast {
                    Button("Màn tiếp") { model.go(to: .game(session.level.id + 1)) }
                        .buttonStyle(ChunkyButton())
                        .accessibilityIdentifier("next")
                }
                Button("Chơi lại", action: retry).buttonStyle(ChunkyButton(color: .cream, ink: .ink))
                    .accessibilityIdentifier("retry")
                Button("Ra menu") { model.go(to: .menu) }.buttonStyle(ChunkyButton(color: .cream, ink: .ink))
            }
        }
    }

    private func panel(@ViewBuilder _ content: () -> some View) -> some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 18, content: content)
                .padding(.horizontal, 28)
                .padding(.vertical, 22)
                .card()
        }
    }
}

extension UIEdgeInsets {
    init(_ insets: EdgeInsets) {
        self.init(top: insets.top, left: insets.leading, bottom: insets.bottom, right: insets.trailing)
    }
}
