import GameCore
import SpriteKit

/// Draws a `Game` and turns touches into chops. All rules live in GameCore.
final class GameScene: SKScene {
    enum Role {
        case play
        /// The menu picture: the knife keeps missing and nobody can touch it.
        case attract
    }

    var onEvent: (GameEvent) -> Void = { _ in }
    var onTick: (Game) -> Void = { _ in }
    var onFirstTouch: () -> Void = {}
    /// The frame report of the performance test.
    var onMeasured: (String) -> Void = { _ in }
    /// The clock runs only while this is true.
    var isRunning = true
    /// Shows a hand that taps at the right moment.
    var showsHand = false
    var insets = UIEdgeInsets.zero {
        didSet { if insets != oldValue { layOut() } }
    }

    private(set) var game: Game
    private let role: Role
    private let calm: Bool
    private var autoPlayer: AutoPlayer?

    private let backdrop: SKSpriteNode
    private let ambience = SKNode()
    /// Shakes; `world` inside it holds the layout.
    private let shaker = SKNode()
    private let world = SKNode()
    private let knife = SKNode()
    private let knifeShadow: SKSpriteNode
    private let hand = SKNode()
    private var fishNodes: [FishNode] = []
    private var bubbles: [SKSpriteNode] = []
    private var marks: [SKSpriteNode] = []
    private var nextMark = 0
    private var sparks: [SKSpriteNode] = []
    private var laidOutSize = CGSize.zero

    private var lastTime: TimeInterval?
    private var leftover = 0.0
    private var clock = 0.0
    /// Seconds left of the short stop after a hit.
    private var hitStop = 0.0
    private var attractWait = 1.0
    private var finger: UITouch?
    #if DEBUG
        private var meter = LaunchOptions.current.measures ? FrameMeter() : nil
    #endif

    private static let step = 1.0 / 120

    init(level: Level, knife style: KnifeStyle, calm: Bool, seed: UInt64, role: Role = .play) {
        game = Game(level: level, seed: seed)
        self.role = role
        self.calm = calm
        if role == .play, LaunchOptions.current.autoPlay { autoPlayer = AutoPlayer(seed: 7) }
        let setting = level.setting.rawValue
        backdrop = SKSpriteNode(texture: Art.texture("\(setting)-back"))
        knifeShadow = Art.sprite("shadow", width: 60, height: 250)
        super.init(size: CGSize(width: 100, height: 100))
        scaleMode = .resizeFill
        backgroundColor = Palette.tile
        build(style)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Building

    private func build(_ style: KnifeStyle) {
        let level = game.level
        backdrop.zPosition = -20
        addChild(backdrop)
        ambience.zPosition = 5
        addChild(shaker)
        shaker.addChild(world)
        addChild(ambience)

        let board = Art.sprite("\(level.setting.rawValue)-board", width: 1440, height: 600)
        board.position = CGPoint(x: Board.width / 2, y: Board.height / 2)
        board.zPosition = 0
        world.addChild(board)
        if level.oily {
            let oil = Art.sprite("oil", width: Board.width, height: Board.height)
            oil.position = board.position
            oil.zPosition = 1
            world.addChild(oil)
        }

        // Everything a chop needs is made now and reused later.
        for _ in 0..<20 {
            let mark = Art.sprite("mark", width: 26, height: 118)
            mark.zPosition = 2
            mark.isHidden = true
            world.addChild(mark)
            marks.append(mark)
        }
        for i in 0..<18 {
            let spark = i % 3 == 0 ? Art.sprite("starYellow", width: 34, height: 34) : Art.sprite("scale", width: 26, height: 26)
            spark.zPosition = 35
            spark.isHidden = true
            world.addChild(spark)
            sparks.append(spark)
        }
        for fish in game.fish {
            let node = FishNode(kind: fish.kind)
            world.addChild(node)
            fishNodes.append(node)
            let bubble = SKSpriteNode()
            bubble.zPosition = 45
            bubble.isHidden = true
            world.addChild(bubble)
            bubbles.append(bubble)
        }
        for text in Talk.teases + Talk.bossHits { _ = Art.bubble(text) }
        if level.steamy { addSmoke() }

        let picture = Art.sprite("knife-\(style.rawValue)", width: 132, height: 350)
        // The centre of the blade is at 66, 110 in the picture.
        picture.anchorPoint = CGPoint(x: 0.5, y: 1 - 110.0 / 350)
        knife.addChild(picture)
        let aim = Art.sprite("aim", width: 40, height: 40)
        aim.zPosition = 0.1
        knife.addChild(aim)
        knife.zPosition = 40
        world.addChild(knife)
        knifeShadow.zPosition = 9
        world.addChild(knifeShadow)

        let picturedHand = Art.sprite("hand", width: 112, height: 140)
        // The finger tip.
        picturedHand.anchorPoint = CGPoint(x: 0.5, y: 0.9)
        hand.addChild(picturedHand)
        let ring = Art.sprite("ring", width: 90, height: 90)
        ring.zPosition = -0.1
        hand.addChild(ring)
        hand.zPosition = 50
        hand.isHidden = true
        world.addChild(hand)
        if !calm {
            picturedHand.run(.repeatForever(.sequence([.scale(to: 1.16, duration: 0.32), .scale(to: 1, duration: 0.18), .wait(forDuration: 0.1)])))
            ring.run(.repeatForever(.sequence([
                .group([.scale(to: 0.4, duration: 0), .fadeAlpha(to: 0, duration: 0)]), .wait(forDuration: 0.5),
                .group([.scale(to: 1, duration: 0.1), .fadeAlpha(to: 0.9, duration: 0.05)]),
            ])))
        }
        drawFrame()
    }

    private func addSmoke() {
        for i in 0..<6 {
            let cloud = Art.sprite("smoke", width: 360, height: 270)
            cloud.alpha = 0.62
            cloud.zPosition = 30 + CGFloat(i) * 0.1
            cloud.position = CGPoint(x: 80 + Double(i) * 170, y: i % 2 == 0 ? 140 : 320)
            world.addChild(cloud)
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
        let area: CGRect
        switch role {
        case .play:
            // The board stays clear of the notch and below the clock.
            let side = max(insets.left, insets.right, 30) + 12
            let bottom = max(insets.bottom, 10) + 12
            let top = insets.top + 62
            area = CGRect(x: side, y: bottom, width: size.width - side * 2, height: size.height - top - bottom)
        case .attract:
            let right = max(insets.right, 20) + 8
            area = CGRect(x: size.width * 0.38, y: 20, width: size.width * 0.62 - right, height: size.height - 40)
        }
        let scale = min(area.width / Board.width, area.height / Board.height)
        let board = CGRect(
            x: area.midX - Board.width * scale / 2, y: area.midY - Board.height * scale / 2,
            width: Board.width * scale, height: Board.height * scale)
        world.setScale(scale)
        world.position = board.origin

        // Fills the screen; the picture is 1600 by 738.
        let fill = max(size.width / 1600, size.height / 738)
        backdrop.size = CGSize(width: 1600 * fill, height: 738 * fill)
        backdrop.position = CGPoint(x: size.width / 2, y: size.height / 2)
        if size != laidOutSize {
            laidOutSize = size
            Ambience.add(game.level.setting, to: ambience, size: size, board: board, calm: calm)
        }
    }

    // MARK: Time

    override func update(_ currentTime: TimeInterval) {
        defer { lastTime = currentTime }
        guard let lastTime else { return }
        #if DEBUG
            let began = CACurrentMediaTime()
        #endif
        // A long pause, such as a phone call, does not skip the game forward.
        let passed = min(currentTime - lastTime, 0.05)
        clock += passed
        if hitStop > 0 {
            hitStop -= passed
            if hitStop <= 0 { world.speed = 1 }
        } else if isRunning {
            leftover += passed * LaunchOptions.current.timeScale
            while leftover >= Self.step {
                leftover -= Self.step
                autoPlayer?.act(on: &game)
                if role == .attract { keepMissing() }
                for event in game.step(Self.step) { show(event) }
            }
            onTick(game)
        }
        drawFrame()
        #if DEBUG
            measure(gap: currentTime - lastTime, work: CACurrentMediaTime() - began)
        #endif
    }

    #if DEBUG
        private func measure(gap: Double, work: Double) {
            guard meter != nil, clock > 1 else { return }
            meter?.add(gap: gap, work: work)
            if let report = meter?.report {
                meter = nil
                onMeasured(report + " calm=\(calm ? 1 : 0)")
            }
        }
    #endif

    /// The menu's knife chops at the fish now and then, always too early.
    private func keepMissing() {
        attractWait -= Self.step
        guard attractWait <= 0, game.fish[0].phase == .alert else { return }
        attractWait = 2.1
        game.chop(at: game.fish[0].position)
    }

    private func drawFrame() {
        for i in fishNodes.indices {
            fishNodes[i].update(game.fish[i], clock: clock, calm: calm, showsLine: role == .play)
        }
        let blade = game.knife.position
        // 1 is up in the air and 0 is on the board.
        let lift: CGFloat =
            switch game.knife.state {
            case .ready: 1
            case .falling(let remaining): max(0, remaining / Knife.fallTime)
            case .recovering(let remaining): 1 - remaining / Knife.recoverTime
            }
        knife.position = CGPoint(x: blade.x, y: blade.y + lift * 12)
        knife.setScale(1 + lift * 0.16)
        knife.alpha = lift == 1 ? 0.92 : 1
        knifeShadow.position = CGPoint(x: blade.x + lift * 26, y: blade.y - 40 - lift * 14)
        knifeShadow.alpha = 0.8 - lift * 0.4
        moveHand()
    }

    /// Points at the fish when a tap there is the right thing to do.
    private func moveHand() {
        guard showsHand, !game.isWon, finger == nil, let fish = game.fish.first(where: { !$0.isCut }) else {
            hand.isHidden = true
            return
        }
        switch fish.phase {
        case .alert, .dizzy:
            hand.isHidden = false
            hand.position = CGPoint(x: fish.position.x, y: fish.position.y)
        default:
            hand.isHidden = true
        }
    }

    // MARK: Events

    private func show(_ event: GameEvent) {
        switch event {
        case .chopStarted, .landed, .flipped, .won, .needsHelp:
            break
        case .dodged(let id, _):
            fishNodes[id].stopDancing()
        case .missed(let point):
            addMark(point)
            shake(role == .play ? 4 : 2)
        case .teased(let id, .bubble(let roll)):
            say(Talk.teases[roll % Talk.teases.count], id)
        case .teased(let id, .dance):
            if calm { say(Talk.teases[0], id) } else { fishNodes[id].dance() }
        case .bossHit(let id, let hitsLeft):
            stop(0.08)
            shake(11)
            splash(at: fishNodes[id].position, count: 10)
            say(Talk.bossHits[hitsLeft == 2 ? 0 : 1], id)
        case .cut(let id, let offset):
            stop(0.09)
            shake(9)
            bubbles[id].isHidden = true
            fishNodes[id].split(at: offset, heading: game.fish[id].heading, calm: calm)
            splash(at: fishNodes[id].position, count: sparks.count)
        }
        onEvent(event)
    }

    /// Everything holds still for a moment, so a hit feels heavy.
    private func stop(_ seconds: Double) {
        guard !calm else { return }
        hitStop = seconds
        world.speed = 0
    }

    private func addMark(_ point: Vec) {
        let mark = marks[nextMark]
        nextMark = (nextMark + 1) % marks.count
        mark.position = CGPoint(x: point.x, y: point.y)
        mark.isHidden = false
    }

    private func say(_ text: String, _ id: Int) {
        let bubble = bubbles[id]
        let texture = Art.bubble(text)
        let size = Art.bubbleSize(texture)
        bubble.removeAllActions()
        bubble.texture = texture
        bubble.size = size
        bubble.isHidden = false
        bubble.alpha = 1
        // Above the fish, or below it near the top edge.
        let fish = game.fish[id]
        let gap = fish.kind.halfHeight * 1.3 + 48
        // The hint covers the top edge.
        let y = fish.position.y + gap > Board.height - 50 ? fish.position.y - gap : fish.position.y + gap
        let half = size.width / 2
        bubble.position = CGPoint(x: min(max(fish.position.x, half), Board.width - half), y: y)
        if calm {
            bubble.setScale(1)
        } else {
            bubble.setScale(0.4)
            bubble.run(.sequence([.scale(to: 1.1, duration: 0.09), .scale(to: 1, duration: 0.06)]))
        }
        bubble.run(.sequence([.wait(forDuration: 0.85), .fadeOut(withDuration: 0.15), .hide()]))
    }

    /// Fish scales and stars fly out.
    private func splash(at point: CGPoint, count: Int) {
        guard !calm else { return }
        for i in 0..<count {
            let spark = sparks[i]
            spark.removeAllActions()
            spark.position = point
            spark.alpha = 1
            spark.zRotation = 0
            spark.isHidden = false
            let angle = Double(i) * 2 * .pi / Double(count) + .random(in: -0.2...0.2)
            let reach = Double.random(in: 110...230)
            let fly = SKAction.moveBy(x: cos(angle) * reach, y: sin(angle) * reach * 0.75, duration: 0.5)
            fly.timingMode = .easeOut
            spark.run(
                .sequence([
                    .group([
                        fly, .rotate(byAngle: .random(in: -5...5), duration: 0.5),
                        .sequence([.wait(forDuration: 0.25), .fadeOut(withDuration: 0.25)]),
                    ]), .hide(),
                ]))
        }
    }

    private func shake(_ size: CGFloat) {
        guard !calm else { return }
        shaker.removeAllActions()
        shaker.position = .zero
        shaker.run(
            .sequence([
                .moveBy(x: 0, y: -size, duration: 0.03), .moveBy(x: size * 0.5, y: size * 1.6, duration: 0.04),
                .moveBy(x: -size * 0.8, y: -size, duration: 0.04), .move(to: .zero, duration: 0.05),
            ]))
    }

    // MARK: Touch

    /// A tap chops there. A drag carries the knife, and lifting the finger chops.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard role == .play, isRunning, finger == nil, let touch = touches.first else { return }
        finger = touch
        if !game.hasStarted { onFirstTouch() }
        game.moveKnife(to: spot(touch))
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
