import GameCore
import SpriteKit
import SwiftUI

/// Textures from the asset catalog, made by design/render.mjs.
@MainActor
enum Art {
    private static var cache: [String: SKTexture] = [:]

    static func texture(_ name: String) -> SKTexture {
        if let texture = cache[name] { return texture }
        let texture = SKTexture(imageNamed: name)
        // The scenery is big and changes with the level, so SpriteKit may drop it.
        if !name.hasSuffix("-back"), !name.hasSuffix("-board") { cache[name] = texture }
        return texture
    }

    static func sprite(_ name: String, width: CGFloat, height: CGFloat) -> SKSpriteNode {
        SKSpriteNode(texture: texture(name), size: CGSize(width: width, height: height))
    }

    /// A small picture for a SwiftUI view.
    static func image(_ name: String) -> Image { Image(decorative: texture(name).cgImage(), scale: 2) }

    /// Loads what every level uses, so the first chop does not stutter.
    static func preload() {
        let parts = FishKind.allCases.flatMap { kind in
            ["body", "tail", "head", "rump", "slice"].map { "\(kind.rawValue)-\($0)" }
        }
        let effects = ["pupil", "eyeDizzy", "line", "starYellow", "shadow", "mark", "scale", "aim", "hand", "ring", "smoke", "glow"]
        SKTexture.preload((parts + effects).map(texture)) {}
    }

    // MARK: Speech bubbles

    private static let bubbleScale: CGFloat = 2

    /// A speech bubble in board units, drawn once for each text.
    static func bubble(_ text: String) -> SKTexture {
        if let texture = cache[text] { return texture }
        let base = UIFont.systemFont(ofSize: 34 * bubbleScale, weight: .heavy)
        let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 0) } ?? base
        let words = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: Palette.ink])
        let size = words.size()
        let box = CGSize(width: size.width + 52 * bubbleScale, height: 66 * bubbleScale)
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: box.width + 8, height: box.height + 8), format: .init(for: .init(displayScale: 1))
        ).image { _ in
            let shape = UIBezierPath(
                roundedRect: CGRect(origin: CGPoint(x: 4, y: 4), size: box), cornerRadius: box.height / 2)
            UIColor.white.setFill()
            shape.fill()
            Palette.ink.setStroke()
            shape.lineWidth = 4 * bubbleScale
            shape.stroke()
            words.draw(at: CGPoint(x: 4 + (box.width - size.width) / 2, y: 4 + (box.height - size.height) / 2))
        }
        let texture = SKTexture(image: image)
        cache[text] = texture
        return texture
    }

    static func bubbleSize(_ texture: SKTexture) -> CGSize {
        let size = texture.size()
        return CGSize(width: size.width / bubbleScale, height: size.height / bubbleScale)
    }
}

/// Words the fish say.
enum Talk {
    static let teases = [
        "Lêu lêu!", "Hụt rồi nha!", "Dao cùn hả?", "Tui ở đây nè!", "Suýt nữa thôi!", "Né đẹp chưa?",
        "Còn lâu nhé!", "Chặt cái thớt hả?", "Chậm xíu rồi!", "Lì đòn lắm nha!", "Hihi, trượt!", "Gãi ngứa hả?",
    ]
    static let bossHits = ["Ui da! Giỏi đó!", "Tui giận rồi nha!"]
}
