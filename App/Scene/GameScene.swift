import GameCore
import SpriteKit

/// Draws a `Game` and turns touches into chops. All rules live in GameCore.
final class GameScene: SKScene {
    enum Role {
        case play
        /// The menu picture: the knife keeps missing and nobody can touch it.
        case attract
    }

    /// Everything one try needs to know.
    struct Setup {
        var level: Level
        var knife = KnifeStyle.thep
        var upgrades = 0
        var kit = Kit()
        var isHard = false
        var isAssisted = false
        var losses = 0
        var guest: Guise?
        var lastTrick: Trick?
        var seenTricks: Set<Trick> = []
        var isFirstFeast = false
        var tools: [Tool] = []
        var calm = false
        var seed = UInt64.random(in: 0...UInt64.max)
        var role = Role.play
    }

    var onEvent: (GameEvent) -> Void = { _ in }
    var onTick: (Game) -> Void = { _ in }
    var onFirstTouch: () -> Void = {}
    /// A long press is ready to become a heavy chop.
    var onCharged: () -> Void = {}
    /// The frame report of the performance test.
    var onMeasured: (String) -> Void = { _ in }
    /// The clock runs only while this is true.
    var isRunning = true {
        didSet { if !isRunning { letGo() } }
    }
    /// Shows a hand that does the right thing at the right moment.
    var showsHand = false
    /// The hand shows where to go on cutting.
    var teachesSlicing = false
    /// The hint is on the screen, and bubbles must keep off it.
    var hasHint = false
    /// The same over the lower edge.
    var hasLowHint = false
    /// The next touch puts this tool on the board and does not chop.
    var armed: Tool?
    /// What the device takes of the window at each side.
    var edges = Edges() {
        didSet { if edges != oldValue { layOut() } }
    }

    private(set) var game: Game
    private let role: Role
    private let calm: Bool
    /// Their buttons need a place beside the board.
    private let hasTools: Bool
    private var autoPlayer: AutoPlayer?

    private let backdrop: SKSpriteNode
    private let ambience = SKNode()
    /// Shakes; `world` inside it holds the layout.
    private let shaker = SKNode()
    private let world = SKNode()
    private let knife = SKNode()
    private let knifeShadow: SKSpriteNode
    private let charge: SKSpriteNode
    private let hand = SKNode()
    private var fishNodes: [Int: FishNode] = [:]
    private var toppingNodes: [Int: SKSpriteNode] = [:]
    private var pieceNodes: [Int: PieceNode] = [:]
    /// The pictures of the fish that are being sliced.
    private var wholes: [Int: FishCut.Whole] = [:]
    private var feastBars: [Int: FeastBar] = [:]
    /// The tools on the board.
    private var props: [Int: SKSpriteNode] = [:]
    private var oil: SKSpriteNode?
    private let handBar = BreathBar(width: 96)
    /// The chop whose cut in the wood is drawn already.
    private var markedChop = -1
    /// Green slime of the okra.
    private var slime: SKSpriteNode?
    private let clang: SKSpriteNode
    private let shard: SKSpriteNode
    private var landings: [SKSpriteNode] = []
    /// The dark around the knife's light.
    private var night: SKSpriteNode?
    private var bubble: (fish: Int, node: SKNode, box: Box, left: Double)?
    private let marks: CutMarks
    private let knifeStyle: KnifeStyle
    private let upgrades: Int
    private var crumbs: [SKSpriteNode] = []
    private var nextCrumb = 0
    private var sparks: [SKSpriteNode] = []
    private var popups: [SKSpriteNode] = []
    /// Counts up when a popup gets new words, so late ones do not show.
    private var popupTurns: [Int] = []
    private var nextPopup = 0
    /// Where they are, until when: a bubble keeps off them.
    private var words: [(box: Box, until: Double, name: String?)] = []
    private let juice: SKSpriteNode
    private let spill: SKSpriteNode
    private let edge: SKSpriteNode
    /// The ways the board shook so far, by strength.
    private var shakes: [CGFloat: SKAction] = [:]
    private var laidOut: (size: CGSize, bench: Bench)?

    private var lastTime: TimeInterval?
    private var ticker = Ticker()
    /// What the finger did since the last frame, and when.
    private var inbox: [(time: TimeInterval, input: Input)] = []
    private var clock = 0.0
    /// Seconds left of the short stop after a hit.
    private var hitStop = 0.0
    /// Seconds left of the slow motion after a near miss.
    private var slowLeft = 0.0
    /// The blade shakes in the board until then.
    private var stuckUntil = 0.0
    private var attractWait = 1.0
    private var nextDance = 0.0
    private var finger: UITouch?
    private var gesture: Gesture?
    private var wasCharged = false
    #if DEBUG
        private var meter = LaunchOptions.current.measures ? FrameMeter() : nil
        /// When to stop for a picture.
        private var freezeAt = Double.infinity
    #endif

    init(_ setup: Setup) {
        game = Game(
            level: setup.level, seed: setup.seed, kit: setup.kit, hard: setup.isHard, assisted: setup.isAssisted,
            losses: setup.losses, guest: setup.guest, lastTrick: setup.lastTrick, seenTricks: setup.seenTricks,
            isFirstFeast: setup.isFirstFeast, tools: setup.tools)
        role = setup.role
        hasTools = !setup.tools.isEmpty
        calm = setup.calm
        if role == .play, LaunchOptions.current.autoPlay {
            autoPlayer = .demo(winning: !LaunchOptions.current.loses, isClumsy: LaunchOptions.current.isClumsy)
        }
        backdrop = SKSpriteNode(texture: Art.texture("\(setup.level.setting.rawValue)-back"))
        knifeShadow = Art.sprite("shadow", width: 56, height: 290)
        charge = Art.sprite("ring", width: 150, height: 150)
        juice = Art.sprite("splat", width: 330, height: 330)
        spill = Art.sprite("spill", width: 960, height: 430)
        edge = Art.sprite("edge", width: 100, height: 100)
        clang = Art.sprite("clang", width: 170, height: 170)
        shard = Art.sprite("parry-shard", width: 46, height: 31)
        marks = CutMarks(wood: setup.level.setting)
        knifeStyle = setup.knife
        upgrades = setup.upgrades
        super.init(size: CGSize(width: 100, height: 100))
        scaleMode = .resizeFill
        backgroundColor = Palette.tile
        build(setup.knife.picture(setup.upgrades))
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Building

    private func build(_ knifePicture: String) {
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
            self.oil = oil
        }
        spill.position = board.position
        spill.zPosition = 1.5
        spill.isHidden = true
        world.addChild(spill)
        juice.zPosition = 38
        juice.isHidden = true
        world.addChild(juice)
        edge.zPosition = 60
        edge.colorBlendFactor = 1
        edge.isHidden = true
        addChild(edge)

        // Everything a chop needs is made now and reused later.
        marks.zPosition = 2
        world.addChild(marks)
        let looks = Set(level.fish.map(\.kind.rawValue) + [game.guest?.look].compactMap { $0 })
        let foods = level.toppings.filter(\.makesPieces).map { "top-\($0.rawValue)" }
        Art.keep(looks.flatMap { ["\($0)-body", "\($0)-tail"] } + ["wound", "graze"] + foods)
        for sprite in [clang, shard] {
            sprite.zPosition = 42
            sprite.isHidden = true
            world.addChild(sprite)
        }
        for _ in 0..<14 {
            let crumb = Art.sprite("crumb", width: 20, height: 13)
            crumb.color = level.setting.woodColor
            crumb.colorBlendFactor = 1
            crumb.zPosition = 34
            crumb.isHidden = true
            world.addChild(crumb)
            crumbs.append(crumb)
        }
        for i in 0..<18 {
            let spark = i % 3 == 0 ? Art.sprite("starYellow", width: 34, height: 34) : Art.sprite("scale", width: 26, height: 26)
            spark.zPosition = 35
            spark.isHidden = true
            world.addChild(spark)
            sparks.append(spark)
        }
        for _ in 0..<8 {
            let popup = SKSpriteNode()
            popup.zPosition = 48
            popup.isHidden = true
            world.addChild(popup)
            popups.append(popup)
            popupTurns.append(0)
        }
        if game.kit.glimpse > 0 || level.toppings.contains(.lemongrass) {
            for _ in 0..<level.atOnce {
                let ring = Art.sprite("ring", width: 74, height: 40)
                ring.zPosition = 3
                ring.isHidden = true
                world.addChild(ring)
                landings.append(ring)
            }
        }
        if level.steamy { addSmoke() }
        if level.isDark {
            let dark = Art.sprite("night", width: 2600, height: 2600)
            dark.zPosition = 39
            world.addChild(dark)
            night = dark
        }

        let picture = Art.sprite(knifePicture, width: 132, height: 350)
        // The centre of the blade is at 66, 110 in the picture.
        picture.anchorPoint = CGPoint(x: 0.5, y: 1 - 110.0 / 350)
        knife.addChild(picture)
        let aim = Art.sprite("aim", width: 40, height: 40)
        aim.zPosition = 0.1
        knife.addChild(aim)
        // Over the blade, where no finger lies.
        handBar.position.y = 128
        handBar.zPosition = 0.2
        knife.addChild(handBar)
        knife.zPosition = 40
        world.addChild(knife)
        knifeShadow.zPosition = 9
        world.addChild(knifeShadow)
        charge.zPosition = 41
        charge.isHidden = true
        world.addChild(charge)

        let picturedHand = Art.sprite("hand", width: 112, height: 140)
        // The finger tip.
        picturedHand.anchorPoint = CGPoint(x: 0.5, y: 0.9)
        hand.addChild(picturedHand)
        hand.zPosition = 50
        hand.isHidden = true
        world.addChild(hand)
        syncToppings(isNew: false)
        #if DEBUG
            for i in 0..<LaunchOptions.current.chops where role == .play {
                let spot = Vec(.random(in: 60...940), .random(in: 50...410))
                let lean = Double.random(in: -0.9...0.9)
                let chop: Chop =
                    switch i % 6 {
                    case 0: Chop(at: spot, force: .heavy)
                    case 1: .slice(from: spot - Vec(150, 40), to: spot + Vec(150, 40))
                    case 2, 3: .angled(from: spot, to: spot + Vec(sin(lean), cos(lean)) * 60)
                    default: Chop(at: spot)
                    }
                marks.cut(chop, at: chop.point, with: knifeStyle, upgrades: upgrades)
            }
        #endif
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
        let window = Vec(size.width, size.height)
        let bench = role == .play ? Bench.play(size: window, edges: edges, hasTools: hasTools) : .menu(size: window, edges: edges)
        world.setScale(bench.scale)
        world.position = CGPoint(x: bench.origin.x, y: bench.origin.y)

        // The kitchen is a square of 1600 and lies around the board. A bigger
        // window shows more of it.
        let fill = max(size.width / 1600, size.height / 1600, bench.scale * 0.82)
        let half = 800 * fill
        let middle = bench.screen(Board.centre).y
        backdrop.size = CGSize(width: 2 * half, height: 2 * half)
        backdrop.position = CGPoint(x: size.width / 2, y: min(half, max(size.height - half, middle)))
        edge.size = CGSize(width: size.width * 1.1, height: size.height * 1.15)
        edge.position = CGPoint(x: size.width / 2, y: size.height / 2)
        if laidOut?.size != size || laidOut?.bench != bench {
            laidOut = (size, bench)
            let board = CGRect(
                origin: world.position, size: CGSize(width: Board.width * bench.scale, height: Board.height * bench.scale))
            Ambience.add(game.level.setting, to: ambience, size: size, board: board, fill: fill, calm: calm)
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
            // Slow motion slows the whole game, the fish as much as the knife.
            let pace = slowLeft > 0 ? 0.3 : 1
            slowLeft -= passed
            let time = passed * pace * LaunchOptions.current.timeScale
            for (at, input) in inbox {
                ticker.add(input, share: (at - lastTime) / max(currentTime - lastTime, 1e-6), of: time)
            }
            inbox = []
            ticker.pass(time)
            while ticker.next(&game) {
                if autoPlayer != nil {
                    let isFresh = !game.hasStarted
                    autoPlayer?.act(on: &game)
                    // Also ends the first hint.
                    if isFresh, game.hasStarted { onFirstTouch() }
                }
                if role == .attract { keepMissing() }
                for event in game.step(Ticker.step) {
                    #if DEBUG
                        let began = CACurrentMediaTime()
                    #endif
                    show(event)
                    #if DEBUG
                        meter?.add(event, CACurrentMediaTime() - began)
                    #endif
                }
            }
            // The last slices still come to rest.
            if game.isOver { game.settle(min(time, 1.0 / 60)) }
            watchBubble(passed)
            onTick(game)
        }
        drawFrame()
        #if DEBUG
            if clock >= freezeAt {
                freezeAt = .infinity
                view?.isPaused = true
                onMeasured("frozen")
            }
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
        attractWait -= Ticker.step
        guard attractWait <= 0, let fish = game.fish.first, fish.phase == .alert else { return }
        attractWait = 2.1
        game.chop(at: fish.position)
    }

    private func drawFrame() {
        for (i, fish) in game.fish.enumerated() {
            node(for: fish).update(fish, knife: game.knife.position, clock: clock, calm: calm, showsLine: role == .play)
            if !landings.isEmpty, !fish.isCut { showLanding(landings[i % landings.count], fish) }
        }
        for topping in game.toppings {
            guard let node = toppingNodes[topping.id] else { continue }
            let old = node.position.x
            node.position = CGPoint(x: topping.position.x, y: topping.position.y)
            // Round ones roll, and their picture nods along.
            if !calm, topping.kind == .cucumber { node.yScale = 1 - 0.12 * abs(sin(topping.position.y * 0.09)) }
            if !calm, topping.kind == .shrimp { node.xScale = topping.position.x < old ? -1 : (topping.position.x > old ? 1 : node.xScale) }
        }
        for piece in game.pieces { pieceNodes[piece.id]?.update(piece) }
        drawProps()
        drawFeasts()
        drawKnife()
        drawEffects()
        gloat()
        moveHand()
    }

    private func node(for fish: Fish) -> FishNode {
        if let node = fishNodes[fish.id] { return node }
        let node = FishNode(kind: fish.kind, guise: fish.guise)
        world.addChild(node)
        fishNodes[fish.id] = node
        return node
    }

    /// Salt, bait and the lid, for as long as they work.
    private func drawProps() {
        oil?.alpha = game.effects.dry > 0 ? 0.25 : 1
        for prop in game.props {
            let node = props[prop.id] ?? add(prop)
            node.alpha = min(1, prop.remaining / 0.8)
        }
        guard props.count > game.props.count else { return }
        for (id, node) in props where !game.props.contains(where: { $0.id == id }) {
            node.removeFromParent()
            props[id] = nil
        }
    }

    private func add(_ prop: Prop) -> SKSpriteNode {
        let node: SKSpriteNode =
            switch prop.tool {
            case .salt: Art.sprite("salt-ring", width: 360, height: 360)
            case .lid: Art.sprite("lid-wall", width: 96, height: 256)
            default: Art.sprite(prop.tool.picture, width: 124, height: 136)
            }
        node.position = CGPoint(x: prop.position.x, y: prop.position.y)
        node.zPosition = prop.tool == .salt ? 3 : 8.7
        world.addChild(node)
        props[prop.id] = node
        if !calm {
            node.setScale(0.3)
            node.run(.sequence([.scale(to: 1.12, duration: 0.12), .scale(to: 1, duration: 0.08)]))
        }
        return node
    }

    /// The towel wipes once over the board.
    private func wipe(at place: Vec) {
        let towel = Art.sprite(Tool.towel.picture, width: 168, height: 120)
        towel.position = CGPoint(x: place.x, y: place.y)
        towel.zPosition = 36
        world.addChild(towel)
        let leave = SKAction.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()])
        guard !calm else { return towel.run(.sequence([.wait(forDuration: 0.4), leave])) }
        let stroke = SKAction.sequence([.moveBy(x: 190, y: 30, duration: 0.16), .moveBy(x: -380, y: -40, duration: 0.26), .moveBy(x: 190, y: 10, duration: 0.14)])
        towel.run(.sequence([stroke, leave]))
    }

    /// The skill "glimpse": a faint ring where the fish wants to land.
    private func showLanding(_ ring: SKSpriteNode, _ fish: Fish) {
        let scent = min(1, game.effects.scent / 0.5)
        ring.isHidden = fish.phase != .alert || fish.fake != nil || (scent <= 0 && game.kit.glimpse <= 0)
        ring.position = CGPoint(x: fish.plan.landing.x, y: fish.plan.landing.y)
        ring.alpha = max(0.6 * game.kit.glimpse, 0.95 * scent)
        ring.color = UIColor(hex: 0xC9F07A)
        ring.colorBlendFactor = scent
    }

    /// The time that is left to slice, over each fish on the board.
    private func drawFeasts() {
        for feast in game.feasts {
            guard let fish = game.fish.first(where: { $0.id == feast.fish }) else { continue }
            let bar = feastBars[feast.fish] ?? FeastBar()
            if bar.parent == nil {
                bar.zPosition = 47
                world.addChild(bar)
                feastBars[feast.fish] = bar
            }
            bar.update(feast, at: fish.position + Vec(0, fish.kind.halfHeight + 46), clock: clock, calm: calm)
        }
        for (id, bar) in feastBars where !game.feasts.contains(where: { $0.fish == id }) {
            bar.removeFromParent()
            feastBars[id] = nil
        }
    }

    private func drawKnife() {
        let state = game.knife.state
        var blade = game.knife.position
        // 1 is up in the air and 0 is on the board.
        var lift: CGFloat = 1
        var turn = 0.0
        let chop = game.knife.chop
        switch state {
        case .ready: break
        case .falling(let remaining, let total):
            lift = max(0, remaining / total)
            turn = chop?.angle ?? 0
            if let chop, chop.force == .slice {
                // Runs along the cut.
                blade = chop.point + chop.reach * (1 - 2 * lift)
                lift *= 0.4
            }
        case .recovering(let remaining, let total):
            let up = 1 - remaining / total
            lift = up
            turn = (chop?.angle ?? 0) * (1 - up)
            if let chop, chop.force == .slice { blade = blade + chop.reach * (1 - up) }
        }
        var sway = 0.0
        if clock < stuckUntil, !calm {
            // Stuck in the wood: it trembles while it comes out.
            sway = sin(clock * 70) * 0.09 * (stuckUntil - clock) / 0.2
            lift = 0
        }
        if let holder = game.fish.first(where: { $0.shaken != nil }) {
            // Between its fins: it follows the finger only a little.
            let pull = blade - holder.position
            blade = holder.position + Vec(0, holder.kind.halfHeight + 26) + pull * (26 / max(26, pull.length))
            lift = 0
        }
        handBar.show(1 - game.knife.tiredness, isShown: role == .play && game.knife.tiredness > 0.02)
        let held = gesture?.charge(at: CACurrentMediaTime()) ?? 0
        let raise = lift + held * 0.7
        knife.position = CGPoint(x: blade.x, y: blade.y + raise * 12)
        knife.setScale(1 + raise * 0.16)
        knife.alpha = state == .ready ? 0.92 : 1
        night?.position = knife.position
        knife.zRotation = -turn + sway
        // Long, and it runs away from the blade as the knife goes up.
        knifeShadow.position = CGPoint(x: blade.x + raise * 40, y: blade.y - 60 - raise * 22)
        knifeShadow.zRotation = -turn - 0.12 * raise
        knifeShadow.alpha = 0.8 - lift * 0.35

        charge.isHidden = held <= 0
        guard held > 0 else {
            wasCharged = false
            return
        }
        charge.position = knife.position
        charge.setScale(1.7 - 0.9 * held)
        charge.alpha = 0.35 + 0.65 * held
        charge.color = held >= 1 ? UIColor(hex: 0xFFD83D) : .white
        charge.colorBlendFactor = 1
        if held >= 1, !wasCharged {
            wasCharged = true
            onCharged()
        }
    }

    private func drawEffects() {
        let effects = game.effects
        func fade(_ left: Double) -> CGFloat { min(1, left / 0.5) }
        spill.isHidden = effects.spill <= 0
        spill.alpha = fade(effects.spill)
        if effects.slime > 0, slime == nil {
            let sprite = Art.sprite("spill", width: 960, height: 430)
            sprite.texture = Art.texture("splat")
            sprite.position = spill.position
            sprite.zPosition = 1.6
            world.addChild(sprite)
            slime = sprite
        }
        slime?.isHidden = effects.slime <= 0
        slime?.alpha = 0.75 * fade(effects.slime)
        juice.isHidden = effects.juice <= 0
        juice.alpha = 0.95 * fade(effects.juice)
        juice.position = CGPoint(x: effects.juiceSpot.x, y: effects.juiceSpot.y)
        let looks: [(Double, UInt32, CGFloat)] = [
            (effects.wild, 0xFF3B1F, 0.75), (effects.cold, 0x8FE3FF, 0.85), (effects.tears, 0xD9F1FF, 1),
            (effects.dry, 0xFFF3DF, 0.5),
        ]
        guard role == .play, let (left, color, strength) = looks.first(where: { $0.0 > 0 }) else {
            edge.isHidden = true
            return
        }
        edge.isHidden = false
        edge.color = UIColor(hex: color)
        edge.alpha = strength * fade(left)
        // Tears: the frame closes in, but the middle stays clear.
        edge.setScale(effects.tears > 0 && !calm ? 0.94 + 0.04 * sin(clock * 3) : 1)
    }

    /// Shows what to do, when it is the right moment to do it.
    private func moveHand() {
        guard LaunchOptions.current.freeze == nil else { return hand.isHidden = true }
        if teachesSlicing, finger == nil, let feast = game.feasts.first,
            let biggest = game.pieces.filter({ $0.stuff.fish == feast.fish }).max(by: { $0.share < $1.share })
        {
            hand.isHidden = false
            hand.position = CGPoint(x: biggest.place.x, y: biggest.place.y)
            hand.setScale(calm ? 1 : 1 + 0.14 * max(0, sin(clock * 3 * .pi)))
            return
        }
        guard showsHand, !game.isOver, finger == nil, let fish = game.fish.first(where: { !$0.isCut }) else {
            hand.isHidden = true
            return
        }
        let beat = (clock * 1.5).truncatingRemainder(dividingBy: 1)
        let spot = CGPoint(x: fish.position.x, y: fish.position.y)
        var place = spot
        var press = calm ? 1 : 1 + 0.14 * max(0, sin(beat * 2 * .pi))
        switch (fish.phase, game.level.teaches) {
        case (.alert, .feint):
            // Rushes at the fish and does not chop.
            let side: CGFloat = spot.x > 500 ? -1 : 1
            place.x += side * (320 - 260 * min(1, beat * 2.2))
            press = 1
        case (.alert, _): break
        case (.dizzy, .angled), (.dizzy, .slice):
            // A swipe across the body.
            let reach: CGFloat = game.level.teaches == .slice ? 130 : 62
            let along = (beat * 2 - 1) * reach
            place.x += -sin(fish.angle) * along
            place.y += cos(fish.angle) * along
            press = 1
        case (.dizzy, .heavy): press = 0.9
        case (.dizzy, _), (.showingOff, _): break
        default:
            hand.isHidden = true
            return
        }
        hand.isHidden = false
        hand.position = place
        hand.setScale(press)
    }

    // MARK: Events

    private func show(_ event: GameEvent) {
        switch event {
        case .chopStarted, .landed, .won, .needsHelp, .technique, .comboLost, .entered, .twoAtOnce, .touched, .cornered, .lost,
            .chopGiven, .orderMet, .orderBroken, .feastBegan, .toolGone:
            break
        case .dodged(let id, _), .startled(let id): fishNodes[id]?.stopActing()
        case .woke(let id): fishNodes[id]?.act(.mimic, clock: clock, calm: calm)
        case .sneezed(let id): fishNodes[id]?.puff()
        case .missed(let point):
            if let chop = game.knife.chop { hitWood(chop, at: point) }
            shake(role == .play ? 5 : 2)
            if role == .play { stuckUntil = clock + 0.2 }
        case .nearly(_, let nearly, let place): show(nearly, at: place)
        case .scratched(let id, let offset, let side):
            fishNodes[id]?.addScar(at: offset, side: side, lean: 0, isDeep: false)
            shake(4)
        case .teased(let id, _, let antic, _):
            if let antic { fishNodes[id]?.act(antic, clock: clock, calm: calm) }
        case .hit(let id, _, let cut):
            stop(0.08)
            shake(11)
            if let node = fishNodes[id] {
                node.stopActing()
                node.addScar(at: cut.offset, side: 0, lean: cut.lean, isDeep: true)
                if let chop = game.knife.chop { marks.cut(chop, at: chop.point, with: knifeStyle, upgrades: upgrades) }
                splash(at: node.position, count: 10)
            }
        case .cut(let id, _):
            stop(0.09)
            shake(9)
            guard let node = fishNodes[id], let fish = game.fish.first(where: { $0.id == id }) else { break }
            // From here on it is slices on the board.
            syncPieces(isNew: true)
            markWood()
            marks.stain("fish", at: fish.position, scale: fish.kind.halfLength / 100)
            splash(at: node.position, count: sparks.count)
        case .scored(let points, let combo, let place):
            let text = combo > 1 ? "+\(points)  ×\(combo)" : "+\(points)"
            pop(text, at: place + Vec(0, pointsHeight(at: place)), size: combo > 1 ? 44 : 38, color: UIColor(hex: 0xFFE14D))
        case .pieceGone(let piece, let parts):
            syncPieces(isNew: true)
            guard !parts.isEmpty else { break }
            markWood()
            shake(3)
            if let id = piece.stuff.fish {
                stop(0.03)
                splash(at: CGPoint(x: piece.middle.x, y: piece.middle.y), count: 4)
                if let fish = game.fish.first(where: { $0.id == id }) {
                    let count = game.pieces.count { $0.stuff.fish == id }
                    pop(tr("feast.slices", count), at: fish.position + Vec(0, fish.kind.halfHeight + 84), size: 44 + 3 * CGFloat(min(count, 8)), color: .white, name: "slices")
                }
            }
        case .notched(let piece):
            shake(3)
            splash(at: CGPoint(x: piece.middle.x, y: piece.middle.y), count: 2)
        case .toppingNotched(let topping):
            shake(4)
            stuckUntil = clock + 0.2
            guard let node = toppingNodes[topping.id] else { break }
            let slit = Art.notch(long: topping.kind.halfHeight * 1.5)
            slit.zPosition = 0.1
            if let point = game.knife.chop?.point {
                slit.position.x = min(max(point.x - topping.position.x, -topping.kind.halfWidth * 0.6), topping.kind.halfWidth * 0.6)
            }
            node.addChild(slit)
            pop(tr("call.hard"), at: topping.position + Vec(0, 70), size: 34, color: .white)
        case .toppingMashed(let topping):
            syncToppings(isNew: true)
            if let stain = topping.kind.stain { marks.stain(stain, at: topping.position, scale: 1.2) }
            splash(at: CGPoint(x: topping.position.x, y: topping.position.y), count: 6)
            pop(tr("call.mashed"), at: topping.position + Vec(0, 60), size: 34, color: .white)
        case .tangled(let id, let topping):
            syncToppings(isNew: true)
            fishNodes[id]?.stopActing()
            pop(tr("call.tangled"), at: topping.position + Vec(0, 90), size: 38, color: .white)
        case .feastSpoiled(let id):
            shake(8)
            stuckUntil = clock + 0.25
            if let fish = game.fish.first(where: { $0.id == id }) {
                pop(tr("feast.spoiled"), at: fish.position + Vec(0, 80), size: 44, color: UIColor(hex: 0xFF9C8A))
            }
        case .served(let id, let plate):
            // One word is enough; the points come on their own.
            if plate.isNeat, let fish = game.fish.first(where: { $0.id == id }) {
                pop(tr("feast.neat"), at: fish.position + Vec(0, -40), size: 40, color: UIColor(hex: 0xC9F07A))
            }
            syncPieces(isNew: true, plate: plate)
        case .trickBegan(let id, _): fishNodes[id]?.stopActing()
        case .foiled(let id, let trick, let place):
            let isSoft = trick == .decoy || trick == .thief
            stop(isSoft ? 0.03 : 0.07)
            shake(isSoft ? 4 : 9)
            stuckUntil = clock + 0.12
            fishNodes[id]?.clash(clock: clock)
            if !isSoft { flash(at: place + Vec(0, 34)) }
            pop(tr("trick.\(trick.rawValue).call"), at: place + Vec(0, 110), size: 42, color: UIColor(hex: 0xFFE14D))
        case .caught(let id):
            stop(0.06)
            shake(6)
            if let fish = game.fish.first(where: { $0.id == id }) {
                pop(tr("trick.clamp.call"), at: fish.position + Vec(0, fish.kind.halfHeight + 110), size: 42, color: UIColor(hex: 0xFFE14D))
            }
        case .clashed(let id, let place, let blow):
            stop(0.06)
            shake(9)
            fishNodes[id]?.clash(clock: clock)
            flash(at: place + Vec(0, 34))
            pop("\(blow)", at: place + Vec(0, 110), size: 54, color: UIColor(hex: 0xFFE14D), name: "blow")
        case .sneakedOff(let id): call("call.sneaked", over: id)
        case .toolPlaced(let tool, let place): if tool == .towel { wipe(at: place) }
        case .toolStolen(_, let id): call("call.stolen", over: id)
        case .nibbled(let id, _): call("call.nibbled", over: id, isGood: true)
        case .stopped(let id, _): call("call.stopped", over: id, isGood: true)
        case .gripped(let id):
            fishNodes[id]?.grip()
            call("call.gripped", over: id, isGood: true)
        case .healed(_, let id): call("call.healed", over: id)
        case .warned(_, let id): call("call.warned", over: id)
        case .adapted(let id, _): fishNodes[id]?.stopActing()
        case .parried(let id, let place):
            stop(0.07)
            shake(9)
            stuckUntil = clock + 0.12
            fishNodes[id]?.clash(clock: clock)
            flash(at: place + Vec(0, 34))
            pop(tr("trick.parry.call"), at: place + Vec(0, 110), size: 42, color: UIColor(hex: 0xFFE14D))
        case .trickBeaten(let id, let trick):
            shake(8)
            guard let node = fishNodes[id] else { break }
            node.stopActing()
            // The blade has just come down, or it was a feint.
            var isBroken = false
            if trick == .parry, case .recovering(let left, let total) = game.knife.state { isBroken = left > total - 0.02 && game.knife.chop?.force == .heavy }
            node.lose(trick, isBroken: isBroken, calm: calm)
            if isBroken { breakBlade(at: node.position) }
        case .toppingCame: syncToppings(isNew: true)
        case .toppingChopped(let topping):
            syncToppings(isNew: true)
            shake(4)
            if let stain = topping.kind.stain { marks.stain(stain, at: topping.position) }
            if topping.kind.isTrap { spill.texture = Art.texture(topping.kind == .egg ? "splat" : "spill") }
            splash(at: CGPoint(x: topping.position.x, y: topping.position.y), count: topping.kind == .golden ? 14 : 5)
        case .ate, .toppingLeft, .toppingStolen: syncToppings(isNew: true)
        case .broke(let topping):
            syncToppings(isNew: true)
            shake(9)
            splash(at: CGPoint(x: topping.position.x, y: topping.position.y), count: 12)
        case .blocked(let topping):
            // It tips when the blade or a fish really hits it.
            shake(6)
            guard !calm, let node = toppingNodes[topping.id] else { break }
            node.run(.sequence([.rotate(toAngle: 0.22, duration: 0.05), .rotate(toAngle: -0.14, duration: 0.08), .rotate(toAngle: 0, duration: 0.08)]))
        case .bossPhase(let id, _):
            syncToppings(isNew: true)
            shake(16)
            if let node = fishNodes[id] { splash(at: node.position, count: sparks.count) }
        case .charging: break
        case .interrupted(let id):
            stop(0.1)
            shake(10)
            if let node = fishNodes[id] { splash(at: node.position, count: 12) }
        case .quake:
            syncToppings(isNew: true)
            shake(22)
        case .spared:
            for node in fishNodes.values where !calm {
                node.run(.sequence([.wait(forDuration: 0.4), .moveBy(x: 0, y: 700, duration: 0.7)]))
            }
        }
        #if DEBUG
            if let wish = LaunchOptions.current.freeze, freezeAt == .infinity {
                switch event {
                case .parried where wish == "parry": freezeAt = clock + 0.22
                case .trickBeaten where wish == "beaten": freezeAt = clock + 0.12
                case .trickBegan(_, let trick) where wish == "trick":
                    // Before the simulated player answers it, but the mitts need a blade.
                    freezeAt = clock + Trick.tell + ([.umbrella, .duel].contains(trick) ? 0.45 : trick == .clamp ? 0.25 : 0.1)
                case .toolPlaced where wish == "tool" && LaunchOptions.current.wants(event, in: game): freezeAt = clock + 0.35
                case .adapted where wish == "adapt" && LaunchOptions.current.wants(event, in: game): freezeAt = clock + 0.6
                case .dodged where wish == "dodge" && LaunchOptions.current.wants(event, in: game): freezeAt = clock + 0.12
                case .toppingCame where wish == "foods" && LaunchOptions.current.wants(event, in: game): freezeAt = clock + 0.5
                case .pieceGone where wish == "slices" && LaunchOptions.current.wants(event, in: game): freezeAt = clock + 0.2
                default: break
                }
            }
        #endif
        onEvent(event)
    }

    /// Red for what a fish does to the player, green for what works.
    private func call(_ key: String, over id: Int, isGood: Bool = false) {
        guard let fish = game.fish.first(where: { $0.id == id }) else { return }
        pop(tr(key), at: fish.position + Vec(0, fish.kind.halfHeight + 60), size: 34, color: UIColor(hex: isGood ? 0xC9F07A : 0xFF9C8A), name: key)
    }

    /// The true distance or time, and a breath of slow motion when it was
    /// really close.
    private func show(_ nearly: Nearly, at place: Vec) {
        guard role == .play else { return }
        let (text, isClose) = nearly.label
        pop(text, at: place + Vec(0, 92), size: isClose ? 46 : 34, color: isClose ? UIColor(hex: 0xFF9C8A) : .white)
        if isClose, !calm { slowLeft = 0.26 }
    }

    /// Everything holds still for a moment, so a hit feels heavy.
    private func stop(_ seconds: Double) {
        guard !calm else { return }
        hitStop = seconds
        world.speed = 0
    }

    /// The blade reached the board: a cut stays, and crumbs of wood fly.
    private func hitWood(_ chop: Chop, at point: Vec) {
        marks.cut(chop, at: point, with: knifeStyle, upgrades: upgrades)
        guard !calm, role == .play else { return }
        for _ in 0..<(chop.force == .heavy ? 9 : 5) {
            let crumb = crumbs[nextCrumb]
            nextCrumb = (nextCrumb + 1) % crumbs.count
            let along = Double.random(in: -45...45)
            crumb.removeAllActions()
            crumb.position = CGPoint(x: point.x + sin(chop.angle) * along, y: point.y + cos(chop.angle) * along)
            crumb.setScale(.random(in: 0.5...1.1))
            crumb.alpha = 1
            crumb.isHidden = false
            let side: CGFloat = Bool.random() ? 1 : -1
            let up = SKAction.moveBy(x: side * .random(in: 14...44), y: .random(in: 30...74), duration: 0.16)
            up.timingMode = .easeOut
            let down = SKAction.moveBy(x: side * .random(in: 10...26), y: .random(in: -70 ... -34), duration: 0.18)
            down.timingMode = .easeIn
            crumb.run(.group([
                .rotate(byAngle: side * .random(in: 3...9), duration: 0.34),
                .sequence([up, down, .fadeOut(withDuration: 0.12), .hide()]),
            ]))
        }
    }

    /// The blade went through something and into the wood below, once a chop.
    private func markWood() {
        guard let chop = game.knife.chop, markedChop != game.chops else { return }
        markedChop = game.chops
        marks.cut(chop, at: chop.point, with: knifeStyle, upgrades: upgrades)
    }

    /// Steel on steel.
    private func flash(at place: Vec) {
        clang.removeAllActions()
        clang.position = CGPoint(x: place.x, y: place.y)
        clang.isHidden = false
        clang.alpha = 1
        clang.setScale(calm ? 1 : 0.4)
        clang.zRotation = calm ? 0 : .random(in: -0.4...0.4)
        let leave = SKAction.sequence([.wait(forDuration: 0.12), .fadeOut(withDuration: 0.16), .hide()])
        clang.run(calm ? leave : .group([.scale(to: 1.15, duration: 0.08), leave]))
        splash(at: clang.position, count: 7)
    }

    /// The front half of the little knife flies off.
    private func breakBlade(at place: CGPoint) {
        flash(at: Vec(place.x, place.y + 30))
        guard !calm else { return }
        shard.removeAllActions()
        shard.position = place
        shard.alpha = 1
        shard.isHidden = false
        let side: CGFloat = place.x < Board.width / 2 ? 1 : -1
        let up = SKAction.moveBy(x: side * 90, y: 170, duration: 0.26)
        up.timingMode = .easeOut
        let down = SKAction.moveBy(x: side * 80, y: -210, duration: 0.3)
        down.timingMode = .easeIn
        shard.run(.group([.rotate(byAngle: side * -14, duration: 0.56), .sequence([up, down, .fadeOut(withDuration: 0.15), .hide()])]))
    }

    // MARK: Toppings

    /// Brings the pictures in line with the game.
    private func syncToppings(isNew: Bool) {
        let live = Set(game.toppings.map(\.id))
        var gone: [SKNode] = []
        for (id, node) in toppingNodes where !live.contains(id) {
            toppingNodes[id] = nil
            gone.append(node)
        }
        for topping in game.toppings where toppingNodes[topping.id] == nil {
            let node = Art.topping(topping.kind)
            node.position = CGPoint(x: topping.position.x, y: topping.position.y)
            node.zPosition = topping.kind.isSolid ? 8.5 : 8
            world.addChild(node)
            toppingNodes[topping.id] = node
            if isNew, !calm {
                node.setScale(0.1)
                node.run(.sequence([.scale(to: 1.15, duration: 0.14), .scale(to: 1, duration: 0.08)]))
            }
            if topping.kind == .golden, !calm {
                node.run(.repeatForever(.sequence([.rotate(toAngle: 0.25, duration: 0.3), .rotate(toAngle: -0.25, duration: 0.3)])))
            }
        }
        syncPieces(isNew: isNew, cut: gone)
    }

    /// `plate`: the slices of fish that are gone went there. `cut`: what is gone
    /// from the board, and stays in sight until its parts are drawn.
    private func syncPieces(isNew: Bool, plate: Feast.Plate? = nil, cut: [SKNode] = []) {
        let left = Set(game.pieces.map(\.id))
        var cut = cut
        for (id, node) in pieceNodes where !left.contains(id) {
            pieceNodes[id] = nil
            if let plate { node.leave(isServed: !plate.isSpoiled, calm: calm) } else { cut.append(node) }
        }
        var fresh: [PieceNode] = []
        for piece in game.pieces where pieceNodes[piece.id] == nil {
            if let id = piece.stuff.fish, wholes[id] == nil, let fish = fishNodes[id] {
                wholes[id] = fish.whole
                cut.append(fish)
            }
            let node = PieceNode(piece, whole: piece.stuff.fish.flatMap { wholes[$0] })
            // Slices of fish lie on top of the vegetables.
            node.zPosition = (piece.stuff.fish == nil ? 7 : 8.6) + CGFloat(piece.id % 90) * 0.01
            world.addChild(node)
            pieceNodes[piece.id] = node
            if isNew, !calm { node.hop(piece.share) }
            fresh.append(node)
        }
        var missing = fresh.count
        if fresh.isEmpty { cut.forEach { $0.removeFromParent() } }
        guard !cut.isEmpty else { return forget() }
        for node in fresh {
            node.onDrawn = {
                missing -= 1
                if missing == 0 { cut.forEach { $0.removeFromParent() } }
            }
        }
        forget()
    }

    /// The whole picture of a fish goes when its last piece is gone.
    private func forget() {
        for id in wholes.keys where !game.pieces.contains(where: { $0.stuff.fish == id }) { wholes[id] = nil }
    }

    // MARK: Words

    /// Says a line in a free place. Returns false when there is none.
    @discardableResult
    func say(_ text: String, _ id: Int) -> Bool {
        let words = Art.bubble(text)
        let size = Vec(words.size.width, words.size.height)
        let covered = self.words.filter { $0.until > clock }.map(\.box)
        guard let fish = game.fish.first(where: { $0.id == id }),
            let box = Bubble.place(size: size, for: id, in: game, hint: hasHint, wish: hasLowHint, words: covered)
        else { return false }
        bubble?.node.removeFromParent()
        let node = SKNode()
        node.position = CGPoint(x: box.centre.x, y: box.centre.y)
        node.zPosition = 45
        node.isHidden = true
        let sprite = SKSpriteNode()
        sprite.size = words.size
        node.addChild(sprite)
        // The tip points at who speaks.
        let away = fish.position - box.centre
        let tip = Art.sprite("tip", width: 40, height: 36)
        let isBelow = abs(away.y) * box.half.x > abs(away.x) * box.half.y
        if isBelow {
            let side: CGFloat = away.y < 0 ? -1 : 1
            tip.position = CGPoint(x: min(max(away.x, 34 - box.half.x), box.half.x - 34), y: side * (box.half.y + 10))
            tip.zRotation = side < 0 ? 0 : .pi
        } else {
            let side: CGFloat = away.x < 0 ? -1 : 1
            tip.position = CGPoint(x: side * (box.half.x + 10), y: 0)
            tip.zRotation = side < 0 ? -.pi / 2 : .pi / 2
        }
        tip.zPosition = 0.1
        node.addChild(tip)
        world.addChild(node)
        #if DEBUG
            if LaunchOptions.current.freeze == "taunt", freezeAt == .infinity, game.elapsed > 3, game.feasts.isEmpty, !fish.isCut {
                freezeAt = clock + 0.45
            }
        #endif
        Painter.paint(words.draw) { [calm] texture in
            sprite.texture = texture
            node.isHidden = false
            guard !calm else { return }
            node.setScale(0.4)
            node.run(.sequence([.scale(to: 1.1, duration: 0.09), .scale(to: 1, duration: 0.06)]))
        }
        bubble = (id, node, box, min(2.2, 0.9 + 0.03 * Double(text.count)))
        return true
    }

    /// The fish on the menu was poked. It says the line and wriggles.
    func tickle(_ text: String?) {
        guard let fish = game.fish.first else { return }
        fishNodes[fish.id]?.act(.dance, clock: clock, calm: calm)
        if let text { say(text, fish.id) }
    }

    /// Points or other short words lie where a call would be.
    func hasWords(low: Bool) -> Bool {
        let place = Box(Vec(Board.width / 2, low ? 48 : Bubble.hint.centre.y), half: Vec(190, 30))
        return words.contains { $0.until > clock && $0.box.touches(place) }
    }

    /// A fish is saying something.
    var isTalking: Bool { bubble != nil }

    func hush() {
        bubble?.node.removeFromParent()
        bubble = nil
    }

    /// A bubble goes when its time is up, or when a fish needs the place.
    private func watchBubble(_ passed: Double) {
        guard let (fish, node, box, left) = bubble else { return }
        guard left > passed, Bubble.isClear(box, in: game, hint: hasHint, wish: hasLowHint) else {
            node.run(.sequence([.fadeOut(withDuration: calm ? 0 : 0.07), .removeFromParent()]))
            bubble = nil
            return
        }
        bubble = (fish, node, box, left - passed)
    }

    /// Points and distances jump up and fade. A new one takes the place of the
    /// last one with the same name, so numbers do not cover each other.
    func pop(_ text: String, at place: Vec, size: CGFloat, color: UIColor, name: String? = nil) {
        guard role == .play else { return }
        let index = nextPopup
        nextPopup = (nextPopup + 1) % popups.count
        for (i, old) in popups.enumerated() where i == index || (name != nil && old.name == name) {
            old.removeAllActions()
            old.isHidden = true
            popupTurns[i] += 1
        }
        popups[index].name = name
        // About as big as the words will be, with the way they jump.
        var box = Box(place + Vec(0, 17), half: Vec(0.3 * Double(size) * Double(text.count), 0.6 * Double(size) + 17))
        // Where it can really be: it never leaves the board at the sides.
        if box.half.x < Board.width / 2 { box.centre.x = (box.half.x...(Board.width - box.half.x)).clamped(box.centre.x) }
        words.removeAll { $0.until <= clock || (name != nil && $0.name == name) }
        // Off what a fish says and off other words: over them, or else below.
        var others = words.map(\.box) + (bubble.map { [$0.box] } ?? [])
        others.sort { $0.centre.y < $1.centre.y }
        let wanted = box.centre.y
        for other in others where other.touches(box) { box.centre.y = other.centre.y + other.half.y + box.half.y }
        if box.centre.y > Board.height {
            box.centre.y = wanted
            for other in others.reversed() where other.touches(box) { box.centre.y = other.centre.y - other.half.y - box.half.y }
        }
        let spot = box.centre - Vec(0, 17)
        words.append((box, clock + 0.75, name))
        let turn = popupTurns[index]
        Painter.paint({ Art.label(text, size: size, color: color) }) { [weak self] texture in
            guard let self, popupTurns[index] == turn else { return }
            jump(popups[index], texture, at: spot)
        }
    }

    /// Over the bar and the number of slices when it is for a fish on the board
    /// that is being sliced, or under the fish when there is no room.
    private func pointsHeight(at place: Vec) -> Double {
        guard let feast = game.feasts.first, let fish = game.fish.first(where: { $0.id == feast.fish }),
            (fish.position - place).length < fish.kind.halfLength
        else { return 70 }
        let over = fish.kind.halfHeight + 138
        return place.y + over < Board.height ? over : -fish.kind.halfHeight - 50
    }

    private func jump(_ popup: SKSpriteNode, _ texture: SKTexture, at place: Vec) {
        popup.texture = texture
        popup.size = texture.size()
        popup.setScale(1)
        let half = popup.size.width / 2
        popup.position = CGPoint(x: min(max(place.x, half), Board.width - half), y: min(place.y, Board.height - 20))
        popup.alpha = 1
        popup.isHidden = false
        let leave = SKAction.sequence([.wait(forDuration: 0.55), .fadeOut(withDuration: 0.2), .hide()])
        guard !calm else { return popup.run(leave) }
        popup.setScale(0.5)
        popup.run(.group([
            .sequence([.scale(to: 1.15, duration: 0.08), .scale(to: 1, duration: 0.06)]),
            .moveBy(x: 0, y: 34, duration: 0.7), leave,
        ]))
    }

    /// Fish scales and stars fly out.
    private func splash(at point: CGPoint, count: Int) {
        guard !calm else { return }
        let turn = Int.random(in: 0..<flights.count)
        for i in 0..<min(count, sparks.count) {
            let spark = sparks[i]
            spark.removeAllActions()
            spark.position = point
            spark.alpha = 1
            spark.zRotation = 0
            spark.isHidden = false
            spark.run(flights[(i * flights.count / count + turn) % flights.count])
        }
    }

    /// The ways a spark can fly, all around. Making them takes longer than
    /// starting them, and a chop needs many at once.
    private let flights: [SKAction] = (0..<36).map { i in
        let angle = Double(i) * 2 * .pi / 36 + .random(in: -0.08...0.08)
        let reach = Double.random(in: 110...230)
        let fly = SKAction.moveBy(x: cos(angle) * reach, y: sin(angle) * reach * 0.75, duration: 0.5)
        fly.timingMode = .easeOut
        return .sequence([
            .group([
                fly, .rotate(byAngle: .random(in: -5...5), duration: 0.5),
                .sequence([.wait(forDuration: 0.25), .fadeOut(withDuration: 0.25)]),
            ]), .hide(),
        ])
    }

    private func shake(_ size: CGFloat) {
        guard !calm else { return }
        shaker.removeAllActions()
        shaker.position = .zero
        let shake =
            shakes[size]
            ?? .sequence([
                .moveBy(x: 0, y: -size, duration: 0.03), .moveBy(x: size * 0.5, y: size * 1.6, duration: 0.04),
                .moveBy(x: -size * 0.8, y: -size, duration: 0.04), .move(to: .zero, duration: 0.05),
            ])
        shakes[size] = shake
        shaker.run(shake)
    }

    /// The fish that is left celebrates behind the card.
    private func gloat() {
        guard game.isLost, !calm, clock >= nextDance, let winner = game.fish.first(where: { !$0.isCut }) else { return }
        nextDance = clock + 1.1
        fishNodes[winner.id]?.act(.dance, clock: clock, calm: false)
    }

    // MARK: Touch

    /// Fingers, a pencil and a mouse all come here. A tap chops there. A drag carries the knife, and lifting the finger
    /// chops. A long press is a heavy chop, a short swipe leans the blade, and
    /// a long one cuts all along the way.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard role == .play, isRunning, finger == nil, let touch = touches.first else { return }
        if !game.hasStarted { onFirstTouch() }
        if let armed {
            // Not a chop: this finger has done its work.
            return inbox.append((touch.timestamp, .use(armed, spot(touch))))
        }
        finger = touch
        gesture = Gesture(at: point(touch), time: touch.timestamp)
        inbox.append((touch.timestamp, .touch(spot(touch))))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger), isRunning else { return }
        // All reports of the finger, also those between two frames.
        for part in event?.coalescedTouches(for: finger) ?? [finger] {
            gesture?.move(to: point(part))
            inbox.append((part.timestamp, .move(spot(part))))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger) else { return }
        self.finger = nil
        defer { gesture = nil }
        guard isRunning, let move = gesture?.end(at: point(finger), time: finger.timestamp), let start = gesture?.start else { return }
        let end = spot(finger)
        let from = board(start)
        let chop: Chop =
            switch move {
            case .tap, .drag: Chop(at: end)
            case .hold: Chop(at: end, force: .heavy)
            case .swipe: .angled(from: from, to: end)
            case .slice: .slice(from: from, to: end)
            }
        inbox.append((finger.timestamp, .chop(chop)))
    }

    /// The game stops or the window changes. A chop that was asked for stays; a
    /// finger that still lies on the screen counts for nothing.
    private func letGo() {
        finger = nil
        gesture = nil
        inbox.removeAll { !$0.input.isDone }
        ticker.forgetMoves()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger) else { return }
        self.finger = nil
        gesture = nil
    }

    /// Where the finger is, in points of the screen.
    private func point(_ touch: UITouch) -> Vec {
        let point = touch.location(in: self)
        return Vec(point.x, point.y)
    }

    /// The same place on the board.
    private func board(_ point: Vec) -> Vec {
        laidOut?.bench.board(point) ?? .zero
    }

    private func spot(_ touch: UITouch) -> Vec { board(point(touch)) }
}

extension ClosedRange where Bound == Double {
    fileprivate func clamped(_ value: Double) -> Double { Swift.min(Swift.max(value, lowerBound), upperBound) }
}

extension Nearly {
    /// "Hụt 2 mm", and whether that was a hair's breadth.
    @MainActor fileprivate var label: (text: String, isClose: Bool) {
        switch self {
        case .gap(let units):
            let gap = max(1, Int((units * Nearly.millimetres).rounded(.up)))
            return (tr("near.gap", gap), gap <= 4)
        case .off(let units):
            let gap = max(1, Int((units * Nearly.millimetres).rounded(.up)))
            return (tr("near.off", gap), gap <= 2)
        case .late(let seconds): return (tr("near.late", seconds.hundredths), seconds <= 0.07)
        case .early(let seconds): return (tr("near.early", seconds.hundredths), seconds <= 0.07)
        }
    }
}

extension Double {
    /// "0,06"; never "0,00".
    @MainActor fileprivate var hundredths: String {
        max(self, 0.01).formatted(.number.precision(.fractionLength(2)).locale(Strings.shared.locale))
    }
}

extension ToppingKind {
    /// What a chop leaves of it on the board, in Cuts.spriteatlas.
    fileprivate var stain: String? {
        switch self {
        case .bowl, .chopsticks, .golden: nil
        default: rawValue
        }
    }
}

extension Setting {
    /// The colour of fresh wood, as in design/cuts.mjs.
    fileprivate var woodColor: UIColor {
        switch self {
        case .home: UIColor(hex: 0xF6D592)
        case .river: UIColor(hex: 0xE6B36C)
        case .stall: UIColor(hex: 0xC98E55)
        case .tet: UIColor(hex: 0xF2B48E)
        case .restaurant: UIColor(hex: 0xFBF1DA)
        }
    }
}
