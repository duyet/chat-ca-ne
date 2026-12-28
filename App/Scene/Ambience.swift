import GameCore
import SpriteKit

/// The small things that move around the board. Nothing here covers the fish
/// clearly, and with Reduce Motion it all stands still.
@MainActor
enum Ambience {
    /// `board` is the playing area in scene coordinates, and `fill` the scale of
    /// the backdrop.
    static func add(_ setting: Setting, to layer: SKNode, size: CGSize, board: CGRect, fill: CGFloat, calm: Bool) {
        layer.removeAllChildren()
        switch setting {
        case .home: sunDust(layer, size, calm)
        case .river: ripples(layer, size, fill, calm)
        case .stall: bulbs(layer, size, board, calm)
        case .tet: petals(layer, size, calm)
        case .restaurant: panSteam(layer, board, calm)
        }
    }

    private static func sunDust(_ layer: SKNode, _ size: CGSize, _ calm: Bool) {
        for i in 0..<12 {
            let mote = Art.sprite("glow", width: 12, height: 12)
            mote.color = UIColor(hex: 0xFFF2B0)
            mote.colorBlendFactor = 1
            mote.alpha = 0.65
            mote.position = CGPoint(
                x: size.width * (0.06 + 0.075 * CGFloat(i)), y: size.height * (0.92 - 0.07 * CGFloat(i * 5 % 12)))
            layer.addChild(mote)
            guard !calm else { continue }
            let drift = SKAction.moveBy(x: 26, y: -34, duration: 3.5 + Double(i % 4))
            drift.timingMode = .easeInEaseOut
            mote.run(.repeatForever(.sequence([drift, drift.reversed()])))
            mote.run(.repeatForever(.sequence([.fadeAlpha(to: 0.2, duration: 1.4 + Double(i % 3) * 0.5), .fadeAlpha(to: 0.75, duration: 1.3)])))
        }
    }

    private static func ripples(_ layer: SKNode, _ size: CGSize, _ fill: CGFloat, _ calm: Bool) {
        // Only on the water at both ends of the backdrop, which is 1600 wide.
        for i in 0..<10 {
            let ripple = Art.sprite("ripple", width: 54, height: 17)
            let isLeft = i % 2 == 0
            ripple.position = CGPoint(
                x: size.width / 2 + (isLeft ? -780 + 18 * CGFloat(i % 5) : 672 + 18 * CGFloat(i % 5)) * fill,
                y: size.height * (0.08 + 0.094 * CGFloat(i)))
            // Under the board and everything that lies beside it.
            ripple.zPosition = -12
            ripple.alpha = 0.6
            layer.addChild(ripple)
            guard !calm else { continue }
            let drift = SKAction.group([
                .moveBy(x: 18, y: 0, duration: 2.4), .sequence([.fadeAlpha(to: 0.8, duration: 1.2), .fadeAlpha(to: 0, duration: 1.2)]),
            ])
            ripple.run(.sequence([.wait(forDuration: Double(i) * 0.37), .repeatForever(.sequence([drift, .moveBy(x: -18, y: 0, duration: 0)]))]))
        }
    }

    private static func bulbs(_ layer: SKNode, _ size: CGSize, _ board: CGRect, _ calm: Bool) {
        let count = 8
        for i in 0..<count {
            let x = size.width * (CGFloat(i) + 0.5) / CGFloat(count)
            // The string sags in the middle.
            let along = (x / size.width - 0.5) * 2
            let y = size.height - 16 - (1 - along * along) * 9
            let light = Art.sprite("glow", width: 120, height: 120)
            light.color = UIColor(hex: 0xFFB84A)
            light.colorBlendFactor = 1
            light.blendMode = .add
            light.alpha = 0.5
            light.position = CGPoint(x: x, y: y - 6)
            layer.addChild(light)
            let bulb = Art.sprite("bulb", width: 24, height: 36)
            bulb.position = CGPoint(x: x, y: y)
            bulb.zPosition = 0.1
            layer.addChild(bulb)
            guard !calm else { continue }
            light.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.28, duration: 0.9 + Double(i % 3) * 0.35), .fadeAlpha(to: 0.6, duration: 0.8 + Double(i % 4) * 0.2),
            ])))
        }
        smoke(layer, from: CGPoint(x: board.minX - board.width * 0.07, y: board.minY + board.height * 0.24), calm: calm, alpha: 0.4)
    }

    private static func petals(_ layer: SKNode, _ size: CGSize, _ calm: Bool) {
        for i in 0..<12 {
            let petal = Art.sprite("petal", width: 15, height: 15)
            let x = size.width * CGFloat((i * 7) % 12) / 12 + 20
            petal.zRotation = CGFloat(i)
            layer.addChild(petal)
            guard !calm else {
                petal.position = CGPoint(x: x, y: size.height * CGFloat(i % 6) / 6)
                continue
            }
            petal.position = CGPoint(x: x, y: size.height + 20)
            let time = 6.5 + Double(i % 5)
            let fall = SKAction.group([
                .moveBy(x: -70, y: -size.height - 40, duration: time), .rotate(byAngle: 7, duration: time),
            ])
            petal.run(.sequence([.wait(forDuration: Double(i) * 0.8), .repeatForever(.sequence([fall, .move(to: petal.position, duration: 0)]))]))
        }
    }

    private static func panSteam(_ layer: SKNode, _ board: CGRect, _ calm: Bool) {
        smoke(layer, from: CGPoint(x: board.minX - board.width * 0.065, y: board.minY + board.height * 0.28), calm: calm, alpha: 0.5)
        smoke(layer, from: CGPoint(x: board.maxX + board.width * 0.07, y: board.minY + board.height * 0.45), calm: calm, alpha: 0.35)
    }

    private static func smoke(_ layer: SKNode, from point: CGPoint, calm: Bool, alpha: CGFloat) {
        for i in 0..<4 {
            let puff = Art.sprite("smoke", width: 60, height: 60)
            puff.position = CGPoint(x: point.x, y: point.y + (calm ? CGFloat(i) * 22 : 0))
            puff.alpha = calm ? alpha * 0.5 : 0
            puff.zPosition = 0.2
            layer.addChild(puff)
            guard !calm else { continue }
            puff.setScale(0.5)
            let rise = SKAction.group([
                .moveBy(x: i % 2 == 0 ? 14 : -14, y: 110, duration: 3.2), .scale(to: 1.5, duration: 3.2),
                .sequence([.fadeAlpha(to: alpha, duration: 0.7), .fadeOut(withDuration: 2.5)]),
            ])
            let back = SKAction.group([.move(to: point, duration: 0), .scale(to: 0.5, duration: 0)])
            puff.run(.sequence([.wait(forDuration: Double(i) * 0.8), .repeatForever(.sequence([rise, back]))]))
        }
    }
}
