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
            // Fixed for one try: a tool that is won comes along the next time.
            let tools = session?.tools ?? model.tools(for: play)
            let bench = Bench.play(size: size, edges: edges, hasTools: !tools.isEmpty)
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
                    if let rail = bench.rail {
                        HudTools(session: session, isColumn: rail.isColumn)
                            .position(x: rail.centre.x - edges.left, y: size.y - edges.top - rail.centre.y)
                    }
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
                HStack(spacing: 8) {
                    name(session.level.label)
                    if session.play.practice == nil { HudOrder(session: session) }
                }
                HStack(spacing: 8) { if session.play.practice == nil { numbers } }
            } else {
                // Long names give way to a number before a pill runs off the edge.
                ViewThatFits(in: .horizontal) {
                    row(session.level.label)
                    row("\(session.level.id)")
                }
            }
            Spacer()
            #if DEBUG
                if let measured = session.measured {
                    Text(measured).font(.caption2).opacity(measured == "frozen" ? 0.02 : 1).accessibilityIdentifier("measured")
                }
            #endif
        }
        .frame(maxWidth: above > 30 ? Board.width * scale + 30 : .infinity)
        .padding(.top, 6 + above)
        .padding(.horizontal, 6)
        // Over the upper edge of the board, where Bubble.hint keeps it free.
        let upper = top + (Board.height - Bubble.hint.centre.y) * scale
        HudHint(session: session)
            .frame(maxWidth: Board.width * scale)
            .position(x: middle, y: session.isHintLow ? top + (Board.height - 48) * scale : upper)
        HudCall(session: session)
            .frame(maxWidth: Board.width * scale)
            .position(x: middle, y: session.isCallLow ? top + (Board.height - 48) * scale : upper)
        if session.play.practice == nil {
            HudWish(session: session)
                .frame(maxWidth: Board.width * scale)
                .position(x: middle, y: top + (Board.height - 48) * scale)
        }
    }

    private func row(_ title: String) -> some View {
        HStack(spacing: 8) {
            name(title)
            if session.play.practice == nil {
                HudOrder(session: session)
                numbers
            }
        }
    }

    @ViewBuilder private func name(_ title: String) -> some View {
        RoundIcon(name: "pause.fill", label: tr("pause.title"), id: "pause") { session.pause() }
        if let technique = session.play.practice {
            Pill(icon: technique.icon, text: technique.name, label: technique.name, id: "technique")
            Spacer()
            HudPractice(session: session)
        } else {
            Pill(
                icon: session.play.isHard ? "flame.fill" : nil, text: title,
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

/// The tools beside the board. A tap takes one in the hand, and the next tap on
/// the board puts it there.
private struct HudTools: View {
    let session: GameSession
    let isColumn: Bool

    var body: some View {
        let layout = isColumn ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            ForEach(session.tools, id: \.self) { button($0) }
        }
    }

    private func button(_ tool: Tool) -> some View {
        let left = session.toolsLeft[tool, default: 0]
        let isArmed = session.armed == tool
        return Button { session.arm(tool) } label: {
            Art.image(tool.picture).resizable().scaledToFit().padding(8)
                .opacity(left > 0 ? 1 : 0.35)
                .frame(width: 52, height: 52)
                .background(isArmed ? Color(UIColor(hex: 0xFFE27A)) : .cream, in: .circle)
                .overlay(Circle().strokeBorder(isArmed ? Color.chili : .ink, lineWidth: isArmed ? 5 : 3))
                .overlay(alignment: .bottomTrailing) {
                    Text(verbatim: "\(left)").rounded(.caption, .black).foregroundStyle(.white)
                        .frame(width: 20, height: 20).background(left > 0 ? Color.chili : .ink, in: .circle)
                }
        }
        .disabled(left == 0)
        .accessibilityLabel("\(tool.name), \(tr("tools.left", left))")
        .accessibilityAddTraits(isArmed ? .isSelected : [])
        .accessibilityIdentifier("tool-\(tool.rawValue)")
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

/// What the customer wants: how far it is, green once it is met.
private struct HudOrder: View {
    let session: GameSession

    var body: some View {
        let state = session.order
        let isMet = !state.isLimit && state.isMet
        HStack(spacing: 5) {
            OrderIcon(order: session.level.order).frame(width: 24, height: 24)
            if isMet || state.isBroken {
                Image(systemName: isMet ? "checkmark" : "xmark").imageScale(.small)
            } else if state.goal > 0 {
                Text(verbatim: "\(state.done)/\(state.goal)").monospacedDigit().lineLimit(1)
            }
        }
        .rounded(.headline, .heavy)
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 10)
        .frame(height: 40)
        .background(color(isMet: isMet, isBroken: state.isBroken), in: .capsule)
        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        .fixedSize()
        .accessibilityElement()
        .accessibilityLabel("\(session.level.order.text). \(state.done)/\(state.goal)")
        .accessibilityIdentifier("order")
    }

    private func color(isMet: Bool, isBroken: Bool) -> Color {
        if isMet { return Color(UIColor(hex: 0xC5E88A)) }
        if isBroken { return Color(UIColor(hex: 0xFFB3A1)) }
        // The same yellow as the wish, while a lesson speaks of it.
        return session.guide == .order ? Color(UIColor(hex: 0xFFE27A)) : .cream
    }
}

/// The food of the order, or a sign for the way it is asked for.
struct OrderIcon: View {
    let order: Order

    /// The words beside it say the same.
    var body: some View { picture.accessibilityHidden(true) }

    @ViewBuilder private var picture: some View {
        if let topping = order.topping {
            Art.image("top-\(topping.rawValue)").resizable().scaledToFit()
                .overlay {
                    if case .avoid = order {
                        Image(systemName: "nosign").resizable().scaledToFit().foregroundStyle(Color.chili).fontWeight(.bold)
                    }
                }
        } else {
            Image(systemName: symbol).resizable().scaledToFit().padding(2)
        }
    }

    private var symbol: String {
        switch order {
        case .misses: "xmark.circle.fill"
        case .chops: "fork.knife"
        case .time: "hourglass"
        case .slices: "square.split.2x1.fill"
        case .neat: "equal.square.fill"
        case .cut, .avoid: "carrot.fill"
        }
    }
}

extension Order {
    /// The whole wish in words.
    @MainActor var text: String {
        switch self {
        case .misses(let count), .chops(let count), .slices(let count), .neat(let count): tr("order.\(name)", count)
        case .time(let seconds): tr("order.time", Int(seconds))
        case .cut(let kind, let count): tr("order.cut", kind.name, count)
        case .avoid(let kind): tr("order.avoid", kind.name)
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
            .accessibilityIdentifier(session.guide.map { "guide-\($0.rawValue)" } ?? "hint")
    }
}

/// The customer says it once, in words, before the first touch.
private struct HudWish: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let session: GameSession

    var body: some View {
        HStack(spacing: 8) {
            OrderIcon(order: session.level.order).frame(width: 26, height: 26)
            Text(tr("order.title") + ": ").foregroundStyle(Color.chili) + Text(session.level.order.text)
        }
        .rounded(.subheadline, .heavy)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(Color(UIColor(hex: 0xFFE9A8)), in: .capsule)
        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        .opacity(session.showsWish ? 1 : 0)
        .animation(calm ? nil : .easeOut(duration: 0.2), value: session.showsWish)
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel(tr("order.title") + ": " + session.level.order.text)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityHidden(!session.showsWish)
        .accessibilityIdentifier("wish")
    }
}

/// What just happened, in the place of the hint.
private struct HudCall: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let session: GameSession

    var body: some View {
        ZStack {
            if let call = session.call, !session.showsHint {
                Label(call.text, systemImage: call.icon)
                    .rounded(.title2, .black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Color(UIColor(hex: call.isGood ? 0xFFE14D : 0xFF9C8A)))
                    .shadow(color: .ink, radius: 0, x: 0, y: 2)
                    .shadow(color: .ink, radius: 1)
                    .transition(calm ? .opacity : .scale(scale: 1.6).combined(with: .opacity))
                    .id(call.text)
            }
        }
        .animation(.easeOut(duration: 0.14), value: session.call)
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
