import GameCore
import SpriteKit

/// Everything that chopping leaves on the board: cuts, torn fibres and stains.
/// New marks are sprites. Now and then the older ones are painted into one
/// picture as big as the board, so chop 500 costs no more than chop 5.
@MainActor
final class CutMarks: SKNode {
    /// A picture from Cuts.spriteatlas and where it lies on the board.
    struct Mark: Sendable {
        var name: String
        var place: CGPoint
        var size: CGSize
        var angle: CGFloat = 0
        var alpha: CGFloat = 1
    }

    /// How many marks may be sprites before the older half is painted.
    private static let most = 48

    private let wood: Setting
    private let paint = Paint()
    private let painted = SKSpriteNode()
    private var fresh: [(mark: Mark, node: SKSpriteNode)] = []
    private var isPainting = false
    private var count = 0

    init(wood: Setting) {
        self.wood = wood
        super.init()
        painted.size = Paint.board
        painted.position = CGPoint(x: Paint.board.width / 2, y: Paint.board.height / 2)
        painted.isHidden = true
        addChild(painted)
        Art.keep(
            Set(KnifeStyle.allCases.map(\.edge)).flatMap { edge in
                (0..<3).map { "cut-\(wood.rawValue)-\(edge)-\($0)" } + ["cut-\(wood.rawValue)-\(edge)-long"]
            } + (0..<3).map { "fray-\(wood.rawValue)-\($0)" })
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// The cut of one chop. `upgrades` makes a sharper knife cut finer and longer.
    func cut(_ chop: Chop, at point: Vec, with knife: KnifeStyle, upgrades: Int) {
        count += 1
        let place = CGPoint(x: point.x, y: point.y)
        // The grain runs from left to right.
        let across = abs(cos(chop.angle))
        let sharp = 1 - 0.05 * CGFloat(upgrades)
        // Along the grain the wood opens in a long thin split.
        var width = 40 * sharp * (0.75 + 0.25 * across) * .random(in: 0.88...1.12)
        var height = 130 * (1.15 - 0.15 * across) * (1 + 0.02 * CGFloat(upgrades)) * .random(in: 0.92...1.06)
        var name = "cut-\(wood.rawValue)-\(knife.edge)-\(count % 3)"
        switch chop.force {
        case .heavy:
            width *= 1.75
            height *= 1.12
        case .slice:
            name = "cut-\(wood.rawValue)-\(knife.edge)-long"
            height = 2 * chop.reach.length + 40
            width *= 0.8
        case .plain, .angled: break
        }
        let frays = chop.force == .slice ? 3 : (chop.force == .heavy || knife == .tre ? 2 : 1)
        for i in 0..<frays where across > 0.35 {
            let along = (CGFloat(i) - CGFloat(frays - 1) / 2) * height * 0.24 + .random(in: -14...14)
            let spot = CGPoint(x: place.x + sin(chop.angle) * along, y: place.y + cos(chop.angle) * along)
            let size = CGSize(width: 64 * sharp * (knife == .vang ? 0.7 : 1), height: 44)
            add(Mark(name: "fray-\(wood.rawValue)-\((count + i) % 3)", place: spot, size: size))
        }
        add(Mark(name: name, place: place, size: CGSize(width: width, height: height), angle: -chop.angle))
    }

    /// Juice, seeds or a wet patch with a few fish scales.
    func stain(_ name: String, at point: Vec, scale: CGFloat = 1) {
        add(
            Mark(
                name: "stain-\(name)", place: CGPoint(x: point.x, y: point.y), size: CGSize(width: 140 * scale, height: 100 * scale),
                angle: Bool.random() ? 0 : .pi, alpha: 0.9))
    }

    private func add(_ mark: Mark) {
        // Nothing hangs over the edge of the board.
        guard (10...Paint.board.width - 10).contains(mark.place.x), (5...Paint.board.height - 5).contains(mark.place.y) else { return }
        let node = SKSpriteNode(texture: Art.texture(mark.name), size: mark.size)
        node.position = mark.place
        node.zRotation = mark.angle
        node.alpha = mark.alpha
        node.zPosition = 0.0001 * CGFloat(count % 5000) + (mark.name.hasPrefix("cut") ? 0.00005 : 0)
        addChild(node)
        fresh.append((mark, node))
        if fresh.count > Self.most, !isPainting { paintOlder() }
    }

    private func paintOlder() {
        isPainting = true
        let older = Array(fresh.prefix(Self.most / 2))
        let jobs = older.map { (mark: $0.mark, picture: Art.picture($0.mark.name)) }
        Task {
            let image = await paint.add(jobs)
            isPainting = false
            guard let image else { return }
            let texture = SKTexture(cgImage: image)
            painted.texture = texture
            painted.isHidden = false
            for (_, node) in older { node.removeFromParent() }
            fresh.removeFirst(older.count)
        }
    }

    /// The picture that older marks are painted into, away from the main thread.
    private actor Paint {
        static let board = CGSize(width: Board.width, height: Board.height)
        /// Pixels for each board unit: sharp enough on the biggest iPhone.
        static let scale: CGFloat = 1.8

        private let context = CGContext(
            data: nil, width: Int(board.width * scale), height: Int(board.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)

        func add(_ jobs: [(mark: Mark, picture: CGImage)]) -> CGImage? {
            guard let context else { return nil }
            for (mark, picture) in jobs {
                context.saveGState()
                context.scaleBy(x: Self.scale, y: Self.scale)
                context.translateBy(x: mark.place.x, y: mark.place.y)
                context.rotate(by: mark.angle)
                context.setAlpha(mark.alpha)
                context.interpolationQuality = .high
                context.draw(
                    picture, in: CGRect(x: -mark.size.width / 2, y: -mark.size.height / 2, width: mark.size.width, height: mark.size.height))
                context.restoreGState()
            }
            return context.makeImage()
        }
    }
}

extension KnifeStyle {
    /// Whose cuts it leaves: the dried fish cuts like the steel knife.
    fileprivate var edge: String { self == .kho ? KnifeStyle.thep.rawValue : rawValue }
}
