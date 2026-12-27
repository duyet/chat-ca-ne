import GameCore
import SpriteKit
import SwiftUI

struct MenuView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var scene: MenuScene?

    /// The first level that is not finished yet, or the last one.
    private var nextLevel: Int {
        Level.all.first { model.progress.best[$0.id] == nil }?.id ?? Level.all.count
    }

    var body: some View {
        ZStack {
            KitchenWall()
            if let scene {
                SpriteView(scene: scene, options: [.allowsTransparency])
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
            HStack {
                VStack(alignment: .leading, spacing: 14) {
                    Text(AppModel.name)
                        .font(.system(size: 68, weight: .black, design: .rounded))
                        .foregroundStyle(Color.cream)
                        .shadow(color: .ink, radius: 0, x: 0, y: 5)
                        .accessibilityAddTraits(.isHeader)
                    Text("Dao vừa hạ, cá đã né!")
                        .rounded(.title3)
                        .foregroundStyle(Color.cream)
                    Button("Chơi màn \(nextLevel)") { model.go(to: .game(nextLevel)) }
                        .buttonStyle(ChunkyButton())
                        .accessibilityIdentifier("play")
                    HStack(spacing: 12) {
                        Button("Chọn màn") { model.go(to: .levels) }
                            .accessibilityIdentifier("levels")
                        Button("Dao") { model.go(to: .knives) }
                            .accessibilityIdentifier("knives")
                    }
                    .buttonStyle(ChunkyButton(color: .cream, ink: .ink))
                }
                Spacer()
            }
            .padding(.leading, 12)
            VStack {
                HStack {
                    Spacer()
                    RoundIcon(name: "gearshape.fill", label: "Cài đặt") { model.go(to: .settings) }
                }
                Spacer()
            }
            .padding(.vertical, 14)
        }
        .onAppear { scene = MenuScene(knife: model.progress.knife, calm: calm) }
    }
}

/// Fish on a board, watching the knife above them.
private final class MenuScene: SKScene {
    private let world = SKNode()
    private let calm: Bool
    private var fish: [(node: FishNode, game: Game)] = []

    init(knife: KnifeStyle, calm: Bool) {
        self.calm = calm
        super.init(size: CGSize(width: 100, height: 100))
        scaleMode = .resizeFill
        backgroundColor = .clear
        addChild(world)
        let places: [(FishKind, Vec)] = [
            (.ho, Vec(330, 330)), (.ro, Vec(130, 110)), (.chep, Vec(370, 90)),
        ]
        for (index, (kind, place)) in places.enumerated() {
            let level = Level(menuFish: kind, at: place)
            let node = FishNode(kind: kind)
            world.addChild(node)
            fish.append((node, Game(level: level, seed: UInt64(index + 3))))
        }
        let blade = SKSpriteNode(texture: SKTexture(image: KitchenArt.knife(knife)))
        blade.size = KitchenArt.knifeSize
        blade.zRotation = 0.5
        blade.position = CGPoint(x: 560, y: 210)
        blade.zPosition = 30
        world.addChild(blade)
        if !calm {
            let swing = SKAction.rotate(byAngle: 0.16, duration: 0.7)
            swing.timingMode = .easeInEaseOut
            blade.run(.repeatForever(.sequence([swing, swing.reversed()])))
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func didChangeSize(_ oldSize: CGSize) {
        guard size.width > 200 else { return }
        let scale = min(size.width * 0.5 / 640, size.height * 0.9 / 440)
        world.setScale(scale)
        world.position = CGPoint(x: size.width - 700 * scale, y: (size.height - 440 * scale) / 2)
    }

    override func update(_ currentTime: TimeInterval) {
        for (node, game) in fish { node.update(game.fish[0], clock: currentTime, calm: calm) }
    }
}
