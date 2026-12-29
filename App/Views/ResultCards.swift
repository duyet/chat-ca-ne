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
    let session: GameSession
    let retry: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(session.play.practice?.name ?? session.level.label).rounded(.largeTitle, .black).accessibilityAddTraits(.isHeader)
                Text(session.hint).rounded(.headline).multilineTextAlignment(.center)
                if session.play.practice == nil {
                    Label {
                        Text(tr("order.title") + ": " + session.level.order.text)
                    } icon: {
                        OrderIcon(order: session.level.order).frame(width: 26, height: 26)
                    }
                    .rounded(.headline, .heavy).multilineTextAlignment(.center)
                    .accessibilityElement(children: .combine)
                }
                Button(tr("button.resume")) { session.resume() }
                    .buttonStyle(ChunkyButton()).accessibilityIdentifier("resume")
                HStack(spacing: 14) {
                    RoundIcon(name: "arrow.counterclockwise", label: tr("button.retry"), id: "retry", action: retry)
                    LeaveButton(play: session.play)
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 18)
            .frame(maxWidth: 520)
            .fixedSize(horizontal: false, vertical: true)
            .card()
            .padding(.horizontal, 12)
        }
    }
}

/// Back to the map, or to the menu while there is nothing on the map yet.
private struct LeaveButton: View {
    @Environment(AppModel.self) private var model
    let play: Play

    var body: some View {
        let toMap = play.practice == nil && !model.isBeginner
        RoundIcon(name: toMap ? "map.fill" : "house.fill", label: tr(toMap ? "levels.title" : "button.menu"), id: "leave") {
            model.leave(play)
        }
    }
}

// MARK: Won

/// The stars, the dish and one big button. Everything else is one tap further.
struct WonCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.room) private var room
    let session: GameSession
    let record: Record
    let reward: Reward
    let retry: () -> Void
    @State private var news: [News] = []
    @State private var showsDetails = false

    /// Something new, the most important first. Each shows for a moment.
    private enum News: Hashable {
        case tool(Tool), level(Int), trick(Trick), dish(Dish)
    }

    private var isLast: Bool { session.level.id == Level.all.count }
    private var hasNext: Bool { !isLast && !session.play.isHard && session.level.secret == nil }

    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 10) {
                Text(title)
                    .rounded(.title, .black)
                    .foregroundStyle(reward.isBest && !reward.isFirstWin ? Color.chili : Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
                Sides(spacing: room.isNarrow ? 8 : 20) {
                    StarRow(earned: reward.stars)
                    middle.frame(minWidth: 170, maxWidth: 250).frame(height: room.isNarrow ? 124 : 112)
                }
                mainButton
                earned
                HStack(spacing: 14) {
                    if hasNext { RoundIcon(name: "arrow.counterclockwise", label: tr("button.retry"), id: "retry", action: retry) }
                    if hasNext { LeaveButton(play: session.play) }
                    share
                    RoundIcon(name: "list.bullet", label: tr("won.details"), id: "details") {
                        showsDetails = true
                        model.feedback.play(.tap)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .fixedSize(horizontal: false, vertical: true)
            .card()
            .background { if (reward.isBest || reward.levelsUp > 0), !calm { StarBurst() } }
            // Long words shrink rather than push the card off the screen.
            .padding(.horizontal, 12)
            .accessibilityHidden(showsDetails)
            if showsDetails { WonDetails(session: session, record: record, reward: reward) { showsDetails = false } }
        }
        .task { await tellNews() }
    }

    private var title: String {
        if session.scene.game.isSpared { return tr(isLast ? "won.mercy" : "won.spared") }
        if isLast, !session.play.isHard { return tr("won.last") }
        if reward.isBest, !reward.isFirstWin { return tr("won.record") }
        return tr("won.title")
    }

    private func tellNews() async {
        var all: [News] = []
        if let tool = reward.newTool { all.append(.tool(tool)) }
        if reward.levelsUp > 0 { all.append(.level(reward.cookLevel)) }
        if let trick = reward.newTrick { all.append(.trick(trick)) }
        if reward.isNewDish, let dish = reward.dish { all.append(.dish(dish)) }
        news = all
        while !news.isEmpty {
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            news.removeFirst()
        }
    }

    /// What is new, one after the other, and then what was cooked.
    private var middle: some View {
        ZStack {
            switch news.first {
            case .tool(let tool): one(tr("won.newTool", tool.name), id: "new-tool") { Art.image(tool.picture).resizable().scaledToFit() }
            case .level(let level):
                one(tr("won.levelUp", level), id: "level-up") {
                    Image(systemName: "sparkles").resizable().scaledToFit().foregroundStyle(Color.chili).padding(6)
                }
            case .trick(let trick): one(tr("won.newTrick", trick.name), id: "new-trick") { Art.image(trick.picture).resizable().scaledToFit() }
            case .dish(let dish): one("\(tr("won.newDish")): \(dish.name)", id: "dish") { DishPicture(dish: dish) }
            case nil:
                if let dish = reward.dish {
                    one(dish.name, id: "dish") { DishPicture(dish: dish) }
                } else {
                    Image("\((session.level.fish.last?.kind ?? .ro).rawValue)-whole").resizable().scaledToFit().padding(.vertical, 16)
                        .accessibilityHidden(true)
                }
            }
        }
        .animation(calm ? nil : .spring(duration: 0.3, bounce: 0.4), value: news)
    }

    private func one(_ text: String, id: String, @ViewBuilder picture: () -> some View) -> some View {
        VStack(spacing: 4) {
            picture().frame(maxHeight: .infinity)
            Text(text).rounded(.headline, .heavy).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
        }
        // One element, so a picture on its way out still has a name.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier(id)
        .transition(calm ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
        .id(text)
    }

    /// After the last level, a hard one and a hidden one nothing follows.
    @ViewBuilder private var mainButton: some View {
        if hasNext {
            big(tr("button.next"), "arrow.right", id: "next") { model.start(Play(level: session.level.id + 1)) }
        } else {
            HStack(spacing: 12) {
                RoundIcon(name: "arrow.counterclockwise", label: tr("button.retry"), id: "retry", action: retry)
                big(tr("levels.title"), "map.fill", id: "leave") { model.leave(session.play) }
            }
        }
    }

    private func big(_ text: String, _ icon: String, id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Label(text, systemImage: icon).padding(.horizontal, 24) }
            .buttonStyle(ChunkyButton())
            .accessibilityIdentifier(id)
            .padding(.bottom, 5)
    }

    private var earned: some View {
        HStack(spacing: 5) {
            Text(verbatim: "+\(reward.xp.grouped) XP · +\(reward.scales)")
            Art.image("scale").resizable().scaledToFit().frame(width: 20)
        }
        .rounded(.headline, .heavy)
        .accessibilityElement()
        .accessibilityLabel("+\(reward.xp.grouped) XP, \(tr("scales.count", reward.scales))")
        .accessibilityAddTraits(.isStaticText)
    }

    private var share: some View {
        ShareButton(
            picture: ResultPicture(
                title: session.level.secret == nil ? tr("share.won", session.level.id, record.score) : session.level.title,
                detail: tr("share.tally", model.progress.tally.misses, model.progress.tally.worstLosingStreak),
                kind: session.level.fish.last?.kind ?? .ro, stars: reward.stars))
    }
}

/// Three stars that drop in one by one.
private struct StarRow: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let earned: Int
    @State private var isShown = false

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                StarImage(isOn: i < earned)
                    .frame(width: 66, height: 66)
                    .offset(y: i == 1 ? -8 : 4)
                    .scaleEffect(isShown ? 1 : 0.1)
                    .rotationEffect(.degrees(isShown ? 0 : -120))
                    .animation(calm ? nil : .spring(duration: 0.4, bounce: 0.5).delay(0.2 + Double(i) * 0.16), value: isShown)
            }
        }
        .onAppear { isShown = true }
        .accessibilityElement()
        .accessibilityLabel(tr("stars.count", earned, 3))
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("stars")
    }
}

/// What each star takes, and the numbers of this try.
private struct WonDetails: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room
    let session: GameSession
    let record: Record
    let reward: Reward
    let close: () -> Void

    var body: some View {
        let level = session.level
        let earned = level.stars(score: record.score, isServed: session.order.isMet)
        let goals = [tr("goal.win"), level.order.text, tr("goal.score", level.scoreGoal)]
        let used = session.scene.game.techniques
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture(perform: close)
            VStack(spacing: 10) {
                Sides(alignment: .top, spacing: room.isNarrow ? 10 : 24) {
                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(0..<3, id: \.self) { i in
                            line(goals[i]) { StarImage(isOn: earned[i]) }
                        }
                        line(tr("cook.level", reward.cookLevel, model.progress.cook.title)) { Image(systemName: "fork.knife") }
                    }
                    VStack(alignment: .leading, spacing: 7) {
                        line(tr("points.count", record.score)) { Image(systemName: "star.fill") }
                        line(tr("seconds", record.time.tenths)) { Image(systemName: "clock.fill") }
                        line(tr("misses.count", record.misses)) { Image(systemName: "xmark") }
                        ForEach(Technique.allCases.filter { used[$0] != nil }, id: \.self) { technique in
                            line("\(technique.name) ×\(used[technique] ?? 0)") { Image(systemName: technique.icon) }
                        }
                    }
                }
                .scrollsIfNeeded()
                RoundIcon(name: "xmark", label: tr("back"), id: "close", action: close)
            }
            .padding(18)
            .frame(maxWidth: 620)
            .fixedSize(horizontal: true, vertical: false)
            .card()
            .padding(12)
        }
        .accessibilityAddTraits(.isModal)
    }

    private func line(_ text: String, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: 8) {
            icon().frame(width: 26, height: 26).accessibilityHidden(true)
            Text(text).rounded(.headline).lineLimit(1).minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Scrolls only where the words do not fit.
    fileprivate func scrollsIfNeeded() -> some View {
        ViewThatFits(in: .vertical) {
            self
            ScrollView { self }
        }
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

    private var title: String { loss.missing == 1 ? tr("lost.close") : tr("lost.missing", loss.missing) }

    private var card: some View {
        VStack(spacing: 11) {
            Text(title)
                .rounded(.title, .black)
                .foregroundStyle(Color.chili)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("lost")
            if let line = loss.offer ?? loss.line {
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
            if loss.offer != nil {
                Button { retry(true) } label: { Text(tr("button.help")).frame(maxWidth: .infinity) }
                    .buttonStyle(ChunkyButton(color: .cream, ink: .ink))
                    .accessibilityIdentifier("help")
            }
            HStack(spacing: 14) {
                LeaveButton(play: session.play)
                if model.hasTools, !session.play.isHard {
                    RoundIcon(name: "bag.fill", label: tr("prep.tools"), id: "pack") { model.go(to: .prep(session.play)) }
                }
                ShareButton(
                    picture: ResultPicture(
                        title: title, detail: tr("share.tally", model.progress.tally.misses, model.progress.tally.worstLosingStreak),
                        kind: loss.kind, stars: 0))
            }
            .padding(.top, 5)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(width: min(340, room.width - 20))
        .card()
    }
}

// MARK: Sharing

/// Opens the share sheet of iOS. The picture is drawn only then.
private struct ShareButton: View {
    let picture: ResultPicture

    var body: some View {
        ShareLink(item: picture, preview: SharePreview(picture.title, image: Image("\(picture.kind.rawValue)-whole"))) {
            RoundIcon.Face(name: "square.and.arrow.up")
        }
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
