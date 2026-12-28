import GameCore
import SpriteKit

/// One fish, put together from a few textures. Sizes are in board units. The
/// picture faces right and is mirrored when the fish turns.
final class FishNode: SKNode {
    private let kind: FishKind
    /// The start of its pictures' names.
    private let look: String
    private let length: CGFloat
    private let high: CGFloat
    private let eyeSpot: CGPoint
    private let eyeRadius: CGFloat

    private let shadow: SKSpriteNode
    private let body = SKNode()
    private let skin: SKSpriteNode
    private let tail: SKSpriteNode
    private let pupil: SKSpriteNode
    private let dizzyEye: SKSpriteNode
    private let lid: SKSpriteNode
    private let tongue: SKSpriteNode
    private let line: SKSpriteNode
    private let aura: SKSpriteNode
    private let sweat: SKSpriteNode
    private let flag: SKSpriteNode
    private let stars: [SKSpriteNode]
    private let zeds: [SKSpriteNode]
    private var hat: SKSpriteNode?
    private var wears: ToppingKind?
    /// The tail half and the head half, to play cut in half.
    private let pieces = SKNode()
    private var halves: [SKSpriteNode] = []
    /// Marks of earlier chops. They stay on the halves too.
    private var scars: [FishCut.Scar] = []
    /// The one open eye when it plays cut in half.
    private let peek: SKSpriteNode
    /// The little knife, once the fish pulled one out.
    private var blade: SKSpriteNode?
    private var isBladeBroken = false
    /// What it uses for its other tricks, made when it is needed.
    private var gear: [String: SKSpriteNode] = [:]
    private var lastTrick: Trick?
    private let breath: BreathBar
    private var badge: SKSpriteNode?
    /// The boss is ready for this way of hitting.
    private var shield: SKNode?
    private var shielded: Technique?
    private var isGripped = false
    /// It just stopped a chop, until then.
    private var clashUntil = 0.0
    private var dances = 0
    private var bend = 0
    /// Show the tongue or slap the tail until then, on the scene's clock.
    private var tongueUntil = 0.0
    private var slapUntil = 0.0

    init(kind: FishKind, guise: Guise? = nil) {
        self.kind = kind
        let look = guise?.look ?? kind.rawValue
        self.look = look
        length = kind.halfLength
        high = kind.halfHeight
        eyeRadius = kind.eyeShare * high
        eyeSpot = CGPoint(x: 0.62 * length, y: 0.28 * high)
        // Every part is drawn on the same canvas, 2.7 by 3.6 half sizes.
        let canvas = CGSize(width: 2.7 * length, height: 3.6 * high)
        func part(_ name: String) -> SKSpriteNode {
            Art.sprite("\(look)-\(name)", width: canvas.width, height: canvas.height)
        }
        shadow = Art.sprite("shadow", width: length * 2, height: high * 1.05)
        tail = part("tail")
        skin = part("body")
        pupil = Art.sprite("pupil", width: eyeRadius * 1.28, height: eyeRadius * 1.28)
        dizzyEye = Art.sprite("eyeDizzy", width: eyeRadius * 2.24, height: eyeRadius * 2.24)
        lid = Art.sprite("lid", width: eyeRadius * 2.3, height: eyeRadius * 2.3)
        tongue = Art.sprite("tongue", width: 40, height: 30)
        line = Art.sprite("line", width: length * 2.2, height: 34)
        aura = Art.sprite("glow", width: length * 3.2, height: high * 4)
        sweat = Art.sprite("sweat", width: 22, height: 30)
        flag = Art.sprite("flag", width: 70, height: 87)
        stars = (0..<3).map { _ in Art.sprite("starYellow", width: 30, height: 30) }
        zeds = (0..<3).map { Art.sprite("zed", width: 22 + CGFloat($0) * 6, height: 22 + CGFloat($0) * 6) }
        peek = Art.sprite("pupil", width: eyeRadius * 1.1, height: eyeRadius * 1.1)
        breath = BreathBar(width: 84)
        super.init()

        if guise == .ghost { alpha = 0.82 }
        shadow.zPosition = -0.5
        addChild(shadow)
        aura.zPosition = -0.4
        aura.colorBlendFactor = 1
        aura.blendMode = .add
        addChild(aura)
        addChild(body)
        tail.position = CGPoint(x: -0.62 * length, y: 0)
        body.addChild(tail)
        skin.zPosition = 0.1
        body.addChild(skin)
        tongue.position = CGPoint(x: 0.98 * length, y: -0.24 * high)
        tongue.zPosition = 0.05
        body.addChild(tongue)
        for (node, z) in [(pupil, 0.2), (dizzyEye, 0.2), (lid, 0.25)] {
            node.position = eyeSpot
            node.zPosition = z
            body.addChild(node)
        }
        lid.color = guise?.skin ?? kind.skin
        lid.colorBlendFactor = 1
        sweat.position = CGPoint(x: 0.36 * length, y: 0.9 * high)
        sweat.zPosition = 0.3
        body.addChild(sweat)
        flag.position = CGPoint(x: 0.95 * length, y: high * 0.8)
        flag.anchorPoint = CGPoint(x: 0.2, y: 0.08)
        flag.zPosition = 0.3
        body.addChild(flag)

        line.zPosition = 0.4
        line.color = UIColor(hex: 0xFFF04A)
        line.colorBlendFactor = 1
        addChild(line)
        for star in stars + zeds {
            star.zPosition = 0.5
            addChild(star)
        }

        breath.position.y = -high - 24
        breath.zPosition = 0.55
        addChild(breath)
        addChild(pieces)
        peek.zPosition = 0.3
        pieces.addChild(peek)
        for node in [aura, tongue, dizzyEye, lid, sweat, flag, line, pieces] { node.isHidden = true }
        for node in stars + zeds { node.isHidden = true }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Moving

    /// How the body looks in one frame.
    private struct Pose {
        var tilt = 0.0
        var wide = 1.0
        var tall = 1.0
        var wag = 0.0
        /// Where the eye looks, from the fish's own side.
        var gaze = CGPoint(x: 0.3, y: 0)
        /// Curls the head and the tail up, or down when negative.
        var curl = 0.0
        var bob = 0.0
        var isDizzy = false
        /// How much of the chance to hit it is left. 0 shows no line.
        var glow = 0.0
        var showsStars = false
        var lid = false
        var blinks = false
        var tongue = false
        var isAway = false
        var isUpsideDown = false
        var sleeps = false
        var waves = false
        var isHalved = false
    }

    /// `calm` is Reduce Motion: the fish keeps its tells but does not wobble.
    func update(_ fish: Fish, knife: Vec, clock: Double, calm: Bool, showsLine: Bool) {
        position = CGPoint(x: fish.position.x, y: fish.position.y)
        zPosition = 10 + CGFloat((Board.height - fish.position.y) / Board.height)
        guard !fish.isCut else { return }
        breath.show(fish.breath, isShown: showsLine && fish.breath < 0.97)
        for node in gear.values { node.isHidden = true }
        mark(fish)
        var pose = Pose()
        pose.wag = calm ? 0 : sin(clock * 6) * 0.14
        let lift = CGFloat(fish.height)

        /// The direction to a point as the fish sees it.
        func look(_ way: Vec, _ far: Double = 0.42) -> CGPoint {
            let size = max(way.length, 1)
            return CGPoint(x: way.x * fish.heading / size * far, y: way.y / size * far)
        }

        switch fish.phase {
        case .cut: return
        case .entering:
            pose.tilt = 0.25
            pose.curl = 0.5
            if !calm { pose.wag = sin(clock * 38) * 0.4 }
        case .alert:
            tell(fish, look, clock, calm, &pose)
        case .pretending(let ruse, _):
            // One open eye follows the knife: that is what gives it away.
            pose.gaze = look(knife - fish.position, 0.45)
            pose.lid = true
            switch ruse {
            case .dizzy:
                pose.showsStars = true
                if !calm { pose.tilt = sin(clock * 9) * 0.08 }
            case .sleep:
                pose.sleeps = true
                if !calm { pose.tall = 1 + sin(clock * 3) * 0.05 }
            case .faint:
                pose.isUpsideDown = true
                pose.tongue = true
            case .surrender:
                pose.waves = true
                if !calm { pose.bob = abs(sin(clock * 7)) * 5 }
            case .halves:
                pose.isHalved = true
            }
        case .dodging(let plan, let from, let elapsed):
            fly(plan, from, elapsed, fish, clock, calm, &pose)
        case .dizzy(let remaining, let total):
            pose.isDizzy = true
            pose.showsStars = true
            pose.glow = remaining / total
            // Lands flat, then springs back.
            if !calm { stagger(total - remaining, clock, &pose) }
        case .showingOff(let remaining, let total):
            pose.lid = true
            pose.gaze = CGPoint(x: -0.3, y: 0.3)
            pose.glow = remaining / total
        case .sulking:
            // Turns its back and shakes it.
            pose.isAway = true
            pose.lid = true
            if !calm { pose.tilt = sin(clock * 24) * 0.06 }
        case .stunned(let remaining):
            pose.isDizzy = true
            if !calm {
                pose.tilt = sin(remaining * 55) * 0.08
                pose.tall = 1 - 0.12 * remaining / Fish.stunTime
            }
        case .charging(let remaining, let total):
            let full = 1 - remaining / total
            pose.gaze = CGPoint(x: 0.35, y: -0.2)
            pose.wide = 1 + 0.1 * full
            pose.tall = 1 + 0.1 * full
            if !calm { pose.tilt = sin(clock * 50) * 0.03 * full }
        case .tricking(let trick, _) where trick != .parry:
            lastTrick = trick
            pose.gaze = look(knife - fish.position, 0.45)
            act(trick, fish, clock, calm, &pose)
        case .tricking:
            lastTrick = .parry
            // Stands up behind its little knife and never lets the big one out of sight.
            pose.gaze = look(knife - fish.position, 0.45)
            pose.lid = true
            pose.tilt = 0.12
            pose.tall = 1.05
            if clock < clashUntil, !calm { pose.tilt += sin(clock * 90) * 0.06 }
        }
        hold(fish, clock: clock, calm: calm)
        if fish.isTired, fish.phase == .alert { pose.tongue = true }
        if clock < tongueUntil { pose.tongue = true }
        if clock < slapUntil, !calm { pose.wag = sin(clock * 30) * 0.7 }
        show(pose, fish, lift: lift, clock: clock, calm: calm)
        line.isHidden = pose.glow == 0 || !showsLine
        glow(fish.phase, clock: clock, calm: calm)
        if case .tricking(let trick, let elapsed) = fish.phase, trick != .parry { equip(trick, elapsed, fish, clock, calm) }
        if case .dizzy = fish.phase { holdTail(fish) } else { isGripped = false }
        wear(fish.loot)
    }

    /// The true tell: the eye looks at the landing spot and the body leans the
    /// way it will leave. For a wrong tell one eye is half closed.
    private func tell(_ fish: Fish, _ look: (Vec, Double) -> CGPoint, _ clock: Double, _ calm: Bool, _ pose: inout Pose) {
        if let fake = fish.fake {
            pose.gaze = look(fake, 0.42)
            pose.lid = true
            pose.tilt = atan2(fake.y, abs(fake.x)) * 0.35
            return
        }
        let way = fish.plan.first.to - fish.position
        pose.gaze = look(fish.plan.landing - fish.position, 0.42)
        switch fish.plan.style {
        case .leap, .vault, .flop:
            // Crouching, ready to jump high.
            pose.gaze = look(way + Vec(0, 160), 0.42)
            pose.wide = 1.08
            pose.tall = 0.82
        case .spin, .roll, .whirl:
            // Winds itself up like a spring.
            pose.curl = 0.7
            pose.tilt = (fish.plan.angle > 0 ? 0.16 : -0.16) * fish.heading
        case .slide, .skid, .surge, .hide:
            pose.tilt = atan2(way.y, abs(way.x)) * 0.6
            pose.wide = 1.07
            pose.tall = 0.95
        case .doubleHop, .chain, .bounce:
            // Bounces on the spot: more than one hop is coming.
            pose.tilt = atan2(way.y, abs(way.x)) * 0.6
            if !calm { pose.bob = abs(sin(clock * 9)) * 6 }
        case .hop, .dive, .dart, .grab:
            pose.tilt = atan2(way.y, abs(way.x)) * 0.6
        }
        guard !calm else { return }
        let idle = idle(clock)
        pose.tilt += idle.tilt
        pose.tall *= idle.tall
        pose.wide *= idle.wide
        pose.bob = max(pose.bob, idle.bob)
        // Each species blinks in its own time.
        pose.blinks = (clock + Double(length) * 0.013).truncatingRemainder(dividingBy: 2.9) < 0.13
    }

    private func fly(
        _ plan: DodgePlan, _ from: Vec, _ elapsed: Double, _ fish: Fish, _ clock: Double, _ calm: Bool, _ pose: inout Pose
    ) {
        let (leg, start, done) = plan.leg(at: max(0, elapsed), from: from)
        let way = leg.to - start
        let grow = min(max(elapsed, 0) / 0.06, 1)
        pose.gaze = CGPoint(x: 0.35, y: 0.1)
        if leg.height == 0 {
            pose.tilt = atan2(way.y, max(abs(way.x), 60))
            pose.wide = 1 + 0.16 * grow
            pose.tall = 1 - 0.12 * grow
        } else {
            // Bent like a bow, head first, away from the blade.
            let steep = min(0.9, 0.25 + leg.height / 260)
            pose.tilt = steep * (1 - 2 * done) * grow
            pose.curl = (1 - 2 * abs(done - 0.5)) * -1.0 - 0.25 * grow
            pose.wide = 1.05
        }
        if plan.style == .roll, !calm { pose.tall = 0.55 + 0.45 * abs(cos(done * 2 * .pi)) }
        if !calm { pose.wag = sin(clock * 38) * 0.4 }
    }

    private func stagger(_ since: Double, _ clock: Double, _ pose: inout Pose) {
        let squash = max(0, 1 - since / 0.16)
        pose.wide = 1 + 0.18 * squash
        pose.tall = 1 - 0.26 * squash
        switch kind {
        case .ro: pose.tilt = sin(clock * 34) * 0.05
        case .loc: pose.tilt = sin(clock * 9) * 0.1
        case .tre: pose.wide *= 1 + sin(clock * 16) * 0.05
        case .chep: pose.bob = max(0, sin(clock * 13)) * 9
        case .ho: pose.tilt = sin(clock * 7) * 0.07
        }
    }

    private func show(_ pose: Pose, _ fish: Fish, lift: CGFloat, clock: Double, calm: Bool) {
        let heading = CGFloat(fish.heading) * (pose.isAway ? -1 : 1)
        pupil.isHidden = pose.isDizzy
        dizzyEye.isHidden = !pose.isDizzy
        lid.isHidden = !pose.lid || pose.isDizzy
        tongue.isHidden = !pose.tongue
        sweat.isHidden = !(fish.mood == .scared || fish.mood == .tired)
        if !sweat.isHidden, !calm {
            let fall = (clock * 1.4).truncatingRemainder(dividingBy: 1)
            sweat.position = CGPoint(x: (0.36 - 0.16 * fall) * length, y: (1.05 - 0.5 * fall) * high)
            sweat.alpha = 1 - fall * fall
        }
        flag.isHidden = !pose.waves
        if pose.waves, !calm { flag.zRotation = sin(clock * 7) * 0.35 }

        // The skin bends; what sits on it moves along.
        bendSkin(Int((pose.curl * 4).rounded()))
        func rise(_ x: CGFloat) -> CGFloat { CGFloat(bend) / 4 * high * 0.5 * (x / length) * (x / length) }
        let eye = CGPoint(x: eyeSpot.x, y: eyeSpot.y + rise(eyeSpot.x))
        pupil.position = CGPoint(x: eye.x + pose.gaze.x * eyeRadius, y: eye.y + pose.gaze.y * eyeRadius)
        pupil.yScale = pose.blinks ? 0.14 : 1
        lid.position = CGPoint(x: eye.x, y: eye.y + eyeRadius * 0.12)
        dizzyEye.position = eye
        if pose.isDizzy, !calm { dizzyEye.zRotation = clock * (kind == .loc || kind == .ho ? 5 : -8) }
        tail.position.y = rise(-0.62 * length)
        tail.zRotation = pose.wag - CGFloat(bend) * 0.12
        tongue.position.y = -0.24 * high + rise(0.98 * length)

        // It grows a little when it is high, as if it came closer.
        let grow = 1 + lift / 520
        body.xScale = heading * pose.wide * grow
        body.yScale = pose.tall * grow * (pose.isUpsideDown ? -1 : 1)
        body.zRotation = pose.tilt * heading + fish.angle
        body.position.x = 0
        body.position.y = lift * 0.62 + pose.bob - (1 - pose.tall) * high * 0.8
        // The shadow stays on the board and lets go of the body.
        shadow.position = CGPoint(x: lift * 0.12, y: -high * 0.78 - lift * 0.1)
        shadow.zRotation = fish.angle
        shadow.setScale(max(0.5, 1 - lift / 420))
        shadow.alpha = max(0.3, 1 - lift / 260)

        // The middle line glows for as long as the fish cannot dodge.
        if pose.glow > 0 {
            line.zRotation = fish.angle
            line.alpha = 0.55 + 0.45 * pose.glow
            line.xScale = 0.35 + 0.65 * pose.glow
            line.yScale = calm ? 1 : 1 + 0.25 * sin(clock * 20)
        }
        for (i, star) in stars.enumerated() {
            star.isHidden = !pose.showsStars
            guard pose.showsStars else { continue }
            let angle = (calm ? 0 : clock * 5) + Double(i) * 2.094
            star.position = CGPoint(
                x: heading * length * 0.4 + cos(angle) * length * 0.42, y: high * 1.25 + sin(angle) * high * 0.22)
            star.setScale(0.85 + 0.2 * sin(angle))
        }
        for (i, zed) in zeds.enumerated() {
            zed.isHidden = !pose.sleeps
            guard pose.sleeps else { continue }
            let rise = calm ? Double(i) / 3 : (clock * 0.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            zed.position = CGPoint(x: heading * length * (0.7 + 0.35 * rise), y: high * (0.8 + 1.3 * rise))
            zed.alpha = sin(.pi * min(0.95, rise + 0.05))
        }
        playHalved(pose.isHalved, heading: heading, gaze: pose.gaze)
    }

    /// Lies there in two halves, with a gap, and one eye open.
    private func playHalved(_ isHalved: Bool, heading: CGFloat, gaze: CGPoint) {
        body.isHidden = isHalved
        pieces.isHidden = !isHalved
        guard isHalved else { return }
        pieces.xScale = heading
        if halves.isEmpty {
            halves = FishCut.halves(of: kind, look: look, offset: 0.05, scars: scars)
            for (i, half) in halves.enumerated() {
                half.zPosition = CGFloat(i) * 0.1
                pieces.addChild(half)
            }
        }
        halves[0].position = CGPoint(x: -0.08 * length, y: -5)
        halves[1].position = CGPoint(x: 0.12 * length, y: 5)
        halves[1].zRotation = -0.08
        peek.isHidden = false
        peek.position = CGPoint(x: eyeSpot.x + 0.14 * length + gaze.x * eyeRadius, y: eyeSpot.y + gaze.y * eyeRadius)
    }

    /// The boss glows before it shakes the board, and flashes when a chop
    /// would stop it.
    private func glow(_ phase: FishPhase, clock: Double, calm: Bool) {
        guard case .charging(let remaining, let total) = phase else {
            aura.isHidden = true
            return
        }
        aura.isHidden = false
        let isFlash = remaining <= Fish.flashTime
        aura.color = isFlash ? .white : UIColor(hex: 0xFF7A1F)
        aura.alpha = isFlash && !calm ? 0.65 + 0.35 * sin(clock * 34) : 0.35 + 0.5 * (1 - remaining / total)
    }

    private static let grids: [SKWarpGeometryGrid] = (-6...6).map { step in
        // Four columns are enough for one curve. The canvas is 2.7 half
        // lengths wide and 3.6 half heights high.
        let columns = 6
        let source = (0...1).flatMap { row in (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row)) } }
        let bent = source.map { point in
            let x = (point.x - 0.5) * 2.7
            return SIMD2(point.x, point.y + Float(step) / 4 * 0.5 * x * x / 3.6)
        }
        return SKWarpGeometryGrid(columns: columns, rows: 1, sourcePositions: source, destinationPositions: bent)
    }

    private func bendSkin(_ step: Int) {
        let step = min(max(step, -6), 6)
        guard step != bend else { return }
        bend = step
        skin.warpGeometry = step == 0 ? nil : Self.grids[step + 6]
    }

    /// A stolen topping makes a fine hat.
    private func wear(_ loot: ToppingKind?) {
        guard loot != wears else { return }
        wears = loot
        hat?.removeFromParent()
        hat = nil
        guard let loot else { return }
        let sprite = Art.topping(loot)
        sprite.setScale(kind == .ro ? 0.75 : 0.9)
        sprite.position = CGPoint(x: 0.5 * length, y: high * (kind == .ho ? 1.75 : 1.2))
        sprite.zRotation = -0.2
        sprite.zPosition = 0.35
        body.addChild(sprite)
        hat = sprite
    }

    /// Small moves while it waits. They are far smaller than a tell, and every
    /// third spell the fish just breathes.
    private func idle(_ clock: Double) -> (tilt: Double, wide: Double, tall: Double, bob: Double) {
        let breath = sin(clock * 5) * 0.015
        let spell = Int(clock / 2.2) % 3
        guard spell > 0 else { return (sin(clock * 5) * 0.02, 1, 1 + breath, 0) }
        let first = spell == 1
        switch kind {
        case .ro:
            // Cannot keep still: patters, then shivers.
            return first ? (0, 1, 1 + breath, abs(sin(clock * 11)) * 6) : (sin(clock * 26) * 0.025, 1, 1, 0)
        case .loc:
            // Lazy: a slow sway, then a long stretch.
            return first ? (sin(clock * 2.4) * 0.05, 1, 1, 0) : (0, 1.03 + sin(clock * 2.8) * 0.03, 0.98, 0)
        case .tre:
            return first ? (sin(clock * 6) * 0.045, 1, 1, 0) : (0, 1 + sin(clock * 9) * 0.02, 1 - sin(clock * 9) * 0.03, 0)
        case .chep:
            // Proud: puffs up, then bounces.
            return first ? (0.02, 1.02, 1.04 + sin(clock * 3) * 0.03, 0) : (0, 1, 1 + breath, abs(sin(clock * 5)) * 7)
        case .ho:
            return first ? (sin(clock * 1.8) * 0.03, 1, 1 + sin(clock * 3.6) * 0.02, 0) : (-0.03, 1.02, 1.02 + breath, 0)
        }
    }

    // MARK: Making fun

    /// Says it without words. Only scale and rotation of the whole node:
    /// `update` sets the rest.
    func act(_ antic: Antic, clock: Double, calm: Bool) {
        switch antic {
        case .tongue, .munch: tongueUntil = clock + 0.9
        case .slap: slapUntil = clock + 0.7
        default: break
        }
        guard !calm, action(forKey: "antic") == nil else { return }
        func pose(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat, _ time: Double) -> SKAction {
            .group([.scaleX(to: x, y: y, duration: time), .rotate(toAngle: angle, duration: time)])
        }
        let rest = pose(1, 1, 0, 0.08)
        let move: SKAction
        switch antic {
        case .slap:
            move = .repeat(.sequence([pose(1.03, 0.94, 0.06, 0.07), pose(1, 1.04, -0.04, 0.07)]), count: 4)
        case .turn:
            // Its back, and a good shake of it.
            move = .sequence([
                pose(-1, 1, 0, 0.14), pose(-1, 1.08, 0.14, 0.08), pose(-1, 1.08, -0.14, 0.08), pose(-1, 1.08, 0.14, 0.08),
                pose(-1, 1.08, -0.14, 0.08), pose(1, 1, 0, 0.14),
            ])
        case .yawn:
            move = .sequence([pose(1.04, 1.2, 0.16, 0.35), .wait(forDuration: 0.15), pose(1.02, 0.9, -0.03, 0.2)])
        case .faint:
            // Falls over, lies still, peeks.
            move = .sequence([pose(1, -1, 0.3, 0.16), pose(1, -1, 0, 0.08), .wait(forDuration: 0.5), pose(1.05, 1.1, 0, 0.14)])
        case .dance:
            move = dance(pose, rest)
        case .tongue:
            move = .repeat(.sequence([pose(1.06, 0.96, 0.1, 0.08), pose(1, 1.04, -0.06, 0.08)]), count: 3)
        case .mimic:
            // Up, up, and down like a knife that hits nothing.
            move = .repeat(.sequence([pose(0.94, 1.16, 0.35, 0.18), pose(1.1, 0.82, -0.05, 0.06), .wait(forDuration: 0.08)]), count: 2)
        case .munch:
            move = .repeat(.sequence([pose(1.04, 0.92, 0, 0.07), pose(1, 1.03, 0, 0.07)]), count: 4)
        }
        run(.sequence([move, rest]), withKey: "antic")
    }

    /// Each species has two dances and takes turns.
    private func dance(_ pose: (CGFloat, CGFloat, CGFloat, Double) -> SKAction, _ rest: SKAction) -> SKAction {
        let wiggle = SKAction.repeat(.sequence([pose(1, 1.12, 0.2, 0.08), pose(1, 0.9, 0, 0.08), pose(1, 1.12, -0.2, 0.08), rest]), count: 2)
        let puffUp = SKAction.sequence([pose(1.2, 1.25, 0, 0.18), pose(1.2, 1.25, 0.06, 0.05), pose(1.2, 1.25, -0.06, 0.05), pose(0.92, 0.88, 0, 0.1)])
        let nod = SKAction.repeat(.sequence([pose(1, 1, 0.24, 0.14), pose(1, 1, -0.1, 0.12)]), count: 2)
        let roll = SKAction.sequence([.rotate(byAngle: 2 * .pi, duration: 0.42), .rotate(toAngle: 0, duration: 0)])
        let laugh = SKAction.repeat(.sequence([pose(1.05, 0.88, 0, 0.06), pose(0.97, 1.08, 0, 0.06)]), count: 4)
        let mine =
            switch kind {
            case .ro: [wiggle, roll]
            case .loc: [laugh, wiggle]
            case .tre: [roll, nod]
            case .chep: [puffUp, nod]
            case .ho: [laugh, puffUp]
            }
        dances += 1
        return mine[dances % 2]
    }

    func stopActing() {
        removeAction(forKey: "antic")
        zRotation = 0
        setScale(1)
        tongueUntil = 0
        slapUntil = 0
    }

    // MARK: The little knife

    private func hold(_ fish: Fish, clock: Double, calm: Bool) {
        var drawn = 0.0
        if case .tricking(.parry, let elapsed) = fish.phase { drawn = min(1, elapsed / (Trick.tell * 0.7)) }
        guard drawn > 0 || (fish.isStumped && lastTrick == .parry) else {
            blade?.isHidden = true
            return
        }
        let blade = blade ?? makeBlade()
        blade.isHidden = false
        // From behind its back up in front of its head.
        let out = calm ? 1 : drawn * (2 - drawn)
        if fish.isStumped {
            blade.zRotation = -0.5
            blade.position = CGPoint(x: 0.98 * length, y: -0.3 * high)
        } else {
            let clash = clock < clashUntil && !calm ? sin(clock * 90) * 0.12 : 0
            blade.zRotation = -0.9 + 2.0 * out + clash
            blade.position = CGPoint(x: (0.55 + 0.35 * out) * length, y: (0.1 + 0.5 * out) * high)
        }
        blade.setScale(0.4 + 0.6 * (fish.isStumped ? 1 : out))
    }

    private func makeBlade() -> SKSpriteNode {
        let sprite = Art.sprite("parry-knife", width: 110, height: 44)
        // It is held by the handle.
        sprite.anchorPoint = CGPoint(x: 0.18, y: 0.5)
        sprite.zPosition = 0.4
        body.addChild(sprite)
        blade = sprite
        return sprite
    }

    /// The big knife met the little one.
    func clash(clock: Double) { clashUntil = clock + 0.3 }

    /// A heavy chop snapped it. Otherwise it only hangs there, useless. What it
    /// held for another trick flies off.
    func lose(_ trick: Trick, isBroken: Bool, calm: Bool) {
        if trick != .parry { toss(trick.picture, calm: calm) }
        guard isBroken, !isBladeBroken else { return }
        isBladeBroken = true
        (blade ?? makeBlade()).texture = Art.texture("parry-broken")
    }

    // MARK: The other tricks

    /// How it holds itself while it does one.
    private func act(_ trick: Trick, _ fish: Fish, _ clock: Double, _ calm: Bool, _ pose: inout Pose) {
        switch trick {
        case .parry: break
        case .umbrella:
            pose.lid = true
            if !calm { pose.tilt = sin(clock * 3) * 0.1 }
        case .lid: pose.tall = 0.9
        case .decoy:
            // Beside the toy it whistles as if nothing had happened.
            pose.lid = true
            pose.gaze = CGPoint(x: 0, y: 0.4)
        case .boat: if !calm { pose.bob = sin(clock * 5) * 4 }
        case .clamp:
            pose.tilt = 0.1
            if fish.shaken != nil, !calm { pose.tilt += sin(clock * 30) * 0.05 }
        case .thief:
            pose.lid = true
            if !calm { pose.tilt = sin(clock * 6) * 0.08 }
        case .rope: pose.tall = fish.height > 5 ? 1.08 : 0.92
        case .phone:
            pose.gaze = CGPoint(x: 0.1, y: 0.42)
            pose.tilt = 0.08
        case .whistle:
            pose.lid = true
            pose.tilt = 0.14
            pose.tall = 1.06
        case .banner:
            pose.isAway = true
            if !calm { pose.bob = abs(sin(clock * 8)) * 12 }
        case .duel:
            pose.lid = true
            pose.tilt = 0.1
            if clock < clashUntil, !calm { pose.tilt += sin(clock * 90) * 0.06 }
        }
    }

    /// One thing that it uses, shown for this frame.
    private func show(_ name: String, _ width: CGFloat, _ height: CGFloat, id: String? = nil, z: CGFloat = 0.4) -> SKSpriteNode {
        let id = id ?? name
        if let node = gear[id] {
            node.isHidden = false
            return node
        }
        let node = Art.sprite(name, width: width, height: height)
        node.zPosition = z
        addChild(node)
        gear[id] = node
        return node
    }

    /// Draws what it holds. In the first moment it comes out: that is the tell.
    private func equip(_ trick: Trick, _ elapsed: Double, _ fish: Fish, _ clock: Double, _ calm: Bool) {
        let drawn = min(1, elapsed / (Trick.tell * 0.7))
        let out = CGFloat(calm ? 1 : drawn * (2 - drawn))
        let since = elapsed - Trick.tell
        let head = CGFloat(fish.heading)
        let up = CGFloat(fish.height) * 0.62
        let wave = calm ? 0 : CGFloat(sin(clock * 6))
        switch trick {
        case .parry: break
        case .umbrella:
            let node = show("trick-umbrella", 240, 210)
            node.position = CGPoint(x: head * 0.15 * length, y: up + 0.5 * high + 92 * out)
            node.setScale(0.3 + 0.7 * out)
            node.zRotation = wave * 0.08
        case .lid:
            let node = show("trick-lid", 280, 150)
            let size = max(0.9, (length + 14) / 128)
            node.xScale = size
            node.yScale = size
            node.position = CGPoint(x: 0, y: 0.3 * high + 170 * (1 - out))
            node.zRotation = clock < clashUntil && !calm ? sin(clock * 90) * 0.05 : 0
        case .decoy:
            let node = show("trick-decoy", 250, 150, z: 0.45)
            node.setScale(length / 116 * (0.2 + 0.8 * out))
            guard let decoy = fish.decoy else { return node.position = .zero }
            let way = CGPoint(x: decoy.x - fish.position.x, y: decoy.y - fish.position.y)
            node.position = way
            // The real one hops aside.
            let left = CGFloat(calm ? 0 : max(0, 1 - since / 0.2))
            body.position.x = way.x * left
            body.position.y += 120 * left * (1 - left)
        case .boat:
            let size = max(0.85, length / 118)
            let boat = show("trick-boat", 304, 92)
            boat.setScale(size)
            boat.xScale = size * out
            boat.position = CGPoint(x: 0, y: -0.5 * high + (calm ? 0 : sin(clock * 5) * 4))
            for (i, x) in [-0.35, 0.35].enumerated() {
                let oar = show("oar", 150, 44, id: "oar\(i)", z: 0.42)
                oar.anchorPoint = CGPoint(x: 0.12, y: 0.5)
                oar.position = CGPoint(x: x * length * 1.4, y: -0.3 * high)
                oar.zRotation = -.pi / 2 - head * (0.5 + (calm ? 0 : 0.45 * sin(clock * 7)))
                oar.alpha = out
            }
        case .clamp:
            let gap: CGFloat = fish.shaken == nil ? 62 + 6 * wave : 34
            for (i, side) in [-1.0, 1.0].enumerated() {
                let mitt = show("trick-clamp", 106, 124, id: "mitt\(i)", z: 0.46)
                mitt.xScale = CGFloat(-side) * 0.9
                mitt.yScale = 0.9
                mitt.position = CGPoint(x: CGFloat(side) * gap, y: (high + 46) * out)
                mitt.zRotation = CGFloat(side) * (fish.shaken == nil ? -0.25 : 0.05)
            }
        case .thief:
            let node = show("trick-thief", 156, 124)
            node.anchorPoint = CGPoint(x: 0.06, y: 0.8)
            node.position = CGPoint(x: head * 0.62 * length, y: 0.55 * high)
            node.xScale = head * (0.3 + 0.7 * out)
            node.zRotation = head * wave * 0.22
        case .rope:
            let node = show("trick-rope", 330, 240, z: 0.42)
            let size = (length + 34) / 150
            // Under the fish when it is highest.
            let turn = max(0, since).truncatingRemainder(dividingBy: Trick.jump) / Trick.jump
            let round = CGFloat(since < 0 ? 1 : -cos(2 * .pi * (turn - 0.69)))
            node.xScale = size
            node.yScale = size * (abs(round) < 0.08 ? 0.08 : round) * out
            node.position = CGPoint(x: 0, y: up * 0.4)
        case .phone:
            let node = show("trick-phone", 186, 96)
            node.position = CGPoint(x: head * 0.6 * length, y: high * (0.4 + 0.5 * out))
            node.xScale = head * 0.8
            node.yScale = 0.8
            node.zRotation = head * 0.35 + wave * 0.04
        case .whistle:
            let card = show("trick-whistle", 84, 104)
            card.position = CGPoint(x: head * 0.45 * length, y: high * 0.6 + 74 * out)
            card.setScale(0.5 + 0.5 * out)
            card.zRotation = wave * 0.08
            let whistle = show("whistle", 84, 64)
            whistle.position = CGPoint(x: head * 1.12 * length, y: -0.16 * high)
            whistle.xScale = -head * 0.7
            whistle.yScale = 0.7
        case .banner:
            let node = show("trick-banner", 612, 112, z: 0.9)
            // Across the board, and never over the fish.
            let y = fish.position.y > Board.height / 2 ? 84.0 : 370
            node.position = CGPoint(x: Board.width / 2 - fish.position.x, y: y - fish.position.y)
            node.xScale = 0.1 + 0.9 * out
            guard node.children.isEmpty else { return }
            let sign = SKSpriteNode()
            sign.zPosition = 0.01
            node.addChild(sign)
            let words = tr("trick.banner.sign")
            Painter.paint({ Art.label(words, size: 54, color: .white) }) { texture in
                sign.texture = texture
                sign.size = texture.size()
                sign.setScale(min(1, 440 / texture.size().width))
            }
        case .duel: fence(since, out, head, fish, clock, calm)
        }
    }

    /// The boss lifts its ladle and it flashes: that is when to chop.
    private func fence(_ since: Double, _ out: CGFloat, _ head: CGFloat, _ fish: Fish, _ clock: Double, _ calm: Bool) {
        let isGlint = since >= 0 && Trick.isGlint(since)
        let ladle = show("trick-duel", 264, 92)
        ladle.anchorPoint = CGPoint(x: 0.12, y: 0.5)
        ladle.position = CGPoint(x: head * 0.55 * length, y: 0.45 * high)
        ladle.xScale = head * (0.4 + 0.6 * out)
        let shiver = clock < clashUntil && !calm ? sin(clock * 90) * 0.1 : 0
        // High on the board it points down, where no button covers it.
        let isHigh = fish.position.y + Double(high) + 200 > Board.height
        let angle: CGFloat = isHigh ? (isGlint ? -0.75 : 0.1) : (isGlint ? 0.95 : 0.25)
        ladle.zRotation = head * (angle + shiver)
        if isGlint {
            aura.isHidden = false
            aura.color = .white
            aura.alpha = calm ? 0.7 : 0.55 + 0.35 * sin(clock * 34)
            let star = show("starYellow", 74, 74, id: "glint", z: 0.5)
            star.position = CGPoint(x: ladle.position.x + head * 226 * cos(angle), y: ladle.position.y + 226 * sin(angle))
            star.zRotation = calm ? 0 : clock * 4
        }
        // One light for each blow.
        for i in 0..<3 {
            let pip = show("starYellow", 36, 36, id: "pip\(i)", z: 0.5)
            pip.position = CGPoint(x: -head * (0.2 * length + CGFloat(i) * 40), y: min(high + 44, Board.height - 26 - fish.position.y))
            pip.color = Palette.ink
            pip.colorBlendFactor = i < fish.blows ? 0 : 0.75
        }
    }

    /// Beaten: it flies out of its fins.
    private func toss(_ name: String, calm: Bool) {
        for (id, old) in gear where id == name || (name == Trick.clamp.picture && id.hasPrefix("mitt")) {
            let node = SKSpriteNode(texture: old.texture, size: old.size)
            node.anchorPoint = old.anchorPoint
            node.position = old.position
            node.xScale = old.xScale
            node.yScale = old.yScale
            node.zPosition = 0.7
            addChild(node)
            let leave = SKAction.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()])
            guard !calm else {
                node.run(leave)
                continue
            }
            let side: CGFloat = old.position.x < 0 ? -1 : 1
            let rise = SKAction.moveBy(x: side * 110, y: 210, duration: 0.3)
            rise.timingMode = .easeOut
            let fall = SKAction.moveBy(x: side * 70, y: -130, duration: 0.24)
            fall.timingMode = .easeIn
            node.run(.group([.rotate(byAngle: -side * 7, duration: 0.6), .sequence([rise, fall, leave])]))
        }
    }

    // MARK: Badges

    /// What it does for the others, and what the boss is ready for.
    private func mark(_ fish: Fish) {
        if let role = fish.role, badge == nil {
            let sprite = Art.sprite(role.picture, width: 43, height: 46)
            sprite.zPosition = 0.56
            addChild(sprite)
            badge = sprite
        }
        badge?.position = CGPoint(x: -CGFloat(fish.heading) * 0.8 * length, y: high + 18 + CGFloat(fish.height) * 0.62)
        if fish.counter != shielded {
            shielded = fish.counter
            shield?.removeFromParent()
            shield = fish.counter.map(makeShield)
        }
        shield?.position = CGPoint(x: -CGFloat(fish.heading) * 0.95 * length, y: 0.4 * high)
    }

    private func makeShield(_ technique: Technique) -> SKNode {
        let node = Art.sprite("shield", width: 91, height: 101)
        let texture = Art.symbol(technique.icon, size: 34)
        let sign = SKSpriteNode(texture: texture, size: texture.size())
        sign.setScale(min(1, 42 / max(texture.size().width, texture.size().height)))
        sign.zPosition = 0.01
        node.addChild(sign)
        node.zPosition = 0.57
        addChild(node)
        return node
    }

    /// The tongs hold its tail while it lies there.
    func grip() { isGripped = true }

    private func holdTail(_ fish: Fish) {
        guard isGripped else { return }
        let node = show("tool-tongs", 116, 116)
        node.anchorPoint = CGPoint(x: 0.88, y: 0.88)
        let away = -CGFloat(fish.heading) * 0.85 * length
        node.position = CGPoint(x: away * cos(fish.angle), y: away * sin(fish.angle))
        node.xScale = CGFloat(fish.heading)
    }

    // MARK: Being hit

    /// A mark that stays. A graze lifts scales; a deep cut shows pale flesh.
    func addScar(at offset: Double, side: Double, lean: Double, isDeep: Bool) {
        let scar = FishCut.Scar(
            isDeep: isDeep, place: CGPoint(x: offset * length, y: isDeep ? 0 : side * high * 0.42),
            size: CGSize(width: isDeep ? 16 + high * 0.16 : 24, height: high * (isDeep ? 1.62 : 0.8)), angle: -lean)
        scars.append(scar)
        let node = Art.sprite(isDeep ? "wound" : "graze", width: scar.size.width, height: scar.size.height)
        node.position = scar.place
        node.zRotation = scar.angle
        node.zPosition = 0.15
        body.addChild(node)
        // The next time it plays cut in half, the mark is there.
        for half in halves { half.removeFromParent() }
        halves = []
    }

    func puff() {
        let cloud = Art.sprite("smoke", width: 90, height: 70)
        cloud.position = CGPoint(x: body.xScale * length * 1.1, y: 0)
        cloud.zPosition = 0.6
        cloud.setScale(0.3)
        addChild(cloud)
        cloud.run(.sequence([.group([.scale(to: 1.3, duration: 0.35), .fadeOut(withDuration: 0.4)]), .removeFromParent()]))
    }

    /// All its marks, as one picture to cut the slices from.
    var whole: FishCut.Whole { FishCut.whole(of: kind, look: look, scars: scars) }
}

extension Guise {
    /// The start of its pictures' names, as in design/secrets.mjs.
    var look: String { "\(kind.rawValue)-\(rawValue)" }

    fileprivate var skin: UIColor {
        switch self {
        case .golden: UIColor(hex: 0xE5AE28)
        case .ghost: UIColor(hex: 0xC2DAE8)
        case .pearl: UIColor(hex: 0xECB8D0)
        case .punk: UIColor(hex: 0x64459C)
        }
    }
}

extension FishKind {
    /// The colour of the back, as in design/fish.mjs.
    var skin: UIColor {
        switch self {
        case .ro: UIColor(hex: 0x8BA544)
        case .loc: UIColor(hex: 0x92622F)
        case .tre: UIColor(hex: 0x65719A)
        case .chep: UIColor(hex: 0xF08430)
        case .ho: UIColor(hex: 0x38909A)
        }
    }
}
