import GameCore
import UIKit

/// Still pictures, drawn once with Core Graphics.
enum KitchenArt {
    /// The table, the cutting board and the vegetables around it.
    /// `board` is in UIKit coordinates (y goes down).
    static func background(size: CGSize, board: CGRect, oily: Bool) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            Palette.tile.setFill()
            cg.fill(CGRect(origin: .zero, size: size))
            Palette.tileLine.setStroke()
            cg.setLineWidth(3)
            for x in stride(from: size.width / 2 - 660, through: size.width, by: 66) {
                cg.strokeLineSegments(between: [CGPoint(x: x, y: 0), CGPoint(x: x, y: size.height)])
            }
            for y in stride(from: 33, through: size.height, by: 66) {
                cg.strokeLineSegments(between: [CGPoint(x: 0, y: y), CGPoint(x: size.width, y: y)])
            }
            wood(cg, board)
            if oily { oil(cg, board) }
            // Drawn after the board: the garnish lies on its corners.
            lime(cg, CGPoint(x: board.minX - 6, y: board.maxY - 26), radius: 25)
            lime(cg, CGPoint(x: board.minX - 26, y: board.maxY - 70), radius: 19)
            chili(cg, from: CGPoint(x: board.maxX - 12, y: board.maxY - 4), length: 58, angle: -1.05)
            chili(cg, from: CGPoint(x: board.maxX + 14, y: board.maxY - 2), length: 50, angle: -1.45)
            sauce(cg, CGPoint(x: board.maxX + 14, y: board.minY + 22), radius: 30)
            onion(cg, CGPoint(x: board.minX - 22, y: board.minY + 8))
        }
    }

    private static func wood(_ cg: CGContext, _ board: CGRect) {
        let shape = UIBezierPath(roundedRect: board, cornerRadius: 26)
        cg.saveGState()
        cg.setShadow(offset: CGSize(width: 0, height: 7), blur: 12, color: UIColor.black.withAlphaComponent(0.4).cgColor)
        Palette.woodEdge.setFill()
        UIBezierPath(roundedRect: board.offsetBy(dx: 0, dy: 6), cornerRadius: 26).fill()
        cg.restoreGState()
        Palette.wood.setFill()
        shape.fill()
        cg.saveGState()
        shape.addClip()
        // Planks and slow waves of grain.
        let plank = board.height / 5
        for row in 0..<5 {
            let top = board.minY + CGFloat(row) * plank
            if row % 2 == 1 {
                Palette.woodDark.withAlphaComponent(0.22).setFill()
                cg.fill(CGRect(x: board.minX, y: top, width: board.width, height: plank))
            }
            Palette.woodDark.withAlphaComponent(0.55).setStroke()
            for line in 1...3 {
                let y = top + plank * CGFloat(line) / 4
                let grain = UIBezierPath()
                grain.move(to: CGPoint(x: board.minX, y: y))
                for step in 1...8 {
                    let x = board.minX + board.width * CGFloat(step) / 8
                    let bend = CGFloat((step * 7 + row * 5 + line * 3) % 9 - 4)
                    grain.addQuadCurve(
                        to: CGPoint(x: x, y: y + bend * 0.5),
                        controlPoint: CGPoint(x: x - board.width / 16, y: y + bend))
                }
                grain.lineWidth = line == 2 ? 1.6 : 0.8
                grain.stroke()
            }
        }
        cg.restoreGState()
        Palette.woodEdge.withAlphaComponent(0.6).setStroke()
        shape.lineWidth = 3
        shape.stroke()
        UIColor.white.withAlphaComponent(0.35).setStroke()
        let shine = UIBezierPath(roundedRect: board.insetBy(dx: 5, dy: 5), cornerRadius: 22)
        shine.lineWidth = 1.5
        shine.stroke()
    }

    /// Shiny puddles.
    private static func oil(_ cg: CGContext, _ board: CGRect) {
        for (x, y, w, h) in [(0.2, 0.3, 0.24, 0.2), (0.62, 0.62, 0.3, 0.22), (0.78, 0.2, 0.16, 0.14), (0.36, 0.76, 0.18, 0.13)] {
            let puddle = CGRect(
                x: board.minX + board.width * (x - w / 2), y: board.minY + board.height * (y - h / 2),
                width: board.width * w, height: board.height * h)
            UIColor(hex: 0xF2C230).withAlphaComponent(0.42).setFill()
            UIBezierPath(ovalIn: puddle).fill()
            UIColor.white.withAlphaComponent(0.6).setFill()
            UIBezierPath(
                ovalIn: CGRect(
                    x: puddle.minX + puddle.width * 0.18, y: puddle.minY + puddle.height * 0.2,
                    width: puddle.width * 0.26, height: puddle.height * 0.14)
            ).fill()
        }
    }

    private static func lime(_ cg: CGContext, _ centre: CGPoint, radius: CGFloat) {
        circle(centre, radius, UIColor(hex: 0x5E9A2B))
        circle(centre, radius * 0.86, UIColor(hex: 0xEDF6C6))
        for i in 0..<8 {
            let start = CGFloat(i) * .pi / 4 + 0.07
            let wedge = UIBezierPath()
            let middle = start + 0.32
            wedge.move(to: CGPoint(x: centre.x + cos(middle) * radius * 0.12, y: centre.y + sin(middle) * radius * 0.12))
            wedge.addArc(withCenter: centre, radius: radius * 0.76, startAngle: start, endAngle: start + 0.64, clockwise: true)
            wedge.close()
            UIColor(hex: 0xB5D957).setFill()
            wedge.fill()
        }
    }

    private static func chili(_ cg: CGContext, from tip: CGPoint, length: CGFloat, angle: CGFloat) {
        cg.saveGState()
        cg.translateBy(x: tip.x, y: tip.y)
        cg.rotate(by: angle)
        let pod = UIBezierPath()
        pod.move(to: .zero)
        pod.addQuadCurve(to: CGPoint(x: length, y: -9), controlPoint: CGPoint(x: length * 0.4, y: -14))
        pod.addQuadCurve(to: CGPoint(x: length, y: 9), controlPoint: CGPoint(x: length + 7, y: 0))
        pod.addQuadCurve(to: .zero, controlPoint: CGPoint(x: length * 0.45, y: 9))
        Palette.chili.setFill()
        pod.fill()
        let shine = UIBezierPath()
        shine.move(to: CGPoint(x: length * 0.35, y: -4))
        shine.addQuadCurve(to: CGPoint(x: length * 0.85, y: -4), controlPoint: CGPoint(x: length * 0.6, y: -8))
        UIColor.white.withAlphaComponent(0.6).setStroke()
        shine.lineWidth = 2.5
        shine.lineCapStyle = .round
        shine.stroke()
        let stem = UIBezierPath()
        stem.move(to: CGPoint(x: length + 2, y: 0))
        stem.addQuadCurve(to: CGPoint(x: length + 17, y: -8), controlPoint: CGPoint(x: length + 12, y: 2))
        UIColor(hex: 0x4F8A2C).setStroke()
        stem.lineWidth = 5
        stem.lineCapStyle = .round
        stem.stroke()
        cg.restoreGState()
    }

    /// A small bowl of fish sauce.
    private static func sauce(_ cg: CGContext, _ centre: CGPoint, radius: CGFloat) {
        circle(CGPoint(x: centre.x, y: centre.y + 4), radius, UIColor.black.withAlphaComponent(0.25))
        circle(centre, radius, .white)
        circle(centre, radius * 0.9, UIColor(hex: 0x3E7CB8))
        circle(centre, radius * 0.82, .white)
        circle(centre, radius * 0.74, UIColor(hex: 0xB4541A))
        for (x, y) in [(-0.3, -0.1), (0.2, 0.25), (0.25, -0.3), (-0.1, 0.4)] {
            circle(CGPoint(x: centre.x + radius * x, y: centre.y + radius * y), radius * 0.09, Palette.chili)
        }
    }

    /// Two stalks of spring onion.
    private static func onion(_ cg: CGContext, _ root: CGPoint) {
        for shift in [0.0, 13.0] {
            let stalk = UIBezierPath()
            stalk.move(to: CGPoint(x: root.x + shift, y: root.y))
            stalk.addQuadCurve(
                to: CGPoint(x: root.x - 12 + shift, y: root.y + 118),
                controlPoint: CGPoint(x: root.x + 12 + shift, y: root.y + 60))
            stalk.lineCapStyle = .round
            stalk.lineWidth = 9
            UIColor(hex: 0x4F9A3A).setStroke()
            stalk.stroke()
            circle(CGPoint(x: root.x + shift, y: root.y), 8, .white)
        }
    }

    private static func circle(_ centre: CGPoint, _ radius: CGFloat, _ color: UIColor) {
        color.setFill()
        UIBezierPath(arcCenter: centre, radius: radius, startAngle: 0, endAngle: 2 * .pi, clockwise: true).fill()
    }

    // MARK: Knives

    /// The knife is seen from above, so the blade is a thin upright shape.
    static let knifeSize = CGSize(width: 64, height: 344)
    /// The centre of the blade in the picture.
    static let bladeCentre = CGPoint(x: 32, y: 108)

    static func knife(_ style: KnifeStyle) -> UIImage {
        let (light, dark, handle, ring): (UInt32, UInt32, UInt32, UInt32) =
            switch style {
            case .thep: (0xF4F8FA, 0x9FB2BD, 0x7A4526, 0xD9A441)
            case .tre: (0xE9F6EE, 0x7FB09A, 0xC9B458, 0x6E8F2E)
            case .vang: (0xFFF3B0, 0xE0A320, 0xB3261E, 0xFFD65A)
            }
        return UIGraphicsImageRenderer(size: knifeSize).image { context in
            let cg = context.cgContext
            let blade = UIBezierPath()
            blade.move(to: CGPoint(x: 32, y: 6))
            blade.addQuadCurve(to: CGPoint(x: 45, y: 40), controlPoint: CGPoint(x: 44, y: 14))
            blade.addLine(to: CGPoint(x: 45, y: 210))
            blade.addLine(to: CGPoint(x: 19, y: 210))
            blade.addLine(to: CGPoint(x: 19, y: 40))
            blade.addQuadCurve(to: CGPoint(x: 32, y: 6), controlPoint: CGPoint(x: 20, y: 14))
            blade.close()
            UIColor(hex: light).setFill()
            blade.fill()
            cg.saveGState()
            blade.addClip()
            UIColor(hex: dark).setFill()
            cg.fill(CGRect(x: 33, y: 0, width: 20, height: 220))
            cg.restoreGState()
            Palette.ink.setStroke()
            blade.lineWidth = 3
            blade.lineJoinStyle = .round
            blade.stroke()

            let grip = UIBezierPath(roundedRect: CGRect(x: 17, y: 222, width: 30, height: 116), cornerRadius: 14)
            UIColor(hex: handle).setFill()
            grip.fill()
            if style == .tre {
                UIColor(hex: 0x8F7A2C).setFill()
                for y in [252.0, 284, 314] { cg.fill(CGRect(x: 17, y: y, width: 30, height: 4)) }
            } else {
                for y in [248.0, 280, 312] { circle(CGPoint(x: 32, y: y), 4, UIColor(hex: ring)) }
            }
            grip.lineWidth = 3
            grip.stroke()
            let collar = UIBezierPath(roundedRect: CGRect(x: 15, y: 206, width: 34, height: 18), cornerRadius: 6)
            UIColor(hex: ring).setFill()
            collar.fill()
            collar.lineWidth = 3
            collar.stroke()
        }
    }

    /// A soft round cloud.
    static func steam(diameter: CGFloat) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter)).image { context in
            let colors = [UIColor.white.withAlphaComponent(0.85).cgColor, UIColor.white.withAlphaComponent(0.55).cgColor, UIColor.white.withAlphaComponent(0).cgColor]
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 0.5, 1]) else { return }
            let centre = CGPoint(x: diameter / 2, y: diameter / 2)
            context.cgContext.drawRadialGradient(gradient, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: diameter / 2, options: [])
        }
    }
}
