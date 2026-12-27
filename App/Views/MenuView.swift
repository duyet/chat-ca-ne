import GameCore
import SpriteKit
import SwiftUI

struct MenuView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var scene: GameScene?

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
                        RoundIcon(name: "gearshape.fill", label: tr("settings.title"), id: "settings") { model.go(to: .settings) }
                    }
                    Spacer()
                }
                .padding(.vertical, 14)
                .padding(.trailing, 6)
            }
            .onAppear {
                // Cá lóc, the hero, keeps slipping past the knife.
                var setup = GameScene.Setup(level: Level.all[4])
                setup.knife = model.progress.knife
                setup.calm = calm
                setup.role = .attract
                let scene = GameScene(setup)
                scene.insets = UIEdgeInsets(space.safeAreaInsets)
                self.scene = scene
            }
            .onChange(of: space.safeAreaInsets) { _, insets in scene?.insets = UIEdgeInsets(insets) }
        }
    }

    private var controls: some View {
        let next = model.progress.nextLevel
        return VStack(alignment: .leading, spacing: 9) {
            Text(AppModel.name)
                .font(.system(size: 50, weight: .black, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .foregroundStyle(Color(UIColor(hex: 0xFFD94A)))
                .shadow(color: .ink, radius: 0, x: 0, y: 4)
                .accessibilityAddTraits(.isHeader)
            Text(tr("menu.subtitle"))
                .rounded(.subheadline, .heavy)
                .foregroundStyle(.white)
                .shadow(color: .ink, radius: 0, x: 0, y: 2)
            Chip(icon: "flame.fill", text: tr("cook.level", model.progress.cook.level, model.progress.cook.title))
            Button(tr("menu.play", next)) { model.go(to: .game(Play(level: next))) }
                .buttonStyle(ChunkyButton())
                .accessibilityIdentifier("play")
            HStack(spacing: 8) {
                Button(tr("menu.levels")) { model.go(to: .levels) }.accessibilityIdentifier("levels")
                Button(tr("menu.practice")) { model.go(to: .practice) }.accessibilityIdentifier("practice")
            }
            .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
            HStack(spacing: 8) {
                Button(tr("menu.knives")) { model.go(to: .knives) }.accessibilityIdentifier("knives")
                Button(tr("menu.book")) { model.go(to: .book) }.accessibilityIdentifier("book")
            }
            .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
        }
    }
}
