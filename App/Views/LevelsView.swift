import GameCore
import SwiftUI

/// A map of the river with an island for each place.
struct LevelsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.room) private var room
    @State private var isUp = false
    @State private var isHard = false
    @State private var pokes: [Secret: Int] = [:]

    /// A picture from design/map.mjs, and where things lie in it.
    private struct Chart {
        let image: String
        let size: Vec
        let islands: [(setting: Setting, x: Double, y: Double)]
        /// The two hidden levels, in the order of `Level.hidden`.
        let hidden: [Vec]
        let duck: Vec
        let bottle: Vec

        static let wide = Chart(
            image: "map", size: Vec(1600, 738),
            islands: [
                (.home, 150, 400), (.river, 475, 340), (.stall, 800, 400), (.tet, 1125, 340), (.restaurant, 1450, 400),
            ],
            hidden: [Vec(318, 655), Vec(1282, 655)], duck: Vec(640, 672), bottle: Vec(965, 676))
        static let tall = Chart(
            image: "map-tall", size: Vec(900, 1300),
            islands: [
                (.home, 220, 230), (.river, 680, 230), (.stall, 450, 650), (.tet, 220, 1070), (.restaurant, 680, 1070),
            ],
            hidden: [Vec(130, 600), Vec(770, 600)], duck: Vec(130, 740), bottle: Vec(770, 740))
        /// With a smaller map the levels cover each other.
        static let least = 0.41

        /// Where the island of a level is, to begin there when the map scrolls.
        func anchor(level: Int) -> UnitPoint {
            let setting = Level.all.first { $0.id == level }?.setting
            guard let island = islands.first(where: { $0.setting == setting }) else { return .center }
            return UnitPoint(x: island.x / size.x, y: island.y / size.y)
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(UIColor(hex: 0x4DB7BF)), Color(UIColor(hex: 0x1F7F95))], startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
            GeometryReader { space in
                let chart = room.isTall ? Chart.tall : .wide
                // The tall map needs its upper edge, so it begins below the title.
                let title = room.isTall ? (room.isNarrow ? 116.0 : 66) : 0
                let height = space.size.height - title
                let fit = min(space.size.width / chart.size.x, height / chart.size.y)
                let scale = max(fit, Chart.least)
                let picture = map(chart, scale).frame(width: chart.size.x * scale, height: chart.size.y * scale)
                if fit < Chart.least {
                    ScrollView([.horizontal, .vertical], showsIndicators: false) {
                        picture.frame(minWidth: space.size.width, minHeight: height)
                    }
                    .defaultScrollAnchor(chart.anchor(level: model.progress.nextLevel))
                    .padding(.top, title)
                } else {
                    // A little low, below the title.
                    picture.position(x: space.size.width / 2, y: title + height / 2 + (room.isTall ? 0 : 14))
                }
            }
            VStack {
                HStack {
                    RoundIcon(name: "chevron.left", label: tr("back"), id: "back") { model.go(to: .menu) }
                    Spacer()
                    PageTitle(tr(isHard ? "hard.about" : "levels.title"))
                    Spacer()
                    if !room.isNarrow { switches }
                }
                if room.isNarrow { HStack { switches } }
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
        }
        .onAppear {
            isUp = !calm
            isHard = LaunchOptions.current.isHard
        }
    }

    @ViewBuilder private var switches: some View {
        if model.progress.levelsDone > 0 { hardSwitch }
        starCount
    }

    private var starCount: some View {
        let count = model.progress.starCount
        return HStack(spacing: 4) {
            Art.image("starYellow").resizable().scaledToFit().frame(width: 24)
            Text("\(count)/\(Level.all.count * 3)").rounded(.headline, .heavy).monospacedDigit()
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .foregroundStyle(Color.ink)
        .background(Color.cream, in: .capsule)
        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        .accessibilityElement()
        .accessibilityLabel(tr("stars.count", count, Level.all.count * 3))
    }

    /// Lì Đòn: the levels that were won, once more and much nastier.
    private var hardSwitch: some View {
        Button {
            isHard.toggle()
            model.feedback.play(isHard ? .charged : .tap)
        } label: {
            Label(tr("hard.name"), systemImage: isHard ? "flame.fill" : "flame")
            .rounded(.headline, .black)
            .foregroundStyle(isHard ? Color.white : Color.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 45)
            .background(isHard ? Color.chili : Color.cream, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        }
        .accessibilityAddTraits(isHard ? .isSelected : [])
        .accessibilityIdentifier("hard")
    }

    private func map(_ chart: Chart, _ scale: Double) -> some View {
        ZStack(alignment: .topLeading) {
            Image(chart.image).resizable().accessibilityHidden(true)
            ForEach(chart.islands, id: \.setting) { island in
                let levels = Level.all.filter { $0.setting == island.setting }
                fish(levels, scale).position(x: island.x * scale, y: (island.y - 100) * scale)
                Text(tr("setting.\(island.setting.rawValue)"))
                    .rounded(.caption, .heavy)
                    .lineLimit(1)
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Color.cream, in: .capsule)
                    .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 2))
                    .fixedSize()
                    .position(x: island.x * scale, y: (island.y + 222) * scale)
                    .accessibilityHidden(true)
                ForEach(Array(levels.enumerated()), id: \.element.id) { i, level in
                    // Two and two, from the front to the back.
                    stop(level, scale)
                        .position(
                            x: (island.x + (i % 2 == 0 ? -62 : 62)) * scale,
                            y: (island.y + (i < 2 ? 126 : 16)) * scale)
                }
            }
            ForEach(Array(zip(Level.hidden, chart.hidden)), id: \.0.id) { level, place in
                if model.progress.isUnlocked(level: level.id) {
                    stop(level, scale).position(x: place.x * scale, y: place.y * scale)
                }
            }
            driftwood(.duck, picture: "duck", scale).position(x: chart.duck.x * scale, y: chart.duck.y * scale)
            driftwood(.bottle, picture: "bottle", scale).position(x: chart.bottle.x * scale, y: chart.bottle.y * scale)
        }
    }

    /// Something that drifts by. Poking it often enough is a secret.
    private func driftwood(_ secret: Secret, picture: String, _ scale: Double) -> some View {
        let count = pokes[secret] ?? 0
        return Button {
            pokes[secret] = count + 1
            model.feedback.play(.boing, pitch: 1.2 + 0.1 * Float(min(count, 6)))
            if count + 1 >= 3 { model.discover(secret) }
        } label: {
            Art.image(picture).resizable().scaledToFit()
                .frame(width: 84 * scale)
                // 44 points is the least; rounding must not make it 43.99.
                .frame(minWidth: 46, minHeight: 46)
                .rotationEffect(.degrees(isUp ? 7 : -5))
                .animation(isUp ? .easeInOut(duration: 1.6).repeatForever() : nil, value: isUp)
                .phaseAnimator([1, 1.25, 1], trigger: count) { $0.scaleEffect(calm ? 1 : $1) } animation: { _ in .spring(duration: 0.18) }
        }
        .accessibilityLabel(tr("find.\(picture)"))
        .accessibilityIdentifier(picture)
    }

    /// The species of the island on its board, dark until the island is open.
    private func fish(_ levels: [Level], _ scale: Double) -> some View {
        let isOpen = model.progress.isUnlocked(level: levels[0].id)
        var kinds: [FishKind] = []
        for kind in levels.flatMap(\.fish).map(\.kind) where !kinds.contains(kind) { kinds.append(kind) }
        // The last island is the boss's.
        let shown = kinds.contains(.ho) ? [.ho] : Array(kinds.prefix(1))
        return HStack(spacing: -10 * scale) {
            ForEach(shown, id: \.self) { kind in
                Image("\(kind.rawValue)-whole").resizable().renderingMode(isOpen ? .original : .template).scaledToFit()
            }
        }
        .foregroundStyle(Color.ink.opacity(0.55))
        .frame(width: 170 * scale, height: 96 * scale)
        .accessibilityHidden(true)
    }

    private func stop(_ level: Level, _ scale: Double) -> some View {
        let isWon = model.progress.best[level.id] != nil
        let isOpen = isHard ? isWon : model.progress.isUnlocked(level: level.id)
        let isBeaten = model.progress.hard[level.id] != nil
        let stars = isHard ? 0 : model.progress.stars[level.id] ?? 0
        let isNext = !isHard && level.id == model.progress.nextLevel
        // 44 points is the least; rounding must not make it 43.99.
        let size = max(45, 92 * scale)
        return Button {
            model.go(to: .game(Play(level: level.id, isHard: isHard)))
        } label: {
            ZStack {
                Circle().fill(Color.ink).offset(y: 4)
                Circle().fill(isNext ? Color.chili : (isOpen ? Color.cream : Color(UIColor(hex: 0xB9A98F))))
                Circle().strokeBorder(Color.ink, lineWidth: 3)
                if level.secret != nil {
                    Image(systemName: level.isDark ? "moon.stars.fill" : "crown.fill")
                        .font(.system(size: size * 0.42, weight: .heavy)).foregroundStyle(Color.ink)
                } else if isOpen {
                    Text("\(level.id)").font(.system(size: size * 0.44, weight: .black, design: .rounded))
                        .foregroundStyle(isNext ? Color.white : Color.ink)
                } else {
                    Image(systemName: "lock.fill").font(.system(size: size * 0.34, weight: .heavy)).foregroundStyle(Color.ink)
                }
            }
            .frame(width: size, height: size)
            .overlay(alignment: .bottom) {
                if isHard, isBeaten {
                    Image(systemName: "flame.fill").foregroundStyle(Color.chili).offset(y: size * 0.16)
                } else if stars > 0 {
                    HStack(spacing: -3) {
                        ForEach(0..<3, id: \.self) { StarImage(isOn: $0 < stars).frame(width: size * 0.36) }
                    }
                    .fixedSize()
                    .offset(y: size * 0.2)
                }
            }
        }
        .disabled(!isOpen)
        .scaleEffect(isNext && isUp ? 1.1 : 1)
        .animation(isNext && isUp ? .easeInOut(duration: 0.6).repeatForever() : nil, value: isUp)
        .accessibilityLabel(label(level, isOpen: isOpen, stars: stars))
        .accessibilityIdentifier("level-\(level.id)")
    }

    private func label(_ level: Level, isOpen: Bool, stars: Int) -> String {
        var text = level.secret == nil ? "\(level.label), \(level.title)" : level.title
        if !isOpen { text += ", " + tr("level.locked") }
        if let best = (isHard ? model.progress.hard : model.progress.best)[level.id] {
            text += ", " + tr("stars.count", stars, 3) + ", " + tr("points.count", best.score)
        }
        return text
    }
}

/// A yellow star, or the place for one.
struct StarImage: View {
    let isOn: Bool

    var body: some View {
        Art.image("starYellow").resizable().scaledToFit()
            .saturation(isOn ? 1 : 0)
            .brightness(isOn ? 0 : -0.25)
            .accessibilityHidden(true)
    }
}
