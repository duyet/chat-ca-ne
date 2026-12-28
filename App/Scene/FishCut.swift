import GameCore
import SpriteKit

/// Cuts the picture of a fish along the line where the blade went through.
@MainActor
enum FishCut {
    /// A mark from an earlier chop, on the body.
    struct Scar {
        var isDeep: Bool
        var place: CGPoint
        var size: CGSize
        var angle: CGFloat
    }

    struct Half {
        let node: SKSpriteNode
        /// Its share of the whole body, for its weight.
        let share: CGFloat
    }

    /// The tail half and the head half. Both pictures have the body's centre
    /// where the fish has it, so side by side they look whole.
    static func halves(of kind: FishKind, look: String, offset: CGFloat, lean: CGFloat, scars: [Scar]) -> [Half] {
        let (length, high) = (CGFloat(kind.halfLength), CGFloat(kind.halfHeight))
        // From the tip of the tail to the nose, in the body's units.
        let area = CGRect(x: -2.02 * length, y: -1.8 * high, width: 3.42 * length, height: 3.6 * high)
        let middle = CGPoint(x: offset * length, y: 0)
        let along = CGVector(dx: sin(lean), dy: cos(lean))
        let top = edge(from: middle, along, kind)
        let bottom = edge(from: middle, CGVector(dx: -along.dx, dy: -along.dy), kind)
        let whole = whole(kind, look, scars, area)
        let share = min(max((offset + 1) / 2, 0.08), 0.92)
        return [(-1, share), (1, 1 - share)].map { side, share in
            let image = render(area) { context in
                context.saveGState()
                context.addPath(field(middle, along, side: side, area))
                context.clip()
                if let whole { context.draw(whole, in: area) }
                context.restoreGState()
                face(kind, top, bottom, side: side, middle, along, area, context)
            }
            let node = SKSpriteNode(texture: SKTexture(image: image), size: area.size)
            node.anchorPoint = CGPoint(x: -area.minX / area.width, y: 0.5)
            return Half(node: node, share: share)
        }
    }

    /// Draws in the body's own units, with y going up.
    private static func render(_ area: CGRect, _ draw: (CGContext) -> Void) -> UIImage {
        UIGraphicsImageRenderer(size: area.size, format: .init(for: .init(displayScale: 2))).image {
            let context = $0.cgContext
            context.translateBy(x: -area.minX, y: area.maxY)
            context.scaleBy(x: 1, y: -1)
            draw(context)
        }
    }

    private static func whole(_ kind: FishKind, _ look: String, _ scars: [Scar], _ area: CGRect) -> CGImage? {
        let (length, high) = (CGFloat(kind.halfLength), CGFloat(kind.halfHeight))
        let canvas = CGRect(x: -1.35 * length, y: -1.8 * high, width: 2.7 * length, height: 3.6 * high)
        let eye = CGPoint(x: 0.62 * length, y: 0.28 * high)
        let radius = kind.eyeShare * high
        let image = render(area) { context in
            context.draw(Art.picture("\(look)-tail"), in: canvas.offsetBy(dx: -0.62 * length, dy: 0))
            context.draw(Art.picture("\(look)-body"), in: canvas)
            for scar in scars {
                context.saveGState()
                context.translateBy(x: scar.place.x, y: scar.place.y)
                context.rotate(by: scar.angle)
                context.draw(
                    Art.picture(scar.isDeep ? "wound" : "graze"),
                    in: CGRect(x: -scar.size.width / 2, y: -scar.size.height / 2, width: scar.size.width, height: scar.size.height))
                context.restoreGState()
            }
            // Shut, like after a good meal.
            context.setStrokeColor(Palette.ink.cgColor)
            context.setLineWidth(max(4, radius * 0.22))
            context.setLineCap(.round)
            context.addArc(center: CGPoint(x: eye.x, y: eye.y - radius * 0.25), radius: radius * 0.6, startAngle: 0.35, endAngle: .pi - 0.35, clockwise: false)
            context.strokePath()
        }
        return image.cgImage
    }

    /// Everything on one side of the blade's line. -1 is the tail.
    private static func field(_ middle: CGPoint, _ along: CGVector, side: CGFloat, _ area: CGRect) -> CGPath {
        let far = area.width * 2
        // To the right of the blade, seen along it.
        let away = CGVector(dx: along.dy * side * far, dy: -along.dx * side * far)
        let (a, b) = (
            CGPoint(x: middle.x + along.dx * far, y: middle.y + along.dy * far),
            CGPoint(x: middle.x - along.dx * far, y: middle.y - along.dy * far)
        )
        let path = CGMutablePath()
        path.addLines(between: [
            a, b, CGPoint(x: b.x + away.dx, y: b.y + away.dy), CGPoint(x: a.x + away.dx, y: a.y + away.dy),
        ])
        path.closeSubpath()
        return path
    }

    /// The cut face: skin, pale flesh in layers and the round bone. The tail
    /// half turns its face to us, and the head half shows half of it.
    private static func face(
        _ kind: FishKind, _ top: CGPoint, _ bottom: CGPoint, side: CGFloat, _ middle: CGPoint, _ along: CGVector, _ area: CGRect,
        _ context: CGContext
    ) {
        let half = hypot(top.x - bottom.x, top.y - bottom.y) / 2
        guard half > 4 else { return }
        let wide = half * 0.34
        let centre = CGPoint(x: (top.x + bottom.x) / 2, y: (top.y + bottom.y) / 2)
        context.saveGState()
        if side > 0 {
            context.addPath(field(middle, along, side: 1, area))
            context.clip()
        }
        context.translateBy(x: centre.x, y: centre.y)
        // Stands along the blade.
        context.rotate(by: -atan2(along.dx, along.dy))
        func oval(_ x: CGFloat, _ y: CGFloat, _ color: UIColor) {
            context.setFillColor(color.cgColor)
            context.fillEllipse(in: CGRect(x: -wide * x, y: -half * y, width: 2 * wide * x, height: 2 * half * y))
        }
        // The dark line, the skin, then the flesh, palest inside.
        oval(1.12, 1.03, Palette.ink)
        oval(1, 0.985, kind.skin)
        oval(0.84, 0.92, UIColor(hex: 0xF9B7A0))
        oval(0.78, 0.88, kind.flesh)
        context.saveGState()
        context.addEllipse(in: CGRect(x: -wide * 0.78, y: -half * 0.88, width: wide * 1.56, height: half * 1.76))
        context.clip()
        context.setStrokeColor(UIColor(hex: 0xF2A48B).withAlphaComponent(0.8).cgColor)
        context.setLineWidth(max(1.4, half * 0.03))
        // The flakes lie in nested arcs above and below the bone.
        for up in [1.0, -1.0] as [CGFloat] {
            for i in 1...4 {
                let y = half * (0.1 + 0.19 * CGFloat(i)) * up
                context.move(to: CGPoint(x: -wide, y: y - up * half * 0.16))
                context.addQuadCurve(to: CGPoint(x: wide, y: y - up * half * 0.16), control: CGPoint(x: 0, y: y + up * half * 0.12))
            }
        }
        context.move(to: CGPoint(x: 0, y: -half))
        context.addLine(to: CGPoint(x: 0, y: half))
        context.strokePath()
        context.restoreGState()
        // The bone: a ring with a dot.
        let bone = max(3.5, half * 0.15)
        context.setFillColor(UIColor(hex: 0xFFFDF6).cgColor)
        context.setStrokeColor(Palette.ink.cgColor)
        context.setLineWidth(max(2, half * 0.045))
        let ring = CGRect(x: -bone * 0.62, y: -bone, width: bone * 1.24, height: bone * 2)
        context.fillEllipse(in: ring)
        context.strokeEllipse(in: ring)
        context.setFillColor(UIColor(hex: 0xD9B08C).cgColor)
        context.fillEllipse(in: ring.insetBy(dx: bone * 0.42, dy: bone * 0.66))
        // Wet light.
        context.setStrokeColor(UIColor.white.withAlphaComponent(0.85).cgColor)
        context.setLineWidth(max(2, half * 0.05))
        context.setLineCap(.round)
        context.move(to: CGPoint(x: wide * 0.42, y: half * 0.66))
        context.addQuadCurve(to: CGPoint(x: wide * 0.62, y: half * 0.3), control: CGPoint(x: wide * 0.62, y: half * 0.5))
        context.strokePath()
        context.restoreGState()
    }

    /// Where the blade's line leaves the body.
    private static func edge(from middle: CGPoint, _ way: CGVector, _ kind: FishKind) -> CGPoint {
        var point = middle
        for _ in 0..<400 {
            let next = CGPoint(x: point.x + way.dx, y: point.y + way.dy)
            if abs(next.y) >= halfHeight(kind, at: next.x) { break }
            point = next
        }
        return point
    }

    /// Half of the body's height at x: the curves of design/fish.mjs.
    private static func halfHeight(_ kind: FishKind, at x: CGFloat) -> CGFloat {
        let t = x / kind.halfLength
        let slim: CGFloat = kind == .loc || kind == .tre ? 0.5 : 0.38
        let curve: [(CGFloat, CGFloat)] = t > 0.2 ? [(0.2, 1), (0.68, 1), (0.98, 0.66), (0.98, 0)] : [(-0.68, 0.24), (-0.45, slim), (-0.2, 1), (0.2, 1)]
        guard t > -0.68 else { return 0.24 * kind.halfHeight }
        guard t < 0.98 else { return 0 }
        func at(_ s: CGFloat, _ pick: ((CGFloat, CGFloat)) -> CGFloat) -> CGFloat {
            let r = 1 - s
            return r * r * r * pick(curve[0]) + 3 * r * r * s * pick(curve[1]) + 3 * r * s * s * pick(curve[2]) + s * s * s * pick(curve[3])
        }
        var (low, high) = (CGFloat(0), CGFloat(1))
        for _ in 0..<16 {
            let s = (low + high) / 2
            if at(s, { $0.0 }) < t { low = s } else { high = s }
        }
        return at(low) { $0.1 } * kind.halfHeight
    }
}

extension FishKind {
    /// The eye's radius as a share of half the height, as in design/fish.mjs.
    var eyeShare: CGFloat {
        switch self {
        case .ro: 0.36
        case .loc: 0.46
        case .tre: 0.38
        case .chep: 0.32
        case .ho: 0.27
        }
    }

    fileprivate var flesh: UIColor {
        switch self {
        case .ro: UIColor(hex: 0xFFF1E3)
        case .loc: UIColor(hex: 0xFFF4EC)
        case .tre: UIColor(hex: 0xFFE9D2)
        case .chep: UIColor(hex: 0xFFDCCB)
        case .ho: UIColor(hex: 0xFFE4DE)
        }
    }
}
