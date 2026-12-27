import GameCore
import SwiftUI

/// A map of the river with an island for each place.
struct LevelsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var isUp = false
    @State private var isHard = false

    /// The picture's size, and the islands' centres from design/map.mjs.
    private static let picture = CGSize(width: 1600, height: 738)
    private static let islands: [(setting: Setting, x: Double, y: Double)] = [
        (.home, 150, 400), (.river, 475, 340), (.stall, 800, 400), (.tet, 1125, 340), (.restaurant, 1450, 400),
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(UIColor(hex: 0x4DB7BF)), Color(UIColor(hex: 0x1F7F95))], startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
            GeometryReader { space in
                let scale = min(space.size.width / Self.picture.width, space.size.height / Self.picture.height)
                map(scale)
                    .frame(width: Self.picture.width * scale, height: Self.picture.height * scale)
                    // A little low, below the title.
                    .position(x: space.size.width / 2, y: space.size.height / 2 + 14)
            }
            VStack {
                HStack {
                    RoundIcon(name: "chevron.left", label: tr("back"), id: "back") { model.go(to: .menu) }
                    Spacer()
                    PageTitle(tr(isHard ? "hard.about" : "levels.title"))
                    Spacer()
                    if model.progress.levelsDone > 0 { hardSwitch }
                    starCount
                }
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

    private var starCount: some View {
        let count = model.progress.stars.values.reduce(0, +)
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
            .frame(minHeight: 44)
            .background(isHard ? Color.chili : Color.cream, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        }
        .accessibilityAddTraits(isHard ? .isSelected : [])
        .accessibilityIdentifier("hard")
    }

    private func map(_ scale: Double) -> some View {
        ZStack(alignment: .topLeading) {
            Image("map").resizable().accessibilityHidden(true)
            ForEach(Self.islands, id: \.setting) { island in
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
        }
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
                if isOpen {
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
        var text = "\(tr("level.number", level.id)), \(level.title)"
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
