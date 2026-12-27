import GameCore
import SpriteKit
import SwiftUI

struct MenuView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var scene: GameScene?

    /// The first level that is not finished yet, or the last one.
    private var nextLevel: Int {
        Level.all.first { model.progress.best[$0.id] == nil }?.id ?? Level.all.count
    }

    var body: some View {
        GeometryReader { space in
            ZStack {
                Color(Palette.tile).ignoresSafeArea()
                if let scene {
                    SpriteView(scene: scene, options: [.ignoresSiblingOrder, .shouldCullNonVisibleNodes])
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                // Keeps the title readable over the water and the boat.
                LinearGradient(
                    colors: [.black.opacity(0.55), .black.opacity(0.35), .clear], startPoint: .leading,
                    endPoint: UnitPoint(x: 0.5, y: 0.5)
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
                HStack {
                    controls.frame(width: space.size.width * 0.37, alignment: .leading)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 6)
                VStack {
                    HStack {
                        Spacer()
                        RoundIcon(name: "gearshape.fill", label: "Cài đặt") { model.go(to: .settings) }
                    }
                    Spacer()
                }
                .padding(.vertical, 14)
                .padding(.trailing, 6)
            }
            .onAppear {
                // Cá lóc, the hero, keeps slipping past the knife.
                let scene = GameScene(
                    level: Level.all[2], knife: model.progress.knife, calm: calm, seed: .random(in: 0...UInt64.max),
                    role: .attract)
                scene.insets = UIEdgeInsets(space.safeAreaInsets)
                self.scene = scene
            }
            .onChange(of: space.safeAreaInsets) { _, insets in scene?.insets = UIEdgeInsets(insets) }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AppModel.name)
                .font(.system(size: 54, weight: .black, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .foregroundStyle(Color(UIColor(hex: 0xFFD94A)))
                .shadow(color: .ink, radius: 0, x: 0, y: 4)
                .accessibilityAddTraits(.isHeader)
            Button("Chơi màn \(nextLevel)") { model.go(to: .game(nextLevel)) }
                .buttonStyle(ChunkyButton())
                .accessibilityIdentifier("play")
            HStack(spacing: 8) {
                Button("Màn") { model.go(to: .levels) }.accessibilityIdentifier("levels")
                    .accessibilityLabel("Chọn màn")
                Button("Dao") { model.go(to: .knives) }.accessibilityIdentifier("knives")
                    .accessibilityLabel("Chọn dao")
                Button("Sổ cá") { model.go(to: .book) }.accessibilityIdentifier("book")
            }
            .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
        }
    }
}
