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

    private static var pictures: [String: CGImage] = [:]

    /// The pixels, to paint with. Reading them back from a texture can stop the
    /// game for a moment, so that is the last resort, and they are kept.
    static func picture(_ name: String) -> CGImage {
        if let picture = pictures[name] { return picture }
        let texture = texture(name)
        var picture = UIImage(named: name)?.cgImage
        // An atlas may trim the clear edges, and then the drawing would move.
        if let size = picture.map({ CGSize(width: $0.width, height: $0.height) }),
            abs(size.width - texture.size().width) > 1 || abs(size.height - texture.size().height) > 1
        { picture = nil }
        let kept = picture ?? texture.cgImage()
        pictures[name] = kept
        return kept
    }

    /// Reads pictures now that a chop will need soon.
    static func keep(_ names: [String]) {
        SKTexture.preload(names.map(texture)) {}
        for name in names { _ = picture(name) }
    }

    static func sprite(_ name: String, width: CGFloat, height: CGFloat) -> SKSpriteNode {
        SKSpriteNode(texture: texture(name), size: CGSize(width: width, height: height))
    }

    /// A small picture for a SwiftUI view.
    static func image(_ name: String) -> Image { Image(decorative: picture(name), scale: 2) }

    /// Loads what every level uses, so the first chop does not stutter.
    static func preload() {
        let parts = FishKind.allCases.flatMap { kind in
            ["body", "tail"].map { "\(kind.rawValue)-\($0)" }
        }
        let effects = [
            "pupil", "eyeDizzy", "lid", "tongue", "sweat", "zed", "flag", "line", "starYellow", "shadow", "scale", "aim",
            "hand", "ring", "smoke", "glow", "edge", "splat", "spill", "tip", "wound", "graze", "crumb",
            "notch", "parry-knife", "parry-broken", "parry-shard", "clang", "oar", "whistle", "salt-ring", "lid-wall", "shield",
        ] + Trick.allCases.dropFirst().map(\.picture) + Tool.allCases.map(\.picture) + Role.allCases.map(\.picture)
        let toppings = ToppingKind.allCases.map { "top-\($0.rawValue)" }
        SKTexture.preload((parts + effects + toppings).map(texture)) {}
    }

    /// A sign of the system in one colour.
    static func symbol(_ name: String, size: CGFloat) -> SKTexture {
        if let texture = cache[name] { return texture }
        let picture = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: .black)) ?? UIImage()
        let texture = SKTexture(image: UIGraphicsImageRenderer(size: picture.size).image { _ in picture.withTintColor(Palette.ink).draw(at: .zero) })
        cache[name] = texture
        return texture
    }

    // MARK: Toppings

    /// The margin around a topping in its picture, as in design/toppings.mjs.
    private static let margin: CGFloat = 12

    static func topping(_ kind: ToppingKind) -> SKSpriteNode {
        sprite(
            "top-\(kind.rawValue)", width: 2 * (CGFloat(kind.halfWidth) + margin),
            height: 2 * (CGFloat(kind.halfHeight) + margin))
    }

    /// The part of a topping inside the piece's outline, with a pale face where
    /// a blade went through. Its anchor is the centre of the whole topping.
    static func piece(_ piece: Piece) -> @Sendable () -> Drawing {
        let kind = piece.stuff.topping ?? .tomato
        let whole = CGSize(width: 2 * (kind.halfWidth + margin), height: 2 * (kind.halfHeight + margin))
        let picture = UIImage(cgImage: picture("top-\(kind.rawValue)"))
        return {
            // Only as big as the piece, because a chop may make many of them.
            let (xs, ys) = (piece.outline.map(\.x), piece.outline.map(\.y))
            let box = CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
                .insetBy(dx: -3, dy: -3).integral
            return Drawing(area: box) { draw(piece, kind, picture, whole: whole, box) }
        }
    }

    nonisolated private static func draw(_ piece: Piece, _ kind: ToppingKind, _ picture: UIImage, whole: CGSize, _ box: CGRect) -> UIImage {
        // The picture's y goes down.
        let points = piece.outline.map { CGPoint(x: $0.x - box.minX, y: box.maxY - $0.y) }
        return UIGraphicsImageRenderer(size: box.size, format: .init(for: .init(displayScale: 2))).image { _ in
            let shape = UIBezierPath()
            for (i, point) in points.enumerated() { i == 0 ? shape.move(to: point) : shape.addLine(to: point) }
            shape.close()
            shape.addClip()
            picture.draw(in: CGRect(origin: CGPoint(x: -whole.width / 2 - box.minX, y: box.maxY - whole.height / 2), size: whole))
            for i in points.indices {
                let (a, b) = (piece.outline[i], piece.outline[(i + 1) % points.count])
                // The skin of the topping is an ellipse; an edge inside it is a cut.
                let middle = (a + b) * 0.5
                let x = middle.x / kind.halfWidth, y = middle.y / kind.halfHeight
                guard x * x + y * y < 0.94 else { continue }
                let face = UIBezierPath()
                face.move(to: points[i])
                face.addLine(to: points[(i + 1) % points.count])
                let wide = min(22, box.width * 0.6)
                for (width, color) in [(wide, kind.flesh), (wide * 0.55, kind.flesh.lighter), (4.5, Palette.ink)] {
                    color.setStroke()
                    face.lineWidth = width
                    face.stroke()
                }
            }
        }
    }

    /// A blade went in here and not all the way through.
    static func notch(long: CGFloat) -> SKSpriteNode { sprite("notch", width: 18, height: max(20, long)) }

    // MARK: Words

    nonisolated private static let scale: CGFloat = 2

    nonisolated static func font(_ size: CGFloat) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: .heavy)
        return base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 0) } ?? base
    }

    /// The words of a speech bubble.
    nonisolated private static func speech(_ text: String) -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineSpacing = -2
        return NSAttributedString(
            string: text, attributes: [.font: font(34), .foregroundColor: Palette.ink, .paragraphStyle: style])
    }

    /// A speech bubble in board units, one or two lines, and how big it is.
    static func bubble(_ text: String) -> (size: CGSize, draw: @Sendable () -> UIImage) {
        let words = speech(text)
        let limit = CGSize(width: Bubble.mostWidth, height: 200)
        var size = words.boundingRect(with: limit, options: [.usesLineFragmentOrigin], context: nil).size
        if size.height > 50 {
            // Two lines of about the same length look better than one and a bit.
            let narrow = CGSize(width: max(size.width * 0.62, words.size().width * 0.56), height: 200)
            let other = words.boundingRect(with: narrow, options: [.usesLineFragmentOrigin], context: nil).size
            if other.height <= size.height { size = other }
        }
        let box = CGSize(width: ceil(size.width) + 44, height: ceil(size.height) + 22)
        let whole = CGSize(width: box.width + 6, height: box.height + 6)
        return (whole, { [size] in draw(text, size, box, whole) })
    }

    nonisolated private static func draw(_ text: String, _ size: CGSize, _ box: CGSize, _ whole: CGSize) -> UIImage {
        UIGraphicsImageRenderer(size: whole, format: .init(for: .init(displayScale: scale))).image { _ in
            let shape = UIBezierPath(
                roundedRect: CGRect(origin: CGPoint(x: 3, y: 3), size: box), cornerRadius: min(box.height / 2, 32))
            UIColor.white.setFill()
            shape.fill()
            Palette.ink.setStroke()
            shape.lineWidth = 4
            shape.stroke()
            speech(text).draw(
                with: CGRect(x: 3 + (box.width - size.width) / 2, y: 3 + (box.height - size.height) / 2, width: size.width + 1, height: size.height),
                options: [.usesLineFragmentOrigin], context: nil)
        }
    }

    /// Short words with a dark edge, such as points.
    nonisolated static func label(_ text: String, size: CGFloat, color: UIColor) -> UIImage {
        let edge = NSAttributedString(
            string: text,
            attributes: [.font: font(size), .foregroundColor: Palette.ink, .strokeColor: Palette.ink, .strokeWidth: -9])
        let words = NSAttributedString(string: text, attributes: [.font: font(size), .foregroundColor: color])
        let box = words.size()
        return UIGraphicsImageRenderer(
            size: CGSize(width: ceil(box.width) + 8, height: ceil(box.height) + 4), format: .init(for: .init(displayScale: scale))
        ).image { _ in
            // All the edges first: marks over a letter, as in Thai, lie on it.
            edge.draw(at: CGPoint(x: 4, y: 2))
            words.draw(at: CGPoint(x: 4, y: 2))
        }
    }
}

extension ToppingKind {
    /// What it looks like inside.
    fileprivate var flesh: UIColor {
        switch self {
        case .tomato: UIColor(hex: 0xF7705A)
        case .chilli: UIColor(hex: 0xFFC46B)
        case .lime: UIColor(hex: 0xC9E67A)
        case .ice: UIColor(hex: 0xD6F4FF)
        case .onion: UIColor(hex: 0xF3D3E6)
        case .herbs: UIColor(hex: 0xA9DB83)
        case .pepper: UIColor(hex: 0xC8B39A)
        case .cucumber: UIColor(hex: 0xD3EDA6)
        case .carrot: UIColor(hex: 0xFFB45E)
        case .lotus: UIColor(hex: 0xF7E6CF)
        case .okra: UIColor(hex: 0xD9EFA8)
        case .taro: UIColor(hex: 0xE3F2C4)
        case .tofu, .mushroom, .noodles: UIColor(hex: 0xFFF6E2)
        case .lemongrass: UIColor(hex: 0xF0EBC0)
        case .garlic: UIColor(hex: 0xFFF3D6)
        case .shallot: UIColor(hex: 0xEBC3DA)
        case .shrimp: UIColor(hex: 0xFFD3C2)
        case .pineapple: UIColor(hex: 0xFFDF5E)
        case .coconut: UIColor(hex: 0xFFFFFF)
        case .sauce, .bowl, .chopsticks, .golden, .egg: UIColor(hex: 0xFFE3B0)
        }
    }
}

extension UIColor {
    fileprivate var lighter: UIColor {
        var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: (r + 1) / 2, green: (g + 1) / 2, blue: (b + 1) / 2, alpha: a)
    }
}
