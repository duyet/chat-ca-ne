import GameCore
import SpriteKit
import SwiftUI

struct GameView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.scenePhase) private var scenePhase
    let play: Play
    @State private var session: GameSession?

    var body: some View {
        GeometryReader { space in
            let (size, edges) = space.window
            let bench = Bench.play(size: size, edges: edges)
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
                    .accessibilityLabel(tr("board.label"))
                    .accessibilityIdentifier("board")
                    .accessibilityAddTraits(.allowsDirectInteraction)
                    GameHud(session: session, top: size.y - edges.top - bench.top, middle: bench.screen(Board.centre).x - edges.left, scale: bench.scale)
                    GameCards(session: session) { newSession(edges, bench, isAssisted: $0) }
                }
            }
            .onAppear { newSession(edges, bench, isAssisted: false) }
            // Turned, folded, opened, or a window that somebody pulls at.
            .onChange(of: bench) { session?.windowChanged(edges, isFair: bench.isFair) }
            .onChange(of: size) { session?.windowChanged(edges, isFair: bench.isFair) }
        }
        .defersSystemGestures(on: .all)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { session?.pause() }
        }
    }

    /// At once: no loading and no menu between a loss and the next try.
    private func newSession(_ edges: Edges, _ bench: Bench, isAssisted: Bool) {
        let new = GameSession(play, model: model, calm: calm, isAssisted: isAssisted)
        new.windowChanged(edges, isFair: bench.isFair)
        session = new
    }
}

/// The strip above the board. Its parts redraw on their own.
private struct GameHud: View {
    @Environment(\.room) private var room
    let session: GameSession
    /// The upper edge of the board and its middle, seen from the safe area.
    let top: Double
    let middle: Double
    let scale: Double

    var body: some View {
        let isNarrow = room.width < Bench.narrow
        // Beside the board, not far away at the edge of a big screen.
        let above = max(0, top - Bench.stripHeight(width: room.width) - 14)
        VStack(spacing: 6) {
            if isNarrow {
                HStack(spacing: 8) { name }
                HStack(spacing: 8) { if session.play.practice == nil { numbers } }
            } else {
                HStack(spacing: 8) {
                    name
                    if session.play.practice == nil { numbers }
                }
            }
            Spacer()
            #if DEBUG
                if let measured = session.measured {
                    Text(measured).font(.caption2).accessibilityIdentifier("measured")
                }
            #endif
        }
        .frame(maxWidth: above > 30 ? Board.width * scale + 30 : .infinity)
        .padding(.top, 6 + above)
        .padding(.horizontal, 6)
        ZStack {
            HudHint(session: session)
            HudPraise(session: session)
        }
        .frame(maxWidth: Board.width * scale)
        // Over the upper edge of the board, where Bubble.hint keeps it free.
        .position(x: middle, y: top + (Board.height - Bubble.hint.centre.y) * scale)
    }

    @ViewBuilder private var name: some View {
        RoundIcon(name: "pause.fill", label: tr("pause.title"), id: "pause") { session.pause() }
        if let technique = session.play.practice {
            Pill(icon: technique.icon, text: technique.name, label: technique.name, id: "technique")
            Spacer()
            HudPractice(session: session)
        } else {
            Pill(
                icon: session.play.isHard ? "flame.fill" : nil, text: session.level.label,
                label: session.level.label, id: "level")
            Spacer()
        }
    }

    @ViewBuilder private var numbers: some View {
        HudScore(session: session)
        HudClock(session: session)
        HudChops(session: session)
        HudMisses(session: session)
    }
}

private struct HudClock: View {
    let session: GameSession

    var body: some View {
        let time = (Double(session.tenths) / 10).tenths
        Pill(icon: "clock.fill", text: time, label: tr("seconds", time), id: "time")
    }
}

private struct HudMisses: View {
    let session: GameSession

    var body: some View {
        Pill(icon: "xmark", text: "\(session.misses)", label: tr("misses.count", session.misses), id: "misses")
    }
}

/// The chops that are left. Red when they run out.
private struct HudChops: View {
    let session: GameSession

    var body: some View {
        if let left = session.chopsLeft {
            Pill(
                icon: "fork.knife", text: "\(left)", label: tr("chops.left", left), id: "chops",
                color: left <= 3 ? Color(UIColor(hex: 0xFFB3A1)) : .cream)
        }
    }
}

private struct HudScore: View {
    let session: GameSession

    var body: some View {
        let combo = session.combo
        Pill(
            icon: "star.fill", text: combo > 1 ? "\(session.score) ×\(combo)" : "\(session.score)",
            label: tr("points.count", session.score), id: "score",
            color: combo > 1 ? Color(UIColor(hex: 0xFFE27A)) : .cream)
    }
}

private struct HudPractice: View {
    let session: GameSession

    var body: some View {
        Pill(
            icon: "checkmark", text: "\(session.practised)", label: tr("practice.done", session.practised), id: "practised")
    }
}

private struct HudHint: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let session: GameSession

    var body: some View {
        Text(session.hint)
            .rounded(.headline, .heavy)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(Color.cream, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
            .opacity(session.showsHint ? 1 : 0)
            .animation(calm ? nil : .easeOut(duration: 0.2), value: session.showsHint)
            .allowsHitTesting(false)
            .accessibilityHidden(!session.showsHint)
            .accessibilityIdentifier("hint")
    }
}

/// The name of the technique that just worked, in the place of the hint.
private struct HudPraise: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let session: GameSession

    var body: some View {
        ZStack {
            if let technique = session.praise, !session.showsHint {
                Label(tr("technique.\(technique.rawValue).call"), systemImage: technique.icon)
                    .rounded(.title2, .black)
                    .foregroundStyle(Color(UIColor(hex: 0xFFE14D)))
                    .shadow(color: .ink, radius: 0, x: 0, y: 2)
                    .shadow(color: .ink, radius: 1)
                    .transition(calm ? .opacity : .scale(scale: 1.6).combined(with: .opacity))
                    .id(technique)
            }
        }
        .animation(.easeOut(duration: 0.14), value: session.praise)
        .allowsHitTesting(false)
    }
}

private struct Pill: View {
    let icon: String?
    let text: String
    let label: String
    let id: String
    var color = Color.cream

    var body: some View {
        HStack(spacing: 5) {
            if let icon { Image(systemName: icon).imageScale(.small) }
            Text(text).monospacedDigit().lineLimit(1)
        }
        .rounded(.headline, .heavy)
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 11)
        .frame(height: 40)
        .background(color, in: .capsule)
        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        .fixedSize()
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

/// The cards over the board: pause, won and lost.
private struct GameCards: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let session: GameSession
    /// Starts again, with or without the quiet help.
    let retry: (Bool) -> Void

    var body: some View {
        ZStack {
            switch session.stage {
            case .paused: PauseCard(session: session, retry: { retry(session.isAssisted) }).transition(entrance)
            case .won(let record, let reward):
                WonCard(session: session, record: record, reward: reward, retry: { retry(false) }).transition(entrance)
            case .lost(let loss): LostCard(session: session, loss: loss, retry: retry).transition(entrance)
            case .waiting(let wait): WaitCard(session: session, wait: wait)
            case .playing, .finishing: EmptyView()
            }
        }
        .animation(calm ? nil : .spring(duration: 0.3, bounce: 0.35), value: session.stage)
    }

    private var entrance: AnyTransition { calm ? .opacity : .scale(scale: 0.8).combined(with: .opacity) }
}

/// Stars fly out from behind the card after a new record.
struct StarBurst: View {
    @State private var isOut = false

    var body: some View {
        ZStack {
            ForEach(0..<16, id: \.self) { i in
                let angle = Double(i) / 16 * 2 * .pi
                Art.image("starYellow").resizable().scaledToFit()
                    .frame(width: i % 2 == 0 ? 34 : 22)
                    .rotationEffect(.degrees(isOut ? 220 : 0))
                    .offset(x: isOut ? cos(angle) * 330 : 0, y: isOut ? sin(angle) * 190 : 0)
                    .opacity(isOut ? 0 : 1)
                    .animation(.easeOut(duration: 1.1).delay(Double(i % 4) * 0.08), value: isOut)
            }
        }
        .onAppear { isOut = true }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
