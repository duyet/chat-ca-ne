import GameCore
import SpriteKit

/// One fish, put together from a few textures. Sizes are in board units. The
/// picture faces right and is mirrored when the fish turns.
final class FishNode: SKNode {
    private let kind: FishKind
    private let length: CGFloat
    private let high: CGFloat
    private let eyeSpot: CGPoint
    private let eyeRadius: CGFloat

    private let shadow: SKSpriteNode
    private let body = SKNode()
    private let tail: SKSpriteNode
    private let pupil: SKSpriteNode
    private let dizzyEye: SKSpriteNode
    private let line: SKSpriteNode
    private let stars: [SKSpriteNode]
    private let pieces = SKNode()
    private var parts: [SKSpriteNode] = []
    private var dances = 0

    init(kind: FishKind) {
        self.kind = kind
        length = kind.halfLength
        high = kind.halfHeight
        // The same numbers as eye() in design/fish.mjs.
        let radius: CGFloat =
            switch kind {
            case .ro: 0.36
            case .loc: 0.46
            case .tre: 0.38
            case .chep: 0.32
            case .ho: 0.27
            }
        eyeRadius = radius * high
        eyeSpot = CGPoint(x: 0.62 * length, y: 0.28 * high)
        // Every part is drawn on the same canvas, 2.7 by 3.6 half sizes.
        let canvas = CGSize(width: 2.7 * length, height: 3.6 * high)
        func part(_ name: String) -> SKSpriteNode {
            Art.sprite("\(kind.rawValue)-\(name)", width: canvas.width, height: canvas.height)
        }
        shadow = Art.sprite("shadow", width: length * 2, height: high * 1.05)
        tail = part("tail")
        pupil = Art.sprite("pupil", width: eyeRadius * 1.28, height: eyeRadius * 1.28)
        dizzyEye = Art.sprite("eyeDizzy", width: eyeRadius * 2.24, height: eyeRadius * 2.24)
        line = Art.sprite("line", width: length * 2.2, height: 34)
        stars = (0..<3).map { _ in Art.sprite("starYellow", width: 30, height: 30) }
        super.init()

        shadow.zPosition = -0.5
        addChild(shadow)
        addChild(body)
        tail.position = CGPoint(x: -0.62 * length, y: 0)
        body.addChild(tail)
        let skin = part("body")
        skin.zPosition = 0.1
        body.addChild(skin)
        pupil.position = eyeSpot
        pupil.zPosition = 0.2
        body.addChild(pupil)
        dizzyEye.position = eyeSpot
        dizzyEye.zPosition = 0.2
        body.addChild(dizzyEye)

        line.zPosition = 0.4
        line.color = UIColor(hex: 0xFFF04A)
        line.colorBlendFactor = 1
        line.isHidden = true
        addChild(line)
        for star in stars {
            star.zPosition = 0.5
            star.isHidden = true
            addChild(star)
        }

        pieces.isHidden = true
        addChild(pieces)
        for (index, name) in ["rump", "slice", "slice", "slice", "head"].enumerated() {
            let piece = part(name)
            piece.zPosition = CGFloat(index) * 0.1
            pieces.addChild(piece)
            parts.append(piece)
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Moving

    /// `calm` is Reduce Motion: the fish keeps its tells but does not wobble.
    func update(_ fish: Fish, clock: Double, calm: Bool, showsLine: Bool) {
        position = CGPoint(x: fish.position.x, y: fish.position.y)
        zPosition = 10 + CGFloat((Board.height - fish.position.y) / Board.height)
        let lift = CGFloat(fish.height)
        let heading = CGFloat(fish.heading)
        var tilt = 0.0
        var wide = 1.0
        var tall = 1.0
        var wag = calm ? 0 : sin(clock * 6) * 0.14
        var gaze = CGPoint(x: 0.3, y: 0)
        var isDizzy = false
        var glow = 0.0
        var bob = 0.0
        var blinks = false

        switch fish.phase {
        case .alert:
            // The tell: the eye looks at the landing spot and the body leans to it.
            let isLeap = fish.plan.style == .leap
            let way = isLeap ? Vec(0, 1) : fish.plan.first.to - fish.position
            let size = max(way.length, 1)
            gaze = CGPoint(x: way.x * fish.heading / size * 0.4, y: way.y / size * 0.4)
            if isLeap {
                // Crouching, ready to jump.
                wide = 1.08
                tall = 0.82
            } else {
                tilt = atan2(way.y, abs(way.x)) * 0.6
                if fish.plan.style == .slide { wide = 1.06 }
            }
            if !calm {
                let idle = idle(clock)
                tilt += idle.tilt
                tall *= idle.tall
                wide *= idle.wide
                bob = idle.bob
                // Each species blinks in its own time.
                blinks = (clock + Double(length) * 0.013).truncatingRemainder(dividingBy: 2.9) < 0.13
            }
        case .dodging(let plan, let from, let elapsed):
            let way = plan.landing - from
            let start = min(elapsed / 0.08, 1)
            switch plan.style {
            case .leap:
                tilt = 0.3 * start
                tall = 1.08
            case .slide:
                tilt = atan2(way.y, abs(way.x))
                wide = 1 + 0.16 * start
                tall = 1 - 0.12 * start
            case .hopAway, .doubleHop:
                tilt = 0.3 - 0.6 * min(elapsed / plan.duration, 1)
                wide = 1.06
            }
            if !calm { wag = sin(clock * 38) * 0.4 }
        case .dizzy(let remaining, let total):
            isDizzy = true
            // Lands flat, then springs back.
            let since = total - remaining
            if !calm {
                let squash = max(0, 1 - since / 0.16)
                wide = 1 + 0.18 * squash
                tall = 1 - 0.26 * squash
                switch kind {
                case .ro: tilt = sin(clock * 34) * 0.05
                case .loc: tilt = sin(clock * 9) * 0.1
                case .tre: wide *= 1 + sin(clock * 16) * 0.05
                case .chep: bob = max(0, sin(clock * 13)) * 9
                case .ho: tilt = sin(clock * 7) * 0.07
                }
            }
            glow = remaining / total
        case .flipping(let remaining):
            isDizzy = true
            if !calm { tall = max(0.15, abs(cos((1 - remaining / Fish.flipTime) * .pi))) }
        case .stunned(let remaining):
            isDizzy = true
            if !calm {
                tilt = sin(remaining * 55) * 0.08
                tall = 1 - 0.12 * remaining / Fish.stunTime
            }
        case .cut:
            return
        }

        pupil.isHidden = isDizzy
        dizzyEye.isHidden = !isDizzy
        pupil.position = CGPoint(x: eyeSpot.x + gaze.x * eyeRadius, y: eyeSpot.y + gaze.y * eyeRadius)
        pupil.yScale = blinks ? 0.14 : 1
        if isDizzy, !calm { dizzyEye.zRotation = clock * (kind == .loc || kind == .ho ? 5 : -8) }
        let grow = 1 + lift / 700
        body.xScale = heading * wide * grow
        body.yScale = tall * grow
        body.zRotation = tilt * heading
        body.position.y = lift * 0.55 + bob - (1 - tall) * high * 0.8
        tail.zRotation = wag
        shadow.position.y = -high * 0.78
        shadow.setScale(max(0.4, 1 - lift / 380))
        shadow.alpha = max(0.35, 1 - lift / 280)

        // The middle line glows for as long as the fish cannot dodge.
        line.isHidden = glow == 0 || !showsLine
        if glow > 0 {
            line.alpha = 0.55 + 0.45 * glow
            line.xScale = 0.35 + 0.65 * glow
            line.yScale = calm ? 1 : 1 + 0.25 * sin(clock * 20)
        }
        let showsStars = glow > 0
        for (i, star) in stars.enumerated() {
            star.isHidden = !showsStars
            guard showsStars else { continue }
            let angle = (calm ? 0 : clock * 5) + Double(i) * 2.094
            star.position = CGPoint(
                x: heading * length * 0.4 + cos(angle) * length * 0.42, y: high * 1.25 + sin(angle) * high * 0.22)
            star.setScale(0.85 + 0.2 * sin(angle))
        }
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

    /// Makes fun of a miss. Each species has two ways and takes turns. Only
    /// scale and rotation: `update` sets the position.
    func dance() {
        guard action(forKey: "dance") == nil else { return }
        func pose(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat, _ time: Double) -> SKAction {
            .group([.scaleX(to: x, y: y, duration: time), .rotate(toAngle: angle, duration: time)])
        }
        let rest = pose(1, 1, 0, 0.08)
        let wiggle = SKAction.repeat(.sequence([pose(1, 1.12, 0.2, 0.08), pose(1, 0.9, 0, 0.08), pose(1, 1.12, -0.2, 0.08), rest]), count: 2)
        let turnAround = SKAction.sequence([
            pose(-1, 1, 0, 0.14), pose(-1, 1.08, 0.12, 0.08), pose(-1, 1.08, -0.12, 0.08), pose(-1, 1.08, 0.12, 0.08), pose(1, 1, 0, 0.14),
        ])
        let puffUp = SKAction.sequence([pose(1.2, 1.25, 0, 0.18), pose(1.2, 1.25, 0.06, 0.05), pose(1.2, 1.25, -0.06, 0.05), pose(0.92, 0.88, 0, 0.1), rest])
        let nod = SKAction.repeat(.sequence([pose(1, 1, 0.24, 0.14), pose(1, 1, -0.1, 0.12)]), count: 2)
        let roll = SKAction.sequence([.rotate(byAngle: 2 * .pi, duration: 0.42), .rotate(toAngle: 0, duration: 0)])
        let laugh = SKAction.repeat(.sequence([pose(1.05, 0.88, 0, 0.06), pose(0.97, 1.08, 0, 0.06)]), count: 4)
        let mine =
            switch kind {
            case .ro: [wiggle, roll]
            case .loc: [turnAround, laugh]
            case .tre: [roll, nod]
            case .chep: [puffUp, turnAround]
            case .ho: [laugh, puffUp]
            }
        run(.sequence([mine[dances % 2], rest]), withKey: "dance")
        dances += 1
    }

    func stopDancing() {
        removeAction(forKey: "dance")
        zRotation = 0
        setScale(1)
    }

    // MARK: Cutting

    /// Swaps the fish for toy pieces that hop apart from where the blade landed.
    func split(at offset: Double, heading: Double, calm: Bool) {
        stopDancing()
        body.isHidden = true
        line.isHidden = true
        shadow.isHidden = true
        for star in stars { star.isHidden = true }
        pieces.isHidden = false
        pieces.xScale = CGFloat(heading)
        // How the pieces fall: a hop, a row of dominoes, a roll, a fountain, a thud.
        let (jump, delay, turns, squash): (CGFloat, Double, CGFloat, CGFloat) =
            switch kind {
            case .ro: (30, 0.025, 0, 0.86)
            case .loc: (16, 0.07, 0, 0.9)
            case .tre: (34, 0.03, 1, 0.9)
            case .chep: (92, 0.045, 0, 0.8)
            case .ho: (26, 0.05, 0, 0.7)
            }
        // Where each piece starts and how far it slides, tail to nose.
        let starts = [0, -0.2, 0.05, 0.28, 0] as [CGFloat]
        let spots = [-0.6, -0.28, 0.05, 0.38, 0.7] as [CGFloat]
        for (index, piece) in parts.enumerated() {
            piece.position = CGPoint(x: starts[index] * length, y: 0)
            let side: CGFloat = spots[index] < offset ? -1 : 1
            let slide = SKAction.moveBy(
                x: CGFloat(index - 2) * high * 0.62 + side * high * 0.16, y: 0, duration: calm ? 0.01 : 0.3)
            slide.timingMode = .easeOut
            piece.run(slide)
            guard !calm else { continue }
            let up = SKAction.moveBy(x: 0, y: jump + CGFloat(index % 3) * jump / 2, duration: 0.1 + jump / 600)
            up.timingMode = .easeOut
            let down = up.reversed()
            down.timingMode = .easeIn
            piece.run(
                .sequence([
                    .wait(forDuration: Double(index) * delay), up, down,
                    .scaleY(to: squash, duration: 0.05), .scaleY(to: 1, duration: 0.09),
                ]))
            let roll = CGFloat(index - 2) * 0.05
            // The head and the tail stay upright.
            let spin = (1...3).contains(index) ? turns * 2 * .pi : 0
            piece.run(.rotate(byAngle: -roll - spin, duration: 0.3))
        }
    }
}
