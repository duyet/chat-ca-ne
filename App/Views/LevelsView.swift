import GameCore
import SwiftUI

/// A map of the river with an island for each place.
struct LevelsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var isUp = false

    /// The picture's size, and the islands' centres from design/map.mjs.
    private static let picture = CGSize(width: 1600, height: 738)
    private static let islands: [(setting: Setting, x: Double, y: Double)] = [
        (.home, 150, 400), (.river, 475, 340), (.stall, 800, 400), (.tet, 1125, 340), (.restaurant, 1450, 400),
    ]

    private var nextLevel: Int? { Level.all.first { model.progress.best[$0.id] == nil }?.id }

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
                    RoundIcon(name: "chevron.left", label: "Quay lại") { model.go(to: .menu) }
                    Spacer()
                    PageTitle("Chọn màn")
                    Spacer()
                    starCount
                }
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
        }
        .onAppear { isUp = !calm }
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
        .accessibilityLabel("\(count) trên \(Level.all.count * 3) sao")
    }

    private func map(_ scale: Double) -> some View {
        ZStack(alignment: .topLeading) {
            Image("map").resizable().accessibilityHidden(true)
            ForEach(Self.islands, id: \.setting) { island in
                let levels = Level.all.filter { $0.setting == island.setting }
                fish(levels, scale).position(x: island.x * scale, y: (island.y - 92) * scale)
                Text(island.setting.name)
                    .rounded(.caption, .heavy)
                    .lineLimit(1)
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Color.cream, in: .capsule)
                    .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 2))
                    .fixedSize()
                    .position(x: island.x * scale, y: (island.y + 186) * scale)
                    .accessibilityHidden(true)
                ForEach(levels) { level in
                    let isFirst = level.id == levels[0].id
                    stop(level, scale)
                        .position(
                            x: (island.x + (isFirst ? -54 : 54)) * scale, y: (island.y + (isFirst ? 88 : 40)) * scale)
                }
            }
        }
    }

    /// The species of the island on its board, dark until the island is open.
    private func fish(_ levels: [Level], _ scale: Double) -> some View {
        let isOpen = model.progress.isUnlocked(level: levels[0].id)
        let kinds = levels[1].fish.map(\.kind)
        return HStack(spacing: -10 * scale) {
            ForEach(kinds, id: \.self) { kind in
                Image("\(kind.rawValue)-whole").resizable().renderingMode(isOpen ? .original : .template).scaledToFit()
            }
        }
        .foregroundStyle(Color.ink.opacity(0.55))
        .frame(width: 170 * scale, height: 96 * scale)
        .accessibilityHidden(true)
    }

    private func stop(_ level: Level, _ scale: Double) -> some View {
        let isOpen = model.progress.isUnlocked(level: level.id)
        let stars = model.progress.stars[level.id] ?? 0
        let isNext = level.id == nextLevel
        let size = max(46, 96 * scale)
        return Button {
            model.go(to: .game(level.id))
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
                if stars > 0 {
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
        var text = "Màn \(level.id), \(level.title)"
        if !isOpen { text += ", chưa mở" }
        if let best = model.progress.best[level.id] {
            text += ", \(stars) sao, nhanh nhất \(best.time.tenths) giây"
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

extension Setting {
    var name: String {
        switch self {
        case .home: "Bếp nhà"
        case .river: "Chợ nổi"
        case .stall: "Quán đêm"
        case .tet: "Bếp Tết"
        case .restaurant: "Nhà hàng"
        }
    }
}
