import CoreTransferable
import GameCore
import SwiftUI
import UniformTypeIdentifiers

/// While the window changes: a countdown, or what to do for more room.
struct WaitCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room
    let session: GameSession
    let wait: GameSession.Wait

    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            switch wait {
            case .count(let left):
                Text("\(left)")
                    .font(.system(size: 120, weight: .black, design: .rounded))
                    .foregroundStyle(Color(UIColor(hex: 0xFFE14D)))
                    .shadow(color: .ink, radius: 0, x: 0, y: 5)
                    .accessibilityIdentifier("countdown")
            case .noRoom:
                VStack(spacing: 14) {
                    Image(systemName: room.isFolded ? "book.fill" : "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 38, weight: .black)).foregroundStyle(Color.chili)
                    Text(tr(room.isFolded ? "wait.folded" : "wait.small"))
                        .rounded(.title3, .black).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("no-room")
                    Button(tr("button.menu")) { model.go(to: .menu) }
                        .buttonStyle(ChunkyButton(color: .cream, ink: .ink)).accessibilityIdentifier("menu")
                }
                .padding(24)
                .frame(maxWidth: 400)
                .card()
                .padding(12)
            }
        }
    }
}

struct PauseCard: View {
    @Environment(AppModel.self) private var model
    let session: GameSession
    let retry: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(tr("pause.title")).rounded(.largeTitle, .black).accessibilityAddTraits(.isHeader)
                Text(session.hint).rounded(.headline).multilineTextAlignment(.center)
                if session.play.practice == nil {
                    Label {
                        Text(tr("order.title") + ": " + session.level.order.text)
                    } icon: {
                        OrderIcon(order: session.level.order).frame(width: 26, height: 26)
                    }
                    .rounded(.subheadline, .heavy).multilineTextAlignment(.center)
                    .accessibilityElement(children: .combine)
                }
                if session.level.id <= 6 { Text(tr("feast.hint")).rounded(.footnote).multilineTextAlignment(.center) }
                Sides {
                    Button(tr("button.resume")) { session.resume() }
                        .buttonStyle(ChunkyButton()).accessibilityIdentifier("resume")
                    Button(tr("button.retry"), action: retry)
                        .buttonStyle(ChunkyButton(color: .cream, ink: .ink)).accessibilityIdentifier("retry")
                    Button(tr("button.menu")) { model.go(to: .menu) }
                        .buttonStyle(ChunkyButton(color: .cream, ink: .ink)).accessibilityIdentifier("menu")
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 18)
            .frame(maxWidth: 620)
            .fixedSize(horizontal: false, vertical: true)
            .card()
            .padding(.horizontal, 12)
        }
    }
}

// MARK: Won

struct WonCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.room) private var room
    let session: GameSession
    let record: Record
    let reward: Reward
    let retry: () -> Void

    private var isLast: Bool { session.level.id == Level.all.count }

    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 9) {
                Sides(alignment: .top, spacing: room.isNarrow ? 8 : 18) {
                    left.frame(width: 210)
                    right
                }
                buttons
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .fixedSize(horizontal: false, vertical: true)
            .card()
            .background { if (reward.isBest || reward.levelsUp > 0), !calm { StarBurst() } }
            // Long words shrink rather than push the card off the screen.
            .padding(.horizontal, 12)
        }
    }

    private var title: String {
        if session.scene.game.isSpared { return tr(isLast ? "won.mercy" : "won.spared") }
        if isLast, !session.play.isHard { return tr("won.last") }
        if reward.isBest, !reward.isFirstWin { return tr("won.record") }
        return tr("won.title")
    }

    private var left: some View {
        VStack(spacing: 5) {
            Text(title)
                .rounded(.title2, .black)
                .foregroundStyle(reward.isBest && !reward.isFirstWin ? Color.chili : Color.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if let dish = reward.dish {
                DishPicture(dish: dish).frame(width: 132, height: 88)
            } else {
                Image("\((session.level.fish.last?.kind ?? .ro).rawValue)-whole")
                    .resizable().scaledToFit().frame(width: 130, height: 74)
                    .accessibilityHidden(true)
            }
            if let dish = reward.dish {
                Text(dish.name).rounded(.subheadline, .heavy).multilineTextAlignment(.center).lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .accessibilityIdentifier("dish")
                if reward.isNewDish { Chip(icon: "fork.knife", text: tr("won.newDish"), color: Color(UIColor(hex: 0xFFE27A))) }
            }
        }
    }

    private var right: some View {
        VStack(spacing: 8) {
            StarRow(level: session.level, record: record, isServed: session.order.isMet)
            HStack(spacing: 8) {
                Chip(icon: "star.fill", text: tr("points.count", record.score))
                Chip(icon: "clock.fill", text: tr("seconds", record.time.tenths))
                Chip(icon: "xmark", text: tr("misses.count", record.misses))
            }
            techniques
            HStack(spacing: 8) {
                Text(tr("cook.level", reward.cookLevel, model.progress.cook.title)).rounded(.footnote, .heavy).lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .layoutPriority(1)
                Bar(share: model.progress.cook.towardsNext).frame(minWidth: 40, maxWidth: 90)
                Text("+\(reward.xp.grouped) XP").rounded(.footnote, .heavy).lineLimit(1).fixedSize()
                HStack(spacing: 2) {
                    Text("+\(reward.scales)").rounded(.footnote, .heavy).lineLimit(1).fixedSize()
                    Art.image("scale").resizable().scaledToFit().frame(width: 17)
                }
                .accessibilityElement()
                .accessibilityLabel(tr("scales.count", reward.scales))
                .accessibilityAddTraits(.isStaticText)
            }
            if reward.newTool != nil || reward.newTrick != nil {
                HStack(spacing: 6) {
                    if let tool = reward.newTool {
                        Chip(icon: "bag.fill", text: tr("won.newTool", tool.name), color: Color(UIColor(hex: 0xFFE27A)))
                            .accessibilityIdentifier("new-tool")
                    }
                    if let trick = reward.newTrick { Chip(icon: "book.fill", text: trick.name, color: Color(UIColor(hex: 0xD8EFB4))) }
                }
            }
            if reward.levelsUp > 0 {
                Chip(icon: "flame.fill", text: tr("won.levelUp", reward.cookLevel), color: Color(UIColor(hex: 0xFFE27A)))
            }
        }
    }

    /// The techniques of this run, the rarest ones included.
    @ViewBuilder private var techniques: some View {
        let used = session.scene.game.techniques
        if !used.isEmpty {
            let shown = Array(Technique.allCases.filter { used[$0] != nil }.prefix(4))
            // Long names take two rows rather than lose their ends.
            ViewThatFits(in: .horizontal) {
                chips(shown, used)
                VStack(spacing: 6) {
                    chips(Array(shown.prefix(2)), used)
                    chips(Array(shown.dropFirst(2)), used)
                }
            }
        }
    }

    private func chips(_ techniques: [Technique], _ used: [Technique: Int]) -> some View {
        HStack(spacing: 6) {
            ForEach(techniques, id: \.self) { technique in
                Chip(
                    icon: technique.icon, text: "\(technique.name) ×\(used[technique] ?? 0)",
                    color: Color(UIColor(hex: 0xD8EFB4)))
            }
        }
    }

    private var buttons: some View {
        HStack(spacing: room.isNarrow ? 6 : 10) {
            if !isLast, !session.play.isHard, session.level.secret == nil {
                Button(tr("button.next")) { model.start(Play(level: session.level.id + 1)) }
                    .buttonStyle(ChunkyButton())
                    .accessibilityIdentifier("next")
            }
            Button(tr("button.retry"), action: retry).buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
                .accessibilityIdentifier("retry")
            Button(tr("button.menu")) { model.go(to: .menu) }
                .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
                .accessibilityIdentifier("menu")
            ShareButton(
                picture: ResultPicture(
                    title: session.level.secret == nil ? tr("share.won", session.level.id, record.score) : session.level.title,
                    detail: tr("share.tally", model.progress.tally.misses, model.progress.tally.worstLosingStreak),
                    kind: session.level.fish.last?.kind ?? .ro, stars: reward.stars))
        }
    }
}

/// Three stars that drop in one by one, each with what it takes.
private struct StarRow: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let level: Level
    let record: Record
    let isServed: Bool
    @State private var isShown = false

    var body: some View {
        let earned = level.stars(score: record.score, isServed: isServed)
        let goals = [tr("goal.win"), level.order.text, tr("goal.score", level.scoreGoal)]
        HStack(alignment: .top, spacing: 12) {
            ForEach(0..<3, id: \.self) { i in
                VStack(spacing: 2) {
                    StarImage(isOn: earned[i])
                        .frame(width: 40, height: 40)
                        .scaleEffect(isShown ? 1 : 0.1)
                        .rotationEffect(.degrees(isShown ? 0 : -120))
                        .animation(calm ? nil : .spring(duration: 0.4, bounce: 0.5).delay(0.2 + Double(i) * 0.16), value: isShown)
                    Text(goals[i]).rounded(.caption, .heavy).lineLimit(2, reservesSpace: true).multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7).frame(maxWidth: 128).opacity(earned[i] ? 1 : 0.6)
                }
            }
        }
        .onAppear { isShown = true }
        .accessibilityElement()
        .accessibilityLabel(tr("stars.count", earned.count { $0 }, 3))
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("stars")
    }
}

// MARK: Lost

/// How close it was, what the fish thinks of it, and a big button to try again.
/// It lies at the side, so the fish can be seen dancing.
struct LostCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room
    let session: GameSession
    let loss: GameSession.Loss
    let retry: (Bool) -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.22).ignoresSafeArea()
            HStack {
                if loss.isFishLeft, !room.isNarrow { Spacer(minLength: 0) }
                card
                if !loss.isFishLeft, !room.isNarrow { Spacer(minLength: 0) }
            }
            .padding(.horizontal, room.isNarrow ? 10 : 24)
        }
    }

    private var card: some View {
        VStack(spacing: 8) {
            Text(loss.missing == 1 ? tr("lost.close") : tr("lost.missing", loss.missing))
                .rounded(.title, .black)
                .foregroundStyle(Color.chili)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("lost")
            if let line = loss.line {
                HStack(spacing: 8) {
                    Image("\(loss.kind.rawValue)-whole").resizable().scaledToFit().frame(width: 74)
                        .accessibilityHidden(true)
                    Text("“\(line)”").rounded(.headline).fixedSize(horizontal: false, vertical: true)
                }
            }
            Button { retry(session.isAssisted) } label: {
                Label(tr("button.revenge"), systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
            }
            .buttonStyle(ChunkyButton())
            .accessibilityIdentifier("retry")
            HStack(spacing: 10) {
                Button(tr("button.menu")) { model.go(to: .menu) }
                    .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
                    .accessibilityIdentifier("menu")
                if loss.offer != nil {
                    Button(tr("button.help")) { retry(true) }
                        .buttonStyle(ChunkyButton(color: .lime, ink: .ink, slim: true))
                        .accessibilityIdentifier("help")
                }
                ShareButton(
                    picture: ResultPicture(
                        title: loss.missing == 1 ? tr("lost.close") : tr("lost.missing", loss.missing),
                        detail: tr("share.tally", model.progress.tally.misses, model.progress.tally.worstLosingStreak),
                        kind: loss.kind, stars: 0))
            }
            Text(loss.offer ?? tr("lost.tally", model.progress.tally.misses, model.progress.tally.worstLosingStreak))
                .rounded(.caption)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        // The offer of a slower fish needs room for its button.
        .frame(width: min(loss.offer == nil ? 330 : 390, room.width - 20))
        .card()
    }
}

// MARK: Sharing

/// Opens the share sheet of iOS. The picture is drawn only then.
private struct ShareButton: View {
    let picture: ResultPicture

    var body: some View {
        ShareLink(item: picture, preview: SharePreview(picture.title, image: Image("\(picture.kind.rawValue)-whole"))) {
            Image(systemName: "square.and.arrow.up")
        }
        .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
        .accessibilityLabel(tr("button.share"))
        .accessibilityIdentifier("share")
    }
}

struct ResultPicture: Transferable, Sendable {
    let title: String
    let detail: String
    let kind: FishKind
    let stars: Int

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { await $0.png() }
    }

    @MainActor private func png() -> Data {
        let renderer = ImageRenderer(content: ResultPoster(picture: self))
        renderer.scale = 2
        return renderer.uiImage?.pngData() ?? Data()
    }
}

private struct ResultPoster: View {
    let picture: ResultPicture

    var body: some View {
        VStack(spacing: 14) {
            Text(AppModel.name).rounded(.title, .black).foregroundStyle(Color(UIColor(hex: 0xFFD94A)))
                .shadow(color: .ink, radius: 0, x: 0, y: 3)
            VStack(spacing: 10) {
                Image("\(picture.kind.rawValue)-whole").resizable().scaledToFit().frame(height: 130)
                if picture.stars > 0 {
                    HStack { ForEach(0..<3, id: \.self) { StarImage(isOn: $0 < picture.stars).frame(width: 44) } }
                }
                Text(picture.title).rounded(.title2, .black)
                Text(picture.detail).rounded(.subheadline)
            }
            .multilineTextAlignment(.center)
            .padding(20)
            .frame(width: 440)
            .card()
        }
        .padding(30)
        .background { Image("river-back").resizable().scaledToFill() }
        .clipped()
    }
}
