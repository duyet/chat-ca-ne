import GameCore
import SpriteKit

/// One fish, drawn with shapes in board units. The body faces right and the
/// node mirrors it when the fish turns.
final class FishNode: SKNode {
    struct Look {
        var back: UInt32
        var belly: UInt32
        var fin: UInt32
        var mark: UInt32
    }

    private let kind: FishKind
    private let length: CGFloat
    private let high: CGFloat
    private let look: Look
    private let shadow = SKShapeNode()
    private let body = SKNode()
    private let pupil = SKShapeNode()
    private let openEye = SKNode()
    private let dizzyEye = SKNode()
    private let stars = SKNode()
    private var layer: CGFloat = 0

    private var eye: CGPoint { CGPoint(x: length * 0.62, y: high * 0.26) }
    private var eyeRadius: CGFloat { kind == .loc ? high * 0.4 : (kind == .ho ? high * 0.26 : high * 0.34) }

    init(kind: FishKind) {
        self.kind = kind
        length = kind.halfLength
        high = kind.halfHeight
        look =
            switch kind {
            case .ro: Look(back: 0x8FA64A, belly: 0xF3E3A1, fin: 0xD9903B, mark: 0x5F7430)
            case .loc: Look(back: 0x6B5A4B, belly: 0xEBDCC2, fin: 0x8C6A4A, mark: 0x3F342B)
            case .tre: Look(back: 0x5E6E8C, belly: 0xE8E4EE, fin: 0x7E6E9E, mark: 0x46536E)
            case .chep: Look(back: 0xF08A35, belly: 0xFFE3B0, fin: 0xE4573A, mark: 0xC5601D)
            case .ho: Look(back: 0x3F8F9C, belly: 0xDDF1E4, fin: 0xE06A5B, mark: 0x2A6975)
            }
        super.init()
        draw()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Moving

    /// `calm` is Reduce Motion: the fish keeps its tells but does not wobble.
    func update(_ fish: Fish, clock: Double, calm: Bool) {
        position = CGPoint(x: fish.position.x, y: fish.position.y)
        zPosition = 10 + (Board.height - fish.position.y) / Board.height
        let lift = CGFloat(fish.height)
        let heading = CGFloat(fish.heading)
        var tilt = 0.0
        var stretch = CGSize(width: 1, height: 1)
        var isDizzy = false
        body.isHidden = false
        stars.isHidden = true
        body.alpha = 1

        switch fish.phase {
        case .alert:
            // The tell: the eye looks at the landing spot and the body leans to it.
            let way = fish.plan.style == .leap ? Vec(0, 1) : fish.plan.landingTell - fish.position
            let size = max(way.length, 1)
            let ahead = way.x * fish.heading / size
            let up = way.y / size
            pupil.position = CGPoint(x: ahead * eyeRadius * 0.42, y: up * eyeRadius * 0.42)
            if fish.plan.style == .leap {
                stretch = CGSize(width: 1.06, height: 0.84)
            } else {
                tilt = atan2(way.y, abs(way.x)) * 0.6
                if fish.plan.style == .slide { stretch = CGSize(width: 1.05, height: 0.95) }
            }
            if !calm { tilt += sin(clock * 5) * 0.025 }
        case .dodging(let plan, let from, _):
            pupil.position = CGPoint(x: eyeRadius * 0.4, y: 0)
            let way = plan.landing - from
            if plan.style == .leap {
                tilt = 0.35
            } else if plan.style == .slide {
                tilt = atan2(way.y, abs(way.x))
                stretch = CGSize(width: 1.1, height: 0.9)
            } else {
                tilt = 0.25 - 0.5 * (1 - Double(lift) / 70)
            }
        case .dizzy(let remaining, let total):
            isDizzy = true
            stars.isHidden = false
            stars.alpha = 0.35 + 0.65 * remaining / total
            if !calm { tilt = sin(clock * 16) * 0.05 }
        case .flipping(let remaining):
            isDizzy = true
            let turn = 1 - remaining / Fish.flipTime
            stretch.height = calm ? 1 : max(0.12, abs(cos(turn * .pi)))
            if !calm, turn < 0.5 { stretch.height *= 1 } else if !calm { tilt = 0.1 }
        case .stunned(let remaining):
            isDizzy = true
            if calm { body.alpha = 0.75 } else { tilt = sin(remaining * 60) * 0.09 }
        case .cut:
            body.isHidden = true
            shadow.isHidden = true
            return
        }

        openEye.isHidden = isDizzy
        dizzyEye.isHidden = !isDizzy
        let grow = 1 + lift / 700
        body.xScale = heading * stretch.width * grow
        body.yScale = stretch.height * grow
        body.zRotation = tilt * heading
        body.position.y = lift * 0.55
        shadow.xScale = 1 - lift / 420
        shadow.yScale = shadow.xScale
        shadow.alpha = 0.26 - lift / 1200
        layoutStars(clock: calm ? 0 : clock, heading: heading)
    }

    private func layoutStars(clock: Double, heading: CGFloat) {
        for (i, star) in stars.children.enumerated() {
            let angle = clock * 5 + Double(i) * 2 * .pi / Double(stars.children.count)
            star.position = CGPoint(
                x: heading * length * 0.5 + cos(angle) * length * 0.36,
                y: high * 1.15 + sin(angle) * high * 0.24)
        }
    }

    func dance() {
        let step = SKAction.sequence([
            .group([.moveBy(x: 0, y: 16, duration: 0.09), .rotate(byAngle: 0.22, duration: 0.09)]),
            .group([.moveBy(x: 0, y: -16, duration: 0.09), .rotate(byAngle: -0.22, duration: 0.09)]),
            .rotate(byAngle: -0.18, duration: 0.09),
            .rotate(byAngle: 0.18, duration: 0.09),
        ])
        run(.repeat(step, count: 2), withKey: "dance")
    }

    func stopDancing() {
        guard action(forKey: "dance") != nil else { return }
        removeAction(forKey: "dance")
        zRotation = 0
    }

    // MARK: Drawing

    private func draw() {
        shadow.path = CGPath(
            ellipseIn: CGRect(x: -length * 0.92, y: -high * 1.08, width: length * 1.84, height: high * 1.1), transform: nil)
        shadow.fillColor = .black
        shadow.strokeColor = .clear
        shadow.zPosition = -1
        addChild(shadow)
        addChild(body)

        add(tailPath, look.fin, to: body)
        for fin in backFins { add(fin, look.fin, to: body) }
        let shape = bodyPath
        add(shape, look.back, to: body)
        var down = CGAffineTransform(translationX: length * 0.04, y: -high * 0.72)
        if let lowered = shape.copy(using: &down) {
            add(shape.intersection(lowered), look.belly, to: body, outlined: false)
        }
        drawMarks(clippedTo: shape)
        // The outline again, over the belly and the marks.
        add(shape, nil, to: body)
        add(sideFin, look.fin, to: body)
        drawFace(on: body)
        if kind == .ho { drawHat() }

        stars.zPosition = 6
        for _ in 0..<3 {
            let star = SKShapeNode(path: Self.star(radius: 13))
            star.fillColor = UIColor(hex: 0xFFD94A)
            star.strokeColor = Palette.ink
            star.lineWidth = 2.5
            stars.addChild(star)
        }
        stars.isHidden = true
        addChild(stars)
    }

    @discardableResult
    private func add(
        _ path: CGPath, _ color: UInt32?, to parent: SKNode, outlined: Bool = true, width: CGFloat = 4
    ) -> SKShapeNode {
        let node = SKShapeNode(path: path)
        node.fillColor = color.map { UIColor(hex: $0) } ?? .clear
        node.strokeColor = outlined ? Palette.ink : .clear
        node.lineWidth = outlined ? width : 0
        node.lineJoin = .round
        node.lineCap = .round
        node.isAntialiased = true
        layer += 0.01
        node.zPosition = layer
        parent.addChild(node)
        return node
    }

    private func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * length, y: y * high) }

    private var bodyPath: CGPath {
        let path = CGMutablePath()
        // Cá lóc and cá trê are long tubes; the others are deep in the middle.
        let shoulder: CGFloat = kind == .loc || kind == .tre ? 0.92 : 0.7
        path.move(to: point(0.98, 0))
        path.addCurve(to: point(0.2, 1), control1: point(0.98, 0.62), control2: point(0.66, 1))
        path.addCurve(to: point(-0.66, 0.24), control1: point(-0.2, 1), control2: point(-0.45, shoulder * 0.55))
        path.addLine(to: point(-0.66, -0.24))
        path.addCurve(to: point(0.2, -1), control1: point(-0.45, -shoulder * 0.55), control2: point(-0.2, -1))
        path.addCurve(to: point(0.98, 0), control1: point(0.66, -1), control2: point(0.98, -0.62))
        path.closeSubpath()
        return path
    }

    private var tailPath: CGPath {
        let path = CGMutablePath()
        path.move(to: point(-0.58, 0.2))
        if kind == .loc || kind == .tre {
            path.addQuadCurve(to: point(-1, 0), control: point(-0.98, 0.95))
            path.addQuadCurve(to: point(-0.58, -0.2), control: point(-0.98, -0.95))
        } else {
            path.addQuadCurve(to: point(-1, 0.92), control: point(-0.74, 0.7))
            path.addQuadCurve(to: point(-0.84, 0), control: point(-0.95, 0.4))
            path.addQuadCurve(to: point(-1, -0.92), control: point(-0.95, -0.4))
            path.addQuadCurve(to: point(-0.58, -0.2), control: point(-0.74, -0.7))
        }
        path.closeSubpath()
        return path
    }

    private var backFins: [CGPath] {
        let top = CGMutablePath()
        let bottom = CGMutablePath()
        if kind == .loc || kind == .tre {
            top.move(to: point(0.2, 0.9))
            top.addQuadCurve(to: point(-0.6, 0.3), control: point(-0.35, 1.7))
            bottom.move(to: point(0.05, -0.9))
            bottom.addQuadCurve(to: point(-0.6, -0.3), control: point(-0.35, -1.55))
        } else {
            // Spikes along the back.
            top.move(to: point(0.4, 0.86))
            for (x, tip) in [(0.22, 1.42), (0.02, 1.4), (-0.18, 1.2)] as [(CGFloat, CGFloat)] {
                top.addLine(to: point(x, tip))
                top.addLine(to: point(x - 0.1, tip - 0.3))
            }
            top.addLine(to: point(-0.42, 0.5))
            bottom.move(to: point(0, -0.9))
            bottom.addQuadCurve(to: point(-0.4, -0.5), control: point(-0.34, -1.5))
        }
        top.closeSubpath()
        bottom.closeSubpath()
        return [top, bottom]
    }

    private var sideFin: CGPath {
        let path = CGMutablePath()
        path.move(to: point(0.24, -0.12))
        path.addQuadCurve(to: point(-0.1, -0.52), control: point(-0.12, 0))
        path.addQuadCurve(to: point(0.24, -0.12), control: point(0.16, -0.62))
        path.closeSubpath()
        return path
    }

    private func drawMarks(clippedTo shape: CGPath) {
        switch kind {
        case .ro:
            for x in [0.2, -0.04, -0.28, -0.5] as [CGFloat] {
                let band = CGPath(
                    roundedRect: CGRect(x: length * x - 7, y: -high * 0.15, width: 14, height: high * 1.2),
                    cornerWidth: 7, cornerHeight: 7, transform: nil)
                add(band.intersection(shape), look.mark, to: body, outlined: false).alpha = 0.7
            }
        case .loc:
            for x in [0.28, 0.06, -0.16, -0.38] as [CGFloat] {
                let patch = CGPath(
                    ellipseIn: CGRect(x: length * x - 13, y: high * 0.1, width: 26, height: high * 0.62), transform: nil)
                add(patch.intersection(shape), look.mark, to: body, outlined: false).alpha = 0.75
            }
        case .tre:
            for (x, y) in [(0.2, 0.55), (0.02, 0.3), (-0.18, 0.55), (-0.36, 0.22), (0.12, 0.12)] as [(CGFloat, CGFloat)] {
                let centre = point(x, y)
                add(
                    CGPath(ellipseIn: CGRect(x: centre.x - 5, y: centre.y - 5, width: 10, height: 10), transform: nil),
                    look.mark, to: body, outlined: false
                ).alpha = 0.7
            }
        case .chep, .ho:
            // Rows of round scales, open at the front.
            let size: CGFloat = kind == .ho ? 30 : 20
            let scales = CGMutablePath()
            for row in -2...3 {
                for column in 0..<9 {
                    let x = length * 0.3 - CGFloat(column) * size - (row % 2 == 0 ? 0 : size / 2)
                    let centre = CGPoint(x: x, y: CGFloat(row) * size * 0.8)
                    let isInside = [
                        CGPoint(x: x - size * 0.7, y: centre.y), CGPoint(x: x, y: centre.y + size * 0.6),
                        CGPoint(x: x, y: centre.y - size * 0.6),
                    ].allSatisfy { shape.contains($0) }
                    guard isInside else { continue }
                    scales.move(to: CGPoint(x: x, y: centre.y + size * 0.5))
                    scales.addArc(
                        center: centre, radius: size * 0.5, startAngle: .pi / 2, endAngle: .pi * 1.5, clockwise: false)
                }
            }
            let node = add(scales, nil, to: body, width: 2.5)
            node.strokeColor = UIColor(hex: look.mark)
            node.alpha = 0.75
        }
    }

    private func drawFace(on parent: SKNode) {
        if kind == .tre {
            // Whiskers.
            for (dx, dy) in [(0.3, 0.75), (0.34, 0.1), (0.26, -0.6)] as [(CGFloat, CGFloat)] {
                let hair = CGMutablePath()
                hair.move(to: point(0.9, -0.12))
                hair.addQuadCurve(to: point(0.9 + dx, -0.12 + dy), control: point(1.18, -0.12 + dy * 0.2))
                add(hair, nil, to: parent, width: 3.5)
            }
        }
        // Gill.
        let gill = CGMutablePath()
        gill.move(to: point(0.4, 0.55))
        gill.addQuadCurve(to: point(0.4, -0.55), control: point(0.26, 0))
        add(gill, nil, to: parent, width: 3).alpha = 0.55
        let cheek = point(0.6, -0.3)
        add(
            CGPath(
                ellipseIn: CGRect(x: cheek.x - high * 0.18, y: cheek.y - high * 0.1, width: high * 0.36, height: high * 0.2),
                transform: nil), 0xFF8E7A, to: parent, outlined: false
        ).alpha = 0.7
        // A cheeky smile.
        let mouth = CGMutablePath()
        mouth.move(to: point(0.92, -0.2))
        mouth.addQuadCurve(to: point(0.74, -0.3), control: point(0.84, -0.44))
        add(mouth, nil, to: parent, width: 4)

        let radius = eyeRadius
        let white = add(CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil), 0xFFFFFF, to: parent)
        white.position = eye
        openEye.position = eye
        openEye.zPosition = layer + 0.01
        pupil.path = CGPath(ellipseIn: CGRect(x: -radius * 0.55, y: -radius * 0.55, width: radius * 1.1, height: radius * 1.1), transform: nil)
        pupil.fillColor = Palette.ink
        pupil.strokeColor = .clear
        let glint = SKShapeNode(circleOfRadius: radius * 0.18)
        glint.fillColor = .white
        glint.strokeColor = .clear
        glint.position = CGPoint(x: radius * 0.16, y: radius * 0.2)
        glint.zPosition = 0.001
        pupil.addChild(glint)
        openEye.addChild(pupil)
        parent.addChild(openEye)

        // A spiral for a dizzy fish.
        let spiral = CGMutablePath()
        for i in 0...40 {
            let t = CGFloat(i) / 40
            let spot = CGPoint(x: cos(t * 4.4 * .pi) * radius * 0.82 * t, y: sin(t * 4.4 * .pi) * radius * 0.82 * t)
            if i == 0 { spiral.move(to: spot) } else { spiral.addLine(to: spot) }
        }
        dizzyEye.position = eye
        dizzyEye.zPosition = layer + 0.01
        let line = SKShapeNode(path: spiral)
        line.strokeColor = Palette.ink
        line.lineWidth = max(2.5, radius * 0.14)
        line.lineCap = .round
        dizzyEye.addChild(line)
        dizzyEye.isHidden = true
        parent.addChild(dizzyEye)
        layer += 0.02
    }

    /// The boss wears a nón lá.
    private func drawHat() {
        let hat = CGMutablePath()
        hat.move(to: point(0.24, 0.86))
        hat.addLine(to: point(0.62, 1.62))
        hat.addLine(to: point(0.98, 0.72))
        hat.addQuadCurve(to: point(0.24, 0.86), control: point(0.6, 0.62))
        hat.closeSubpath()
        add(hat, 0xF3DC9B, to: body)
        for x in [0.4, 0.6, 0.8] as [CGFloat] {
            let rib = CGMutablePath()
            rib.move(to: point(0.62, 1.55))
            rib.addLine(to: point(x, 0.8))
            let node = add(rib, nil, to: body, width: 2)
            node.strokeColor = UIColor(hex: 0xC9A65A)
        }
    }

    static func star(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        for i in 0..<10 {
            let angle = CGFloat(i) * .pi / 5 + .pi / 2
            let r = i % 2 == 0 ? radius : radius * 0.5
            let spot = CGPoint(x: cos(angle) * r, y: sin(angle) * r)
            if i == 0 { path.move(to: spot) } else { path.addLine(to: spot) }
        }
        path.closeSubpath()
        return path
    }

    // MARK: Cutting

    /// Toy pieces for a cut fish: a head, a tail and round slices between them.
    /// They slide apart from where the blade came down.
    func pieces(cutAt offset: Double, heading: Double, calm: Bool) -> SKNode {
        let group = SKNode()
        group.position = position
        group.xScale = CGFloat(heading)
        let shape = bodyPath
        var parts: [(node: SKNode, x: CGFloat)] = []

        let tail = SKNode()
        add(tailPath, look.fin, to: tail)
        add(shape.intersection(CGPath(rect: CGRect(x: -length, y: -high, width: length * 0.62, height: high * 2), transform: nil)), look.back, to: tail)
        parts.append((tail, -0.62))

        for x in [-0.2, 0.04, 0.28] as [CGFloat] {
            let slice = SKNode()
            slice.position = CGPoint(x: x * length, y: 0)
            let radius = high * (x < 0 ? 0.6 : 0.72)
            add(circle(radius), look.back, to: slice)
            add(circle(radius * 0.8), 0xFFE9DA, to: slice, outlined: false)
            let ring = add(circle(radius * 0.5), nil, to: slice, width: 3)
            ring.strokeColor = UIColor(hex: 0xF6B9A0)
            add(circle(radius * 0.17), 0xFFFFFF, to: slice, width: 2.5)
            parts.append((slice, x))
        }

        let head = SKNode()
        add(shape.intersection(CGPath(rect: CGRect(x: length * 0.44, y: -high, width: length, height: high * 2), transform: nil)), look.back, to: head)
        let white = add(circle(eyeRadius), 0xFFFFFF, to: head)
        white.position = eye
        // Closed, happy eye: it is a toy.
        let lid = CGMutablePath()
        lid.addArc(center: eye, radius: eyeRadius * 0.55, startAngle: .pi * 0.1, endAngle: .pi * 0.9, clockwise: false)
        add(lid, nil, to: head)
        parts.append((head, 0.7))

        for (index, part) in parts.enumerated() {
            group.addChild(part.node)
            part.node.zPosition = CGFloat(index) * 0.5
            // Spread around the middle piece, and a little more around the cut.
            let push = CGFloat(index - 2) * high * 0.62 + (part.x < offset ? -10 : 10)
            let slide = SKAction.moveBy(x: push, y: 0, duration: calm ? 0.01 : 0.28)
            slide.timingMode = .easeOut
            part.node.run(slide)
            if !calm {
                let hop = SKAction.sequence([.moveBy(x: 0, y: 34, duration: 0.14), .moveBy(x: 0, y: -34, duration: 0.14)])
                part.node.run(.sequence([.wait(forDuration: Double(index) * 0.03), hop]))
            }
        }
        return group
    }

    private func circle(_ radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
    }
}

extension DodgePlan {
    /// Where the eyes point: the first place the fish jumps to.
    var landingTell: Vec { legs[0].to }
}
