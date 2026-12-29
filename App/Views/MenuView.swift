import GameCore
import SpriteKit
import SwiftUI

struct MenuView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.room) private var room
    @State private var scene: GameScene?
    @State private var pokes = 0

    var body: some View {
        GeometryReader { space in
            let edges = space.window.edges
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
                    colors: [.black.opacity(0.55), .black.opacity(0.35), .clear],
                    startPoint: room.isTall ? .bottom : .leading, endPoint: UnitPoint(x: 0.5, y: 0.5)
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
                if room.isTall {
                    VStack(spacing: 0) {
                        picture.frame(height: space.size.height * 0.46)
                        fittedControls.frame(maxWidth: 460).padding(.horizontal, 16)
                    }
                } else {
                    HStack {
                        fittedControls.frame(width: Bench.menuColumn(width: space.size.width), alignment: .leading)
                        picture
                    }
                    .padding(.leading, 6)
                }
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
                setup.upgrades = model.progress.cook.upgrades(of: model.progress.knife)
                setup.calm = calm
                setup.role = .attract
                let scene = GameScene(setup)
                scene.edges = edges
                self.scene = scene
            }
            .onChange(of: edges) { _, edges in scene?.edges = edges }
        }
    }

    /// The fish can be poked. A little extra, so VoiceOver skips it.
    private var picture: some View {
        Color.clear.contentShape(.rect).onTapGesture { poke() }.accessibilityHidden(true)
    }

    private var fittedControls: some View {
        ViewThatFits(in: .vertical) {
            controls
            ScrollView { controls }
        }
        .frame(maxHeight: .infinity)
    }

    /// It teases, and now and then lets a clue slip.
    private func poke() {
        pokes += 1
        let progress = model.progress
        let clue = Secret.allCases.first { !progress.hasFound($0) }
        let text = pokes % 3 == 0 ? clue.map { tr("secret.\($0.rawValue).riddle") } : nil
        scene?.tickle(text ?? model.taunt(.loc, .bored, number: 0, isLate: false))
        model.feedback.play(.boing)
        model.feedback.speak(.loc, .laugh)
        if pokes == 5 { model.discover(.tickle) }
    }

    /// The name shrinks on a low screen, so the last row of buttons stays on it.
    private var controls: some View {
        let next = model.progress.nextLevel
        let height = room.isTall ? room.width : room.height
        return VStack(alignment: .leading, spacing: height < 400 ? 12 : 16) {
            // "Cá Lóc" and "Lì Đòn" each stay whole when the name takes two lines.
            Text(AppModel.name.replacing("Cá ", with: "Cá\u{A0}").replacing("Lì ", with: "Lì\u{A0}"))
                .font(.system(size: min(56, height * 0.125), weight: .black, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .foregroundStyle(Color(UIColor(hex: 0xFFD94A)))
                .shadow(color: .ink, radius: 0, x: 0, y: 4)
                .accessibilityAddTraits(.isHeader)
            Button(tr("menu.play", next)) { model.start(Play(level: next)) }
                .buttonStyle(ChunkyButton(big: true))
                .accessibilityIdentifier("play")
            if !model.isBeginner {
                HStack(spacing: 8) {
                    Button(tr("menu.levels")) { model.go(to: .levels) }.accessibilityIdentifier("levels")
                    Button(tr("menu.kitchen")) { model.go(to: .kitchen(model.progress.cook.pointsLeft > 0 ? .skills : .knives)) }
                        .accessibilityValue(model.hasNews ? tr("menu.news") : "")
                        .accessibilityIdentifier("kitchen")
                        .overlay(alignment: .topTrailing) { if model.hasNews { dot } }
                }
                .buttonStyle(ChunkyButton(color: .cream, ink: .ink))
            }
        }
    }

    private var dot: some View {
        Circle().fill(Color.chili).overlay(Circle().strokeBorder(Color.ink, lineWidth: 2.5)).frame(width: 18, height: 18)
            .offset(x: 2, y: -4)
            .accessibilityHidden(true)
    }
}
