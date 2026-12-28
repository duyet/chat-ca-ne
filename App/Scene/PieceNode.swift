import GameCore
import SpriteKit

/// A piece of a fish or a topping. GameCore says where it lies and how it is
/// turned; its picture is cut out of the whole along every blade that made it.
final class PieceNode: SKNode {
    private let sprite = SKSpriteNode()
    /// Called once the picture is there.
    var onDrawn: (() -> Void)?
    /// -1 when the fish was cut while it faced left: its picture is mirrored.
    private let side: Double
    private var notches = 0

    /// `whole` is the picture of the uncut fish. A topping needs none.
    init(_ piece: Piece, whole: FishCut.Whole?) {
        let plan: @Sendable () -> Drawing
        if case .fish(_, let kind, let heading) = piece.stuff, let whole {
            let side = heading < 0 ? -1.0 : 1
            self.side = side
            plan = { FishCut.slice(of: whole, kind, FishCut.Shape(piece, side: side)) }
        } else {
            side = 1
            plan = Art.piece(piece)
        }
        super.init()
        xScale = side
        addChild(sprite)
        update(piece)
        sprite.isHidden = true
        // Holds on to itself, because what was cut waits for this one.
        Painter.paint(plan) { texture, drawing in
            self.sprite.texture = texture
            self.sprite.size = drawing.area.size
            self.sprite.anchorPoint = drawing.anchor
            self.sprite.isHidden = false
            self.onDrawn?()
            self.onDrawn = nil
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func update(_ piece: Piece) {
        position = CGPoint(x: piece.position.x, y: piece.position.y)
        // Seen in a mirror it would turn the other way, but the turn comes
        // after the mirror.
        zRotation = piece.angle
        while notches < piece.notches.count {
            let (a, b) = piece.notches[notches]
            notches += 1
            let slit = Art.notch(long: (b - a).length)
            let middle = (a + b) * 0.5
            slit.position = CGPoint(x: middle.x * side, y: middle.y)
            slit.zRotation = -atan2((b.x - a.x) * side, b.y - a.y)
            slit.zPosition = 0.001
            sprite.addChild(slit)
        }
    }

    /// The blade throws it up a little, and light pieces higher.
    func hop(_ share: Double) { sprite.run(Self.hops[Int((4 * min(max(share, 0), 1)).rounded())]) }

    /// Made once: from a crumb to the whole thing.
    private static let hops: [SKAction] = (0...4).map { step in
        let high = 6 + 16 * (1 - CGFloat(step) / 4)
        let up = SKAction.group([.moveBy(x: 0, y: high, duration: 0.07), .scale(to: 1.05, duration: 0.07)])
        up.timingMode = .easeOut
        let down = SKAction.group([.moveBy(x: 0, y: -high, duration: 0.09), .scale(to: 1, duration: 0.09)])
        down.timingMode = .easeIn
        return .sequence([up, down])
    }

    /// Off the board: onto the plate when `isServed`.
    func leave(isServed: Bool, calm: Bool) {
        guard !calm else { return removeFromParent() }
        let away: SKAction =
            isServed
            ? .group([.moveBy(x: 0, y: 150, duration: 0.3), .scale(by: 0.55, duration: 0.3), .fadeOut(withDuration: 0.3)])
            : .fadeOut(withDuration: 0.2)
        away.timingMode = .easeIn
        run(.sequence([away, .removeFromParent()]))
    }
}

/// How much breath a fish or the hand of the cook has left.
final class BreathBar: SKNode {
    private let fill: SKSpriteNode

    init(width: CGFloat) {
        fill = SKSpriteNode(color: .white, size: CGSize(width: width - 6, height: 8))
        super.init()
        let frame = SKShapeNode(rectOf: CGSize(width: width, height: 14), cornerRadius: 5)
        frame.fillColor = Palette.ink
        frame.lineWidth = 0
        addChild(frame)
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position.x = 3 - width / 2
        fill.zPosition = 0.01
        addChild(fill)
        isHidden = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ share: Double, isShown: Bool) {
        isHidden = !isShown
        guard isShown else { return }
        fill.xScale = max(0.02, share)
        fill.color = UIColor(hex: share > 0.5 ? 0x8BD450 : (share > 0.25 ? 0xFFC53D : 0xFF6B4A))
    }
}

/// Over a fish that is being sliced: how much time is left for it.
final class FeastBar: SKNode {
    private static let size = CGSize(width: 220, height: 24)
    private let fill = SKSpriteNode(color: .white, size: CGSize(width: size.width - 10, height: size.height - 10))

    override init() {
        super.init()
        let frame = SKShapeNode(rectOf: Self.size, cornerRadius: Self.size.height / 2)
        frame.fillColor = Palette.ink
        frame.lineWidth = 0
        addChild(frame)
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position.x = 5 - Self.size.width / 2
        fill.zPosition = 0.1
        addChild(fill)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func update(_ feast: Feast, at place: Vec, clock: Double, calm: Bool) {
        let share = max(0, feast.remaining / feast.total)
        position = CGPoint(
            x: min(max(place.x, Self.size.width / 2), Board.width - Self.size.width / 2), y: min(place.y, Board.height - 18))
        fill.xScale = share
        fill.color = UIColor(hex: share > 0.4 ? 0x8BD450 : 0xFF6B4A)
        setScale(share < 0.4 && !calm ? 1 + 0.05 * sin(clock * 30) : 1)
    }
}
