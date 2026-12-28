import GameCore
import SpriteKit
import Synchronization

/// Cuts the picture of a fish along the line where the blade went through.
enum FishCut {
    /// A mark from an earlier chop, on the body.
    struct Scar: Sendable {
        var isDeep: Bool
        var place: CGPoint
        var size: CGSize
        var angle: CGFloat
    }

    /// The uncut fish as one picture, with all its marks and shut eyes. The
    /// first slice that needs it draws it, away from the main thread.
    final class Whole: Sendable {
        /// From the tip of the tail to the nose, in the body's units.
        let area: CGRect
        private let draw: @Sendable () -> UIImage
        private let drawn = Mutex<UIImage?>(nil)

        init(area: CGRect, draw: @escaping @Sendable () -> UIImage) { (self.area, self.draw) = (area, draw) }

        var picture: UIImage {
            drawn.withLock { drawn in
                let picture = drawn ?? draw()
                drawn = picture
                return picture
            }
        }
    }

    /// One blade that went through, and which side of it is left.
    struct Face {
        /// The two ends of what can be seen of it.
        var ends: (CGPoint, CGPoint)
        /// -1 keeps the side of the tail.
        var side: CGFloat

        fileprivate var middle: CGPoint { CGPoint(x: (ends.0.x + ends.1.x) / 2, y: (ends.0.y + ends.1.y) / 2) }
        /// Along the blade, going up.
        fileprivate var along: CGVector {
            let (x, y) = (ends.1.x - ends.0.x, ends.1.y - ends.0.y)
            let size = max(hypot(x, y), 0.001) * (y < 0 ? -1 : 1)
            return CGVector(dx: x / size, dy: y / size)
        }
    }

    /// What is left of the fish, seen as it faces right.
    struct Shape {
        var faces: [Face]
        /// What it covers, without the fins.
        var box: CGRect

        init(faces: [Face], box: CGRect) { (self.faces, self.box) = (faces, box) }

        init(_ piece: Piece, side: Double) {
            func point(_ one: Vec) -> CGPoint { CGPoint(x: one.x * side, y: one.y) }
            let edge = piece.outline.map(point)
            let (xs, ys) = (edge.map(\.x), edge.map(\.y))
            box = CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
            let core = CGPoint(x: box.midX, y: box.midY)
            faces = piece.faces.compactMap { from, to in
                let (a, b) = (point(from), point(to))
                let line = CGVector(dx: b.x - a.x, dy: b.y - a.y)
                let long = max(hypot(line.dx, line.dy), 0.001)
                func off(_ p: CGPoint) -> CGFloat { ((p.x - a.x) * line.dy - (p.y - a.y) * line.dx) / long }
                // Later blades may have taken a part of this edge, or all of it.
                let left = edge.filter { abs(off($0)) < 0.5 }
                guard let first = left.min(by: { $0.y < $1.y }), let last = left.max(by: { $0.y < $1.y }), first != last else { return nil }
                let middle = CGPoint(x: (first.x + last.x) / 2, y: (first.y + last.y) / 2)
                let up = line.dy < 0 ? -1.0 : 1.0
                // The side where the piece lies, to the right of the blade going up.
                return Face(ends: (first, last), side: off(core) - off(middle) > 0 ? up : -up)
            }
        }
    }

    /// The tail half and the head half, to play cut in half. Both have the
    /// body's centre where the fish has it, so side by side they look whole.
    @MainActor static func halves(of kind: FishKind, look: String, offset: CGFloat, scars: [Scar]) -> [SKSpriteNode] {
        let whole = whole(of: kind, look: look, scars: scars)
        let middle = CGPoint(x: offset * kind.halfLength, y: 0)
        let high = halfHeight(kind, at: middle.x)
        let ends = (CGPoint(x: middle.x, y: -high), CGPoint(x: middle.x, y: high))
        return ([-1, 1] as [CGFloat]).map { side in
            let edge = side * CGFloat(kind.halfLength) * 1.2
            let box = CGRect(x: min(edge, middle.x), y: -kind.halfHeight, width: abs(edge - middle.x), height: 2 * kind.halfHeight)
            let half = slice(of: whole, kind, Shape(faces: [Face(ends: ends, side: side)], box: box))
            let node = SKSpriteNode(texture: SKTexture(image: half.draw()), size: half.area.size)
            node.anchorPoint = half.anchor
            return node
        }
    }

    /// Cuts one piece out of the whole picture. Its centre stays the fish's.
    static func slice(of whole: Whole, _ kind: FishKind, _ shape: Shape) -> Drawing {
        // The fins stand out above and below, and the tail fin behind.
        var area = shape.box.insetBy(dx: -0.4 * kind.halfHeight, dy: -0.8 * kind.halfHeight)
        if !shape.faces.contains(where: { $0.side > 0 }) { area = area.union(CGRect(x: whole.area.minX, y: area.minY, width: 1, height: area.height)) }
        if !shape.faces.contains(where: { $0.side < 0 }) { area = area.union(CGRect(x: whole.area.maxX - 1, y: area.minY, width: 1, height: area.height)) }
        let frame = area.intersection(whole.area).integral
        return Drawing(area: frame) {
            render(frame) { context in
                context.saveGState()
                for face in shape.faces {
                    context.addPath(field(face, frame))
                    context.clip()
                }
                context.draw(whole.picture.cgImage!, in: whole.area)
                context.restoreGState()
                for face in shape.faces { draw(face, of: kind, thick: shape.box.width, frame, context) }
            }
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

    @MainActor static func whole(of kind: FishKind, look: String, scars: [Scar]) -> Whole {
        let (length, high) = (CGFloat(kind.halfLength), CGFloat(kind.halfHeight))
        let area = CGRect(x: -2.02 * length, y: -1.8 * high, width: 3.42 * length, height: 3.6 * high)
        let canvas = CGRect(x: -1.35 * length, y: -1.8 * high, width: 2.7 * length, height: 3.6 * high)
        let eye = CGPoint(x: 0.62 * length, y: 0.28 * high)
        let radius = kind.eyeShare * high
        let (tail, body) = (Art.picture("\(look)-tail"), Art.picture("\(look)-body"))
        let marks = scars.map { (scar: $0, picture: Art.picture($0.isDeep ? "wound" : "graze")) }
        return Whole(area: area) { render(area) { context in
            context.draw(tail, in: canvas.offsetBy(dx: -0.62 * length, dy: 0))
            context.draw(body, in: canvas)
            for (scar, picture) in marks {
                context.saveGState()
                context.translateBy(x: scar.place.x, y: scar.place.y)
                context.rotate(by: scar.angle)
                context.draw(
                    picture,
                    in: CGRect(x: -scar.size.width / 2, y: -scar.size.height / 2, width: scar.size.width, height: scar.size.height))
                context.restoreGState()
            }
            // Shut, like after a good meal.
            context.setStrokeColor(Palette.ink.cgColor)
            context.setLineWidth(max(4, radius * 0.22))
            context.setLineCap(.round)
            context.addArc(center: CGPoint(x: eye.x, y: eye.y - radius * 0.25), radius: radius * 0.6, startAngle: 0.35, endAngle: .pi - 0.35, clockwise: false)
            context.strokePath()
        } }
    }

    /// Everything on the side of the blade's line that is left.
    private static func field(_ face: Face, _ area: CGRect) -> CGPath {
        let (middle, along, side) = (face.middle, face.along, face.side)
        let far = (area.width + area.height) * 2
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

    /// The cut face: skin, pale flesh in layers and the round bone. The side of
    /// the tail turns its face to us, and the side of the head shows half of it.
    private static func draw(_ face: Face, of kind: FishKind, thick: CGFloat, _ area: CGRect, _ context: CGContext) {
        let half = hypot(face.ends.0.x - face.ends.1.x, face.ends.0.y - face.ends.1.y) / 2
        guard half > 4 else { return }
        // A thin slice must not vanish behind its own face.
        let wide = min(half * 0.34, max(6, thick * 0.55))
        let (centre, along) = (face.middle, face.along)
        context.saveGState()
        if face.side > 0 {
            context.addPath(field(face, area))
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
