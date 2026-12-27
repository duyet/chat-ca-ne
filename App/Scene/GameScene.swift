import GameCore
import SpriteKit

/// Draws a `Game` and turns touches into chops. All rules live in GameCore.
final class GameScene: SKScene {
    var onEvent: (GameEvent) -> Void = { _ in }
    var onTick: (Game) -> Void = { _ in }
    /// The clock runs only while this is true.
    var isRunning = false
    var insets = UIEdgeInsets.zero {
        didSet { if insets != oldValue { layOut() } }
    }

    private(set) var game: Game
    private let calm: Bool
    private let knifeStyle: KnifeStyle
    private var autoPlayer: AutoPlayer?

    /// Shakes; `world` inside it holds the layout.
    private let shaker = SKNode()
    private let world = SKNode()
    private let marks = SKNode()
    private let steam = SKNode()
    private let knife = SKNode()
    private let knifeShadow = SKShapeNode()
    private var background: SKSpriteNode?
    private var fishNodes: [FishNode] = []
    private var lastTime: TimeInterval?
    private var leftover = 0.0
    private var clock = 0.0
    private var finger: UITouch?

    private static let step = 1.0 / 120

    init(level: Level, knife: KnifeStyle, calm: Bool, seed: UInt64) {
        game = Game(level: level, seed: seed)
        self.calm = calm
        knifeStyle = knife
        if LaunchOptions.current.autoPlay { autoPlayer = AutoPlayer(seed: 7) }
        super.init(size: CGSize(width: 100, height: 100))
        scaleMode = .resizeFill
        backgroundColor = Palette.tile
        build()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Building

    private func build() {
        addChild(shaker)
        shaker.addChild(world)
        marks.zPosition = 2
        world.addChild(marks)
        for fish in game.fish {
            let node = FishNode(kind: fish.kind)
            node.update(fish, clock: 0, calm: calm)
            world.addChild(node)
            fishNodes.append(node)
        }
        steam.zPosition = 30
        world.addChild(steam)
        if game.level.steamy { addSteam() }

        let picture = SKSpriteNode(texture: SKTexture(image: KitchenArt.knife(knifeStyle)))
        picture.size = KitchenArt.knifeSize
        picture.anchorPoint = CGPoint(
            x: KitchenArt.bladeCentre.x / KitchenArt.knifeSize.width,
            y: 1 - KitchenArt.bladeCentre.y / KitchenArt.knifeSize.height)
        knife.addChild(picture)
        // The middle of the blade must cross the middle line of the fish.
        let aim = SKShapeNode(circleOfRadius: 9)
        aim.fillColor = Palette.chili
        aim.strokeColor = .white
        aim.lineWidth = 3
        aim.zPosition = 1
        knife.addChild(aim)
        knife.zPosition = 40
        world.addChild(knife)
        knifeShadow.path = CGPath(
            roundedRect: CGRect(x: -13, y: -102, width: 26, height: 204), cornerWidth: 12, cornerHeight: 12, transform: nil)
        knifeShadow.fillColor = .black
        knifeShadow.strokeColor = .clear
        knifeShadow.zPosition = 9
        world.addChild(knifeShadow)
        showKnife()
    }

    private func addSteam() {
        let texture = SKTexture(image: KitchenArt.steam(diameter: 256))
        for i in 0..<6 {
            let cloud = SKSpriteNode(texture: texture)
            cloud.size = CGSize(width: 330, height: 230)
            cloud.alpha = 0.7
            cloud.position = CGPoint(x: 90 + Double(i) * 170, y: i % 2 == 0 ? 150 : 320)
            steam.addChild(cloud)
            guard !calm else { continue }
            let side = i % 2 == 0 ? 130.0 : -130.0
            let drift = SKAction.moveBy(x: side, y: 40, duration: 3.2 + Double(i) * 0.4)
            drift.timingMode = .easeInEaseOut
            cloud.run(.repeatForever(.sequence([drift, drift.reversed()])))
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layOut()
    }

    private func layOut() {
        guard size.width > 200, size.height > 100 else { return }
        // The board stays clear of the notch and below the clock.
        let side = max(insets.left, insets.right, 30) + 12
        let top = max(insets.top, 0) + 58
        let bottom = max(insets.bottom, 12) + 12
        let scale = min((size.width - side * 2) / Board.width, (size.height - top - bottom) / Board.height)
        let board = CGSize(width: Board.width * scale, height: Board.height * scale)
        world.setScale(scale)
        world.position = CGPoint(
            x: (size.width - board.width) / 2, y: bottom + (size.height - top - bottom - board.height) / 2)

        background?.removeFromParent()
        let frame = CGRect(
            x: world.position.x, y: size.height - world.position.y - board.height, width: board.width, height: board.height
        ).insetBy(dx: -10, dy: -8)
        let image = KitchenArt.background(size: size, board: frame, oily: game.level.oily)
        let node = SKSpriteNode(texture: SKTexture(image: image), size: size)
        node.anchorPoint = .zero
        node.zPosition = -10
        addChild(node)
        background = node
    }

    // MARK: Time

    override func update(_ currentTime: TimeInterval) {
        defer { lastTime = currentTime }
        guard let lastTime else { return }
        // A long pause, such as a phone call, does not skip the game forward.
        let passed = min(currentTime - lastTime, 0.05)
        clock += passed
        if isRunning {
            leftover += passed * LaunchOptions.current.timeScale
            while leftover >= Self.step {
                leftover -= Self.step
                autoPlayer?.act(on: &game)
                for event in game.step(Self.step) { show(event) }
            }
            onTick(game)
        }
        for (node, fish) in zip(fishNodes, game.fish) { node.update(fish, clock: clock, calm: calm) }
        showKnife()
    }

    private func showKnife() {
        let point = CGPoint(x: game.knife.position.x, y: game.knife.position.y)
        // 1 is up in the air and 0 is on the board.
        let lift: CGFloat =
            switch game.knife.state {
            case .ready: 1
            case .falling(let remaining): max(0, remaining / Knife.fallTime)
            case .recovering(let remaining): 1 - remaining / Knife.recoverTime
            }
        knife.position = CGPoint(x: point.x, y: point.y + lift * 10)
        knife.setScale(1 + lift * 0.14)
        knife.alpha = lift == 1 ? 0.88 : 1
        knifeShadow.position = CGPoint(x: point.x + lift * 20, y: point.y - lift * 14)
        knifeShadow.alpha = 0.3 - lift * 0.14
    }

    private func show(_ event: GameEvent) {
        switch event {
        case .chopStarted, .landed, .flipped, .won:
            break
        case .dodged(let id, _):
            fishNodes[id].stopDancing()
        case .missed(let point):
            addMark(point)
            shake(4)
        case .teased(let id, .bubble(let roll)):
            addBubble(over: id, text: Self.teases[roll % Self.teases.count])
        case .teased(let id, .dance):
            if calm {
                addBubble(over: id, text: Self.teases[0])
            } else {
                fishNodes[id].dance()
            }
        case .bossHit(let id, let hitsLeft):
            shake(10)
            addBubble(over: id, text: hitsLeft == 2 ? "Ui da! Giỏi đó!" : "Tui giận rồi nha!")
        case .cut(let id, let offset):
            let node = fishNodes[id]
            node.stopDancing()
            let pieces = node.pieces(cutAt: offset, heading: game.fish[id].heading, calm: calm)
            pieces.zPosition = 9
            world.addChild(pieces)
            shake(8)
            if !calm { addStars(at: node.position) }
        }
        onEvent(event)
    }

    // MARK: Effects

    static let teases = [
        "Lêu lêu!", "Hụt rồi nha!", "Dao cùn hả?", "Tui ở đây nè!", "Suýt nữa thôi!",
        "Né đẹp chưa?", "Còn lâu nhé!", "Chặt cái thớt hả?", "Chậm xíu rồi!",
    ]

    private func addMark(_ point: Vec) {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -52))
        path.addQuadCurve(to: CGPoint(x: 0, y: 52), control: CGPoint(x: 5, y: 0))
        path.addQuadCurve(to: CGPoint(x: 0, y: -52), control: CGPoint(x: -5, y: 0))
        let mark = SKShapeNode(path: path)
        mark.fillColor = UIColor(hex: 0x7A4A22)
        mark.strokeColor = UIColor(hex: 0xF7DCA8)
        mark.lineWidth = 1.5
        mark.position = CGPoint(x: point.x, y: point.y)
        marks.addChild(mark)
        if marks.children.count > 24 { marks.children.first?.removeFromParent() }
    }

    private func addBubble(over id: Int, text: String) {
        world.childNode(withName: "bubble\(id)")?.removeFromParent()
        let font = UIFont.systemFont(ofSize: 34, weight: .heavy)
        let rounded = font.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 34) } ?? font
        let label = SKLabelNode(
            attributedText: NSAttributedString(string: text, attributes: [.font: rounded, .foregroundColor: Palette.ink]))
        label.verticalAlignmentMode = .center
        label.zPosition = 1
        let size = CGSize(width: label.frame.width + 44, height: 62)
        let box = SKShapeNode(rectOf: size, cornerRadius: 28)
        box.fillColor = .white
        box.strokeColor = Palette.ink
        box.lineWidth = 4
        box.addChild(label)
        box.name = "bubble\(id)"
        box.zPosition = 45
        let fish = game.fish[id]
        // Above the fish, or below it near the top edge.
        let gap = fish.kind.halfHeight + 62
        let y = fish.position.y + gap > Board.height - 20 ? fish.position.y - gap : fish.position.y + gap
        let half = size.width / 2
        box.position = CGPoint(x: min(max(fish.position.x, half), Board.width - half), y: y)
        world.addChild(box)
        if !calm {
            box.setScale(0.5)
            box.run(.scale(to: 1, duration: 0.1))
        }
        box.run(.sequence([.wait(forDuration: 0.8), .fadeOut(withDuration: 0.15), .removeFromParent()]))
    }

    private func addStars(at point: CGPoint) {
        for i in 0..<10 {
            let star = SKShapeNode(path: FishNode.star(radius: 14))
            star.fillColor = [Palette.lime, UIColor(hex: 0xFFD94A), Palette.chili][i % 3]
            star.strokeColor = .white
            star.lineWidth = 2
            star.position = point
            star.zPosition = 35
            world.addChild(star)
            let angle = Double(i) * .pi / 5
            let fly = SKAction.moveBy(x: cos(angle) * 170, y: sin(angle) * 130, duration: 0.55)
            fly.timingMode = .easeOut
            star.run(.sequence([.group([fly, .rotate(byAngle: 3, duration: 0.55), .fadeOut(withDuration: 0.55)]), .removeFromParent()]))
        }
    }

    private func shake(_ size: CGFloat) {
        guard !calm else { return }
        shaker.removeAllActions()
        shaker.position = .zero
        shaker.run(
            .sequence([
                .moveBy(x: 0, y: -size, duration: 0.03), .moveBy(x: 0, y: size * 1.6, duration: 0.04),
                .move(to: .zero, duration: 0.05),
            ]))
    }

    // MARK: Touch

    /// A tap chops there. A drag carries the knife, and lifting the finger chops.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard finger == nil, let touch = touches.first else { return }
        finger = touch
        if isRunning { game.moveKnife(to: spot(touch)) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger), isRunning else { return }
        game.moveKnife(to: spot(finger))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger) else { return }
        self.finger = nil
        if isRunning { game.chop(at: spot(finger)) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let finger, touches.contains(finger) { self.finger = nil }
    }

    private func spot(_ touch: UITouch) -> Vec {
        let point = touch.location(in: world)
        return Vec(point.x, point.y)
    }
}
