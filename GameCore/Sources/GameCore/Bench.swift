/// Space at the four sides of a window, in points.
public struct Edges: Equatable, Sendable {
    public var top: Double
    public var left: Double
    public var bottom: Double
    public var right: Double

    public init(top: Double = 0, left: Double = 0, bottom: Double = 0, right: Double = 0) {
        self.top = top
        self.left = left
        self.bottom = bottom
        self.right = right
    }
}

/// Where the board lies in a window of any size. The rules only know the board
/// and its own units, so a level is the same on every device: a bigger window
/// shows more of the kitchen, not more of the board.
public struct Bench: Equatable, Sendable {
    /// Points for one board unit.
    public let scale: Double
    /// The lower left corner of the board, with y going up.
    public let origin: Vec
    /// Where the buttons of the tools are, when there are any.
    public private(set) var rail: Rail?

    /// The middle of the buttons, with y going up, and which way they stand.
    public struct Rail: Equatable, Sendable {
        public var centre: Vec
        public var isColumn: Bool
    }

    /// With a smaller board a finger covers the fish, and that is not fair.
    public static let least = 0.45
    static let most = 1.4
    /// The strip with the score, above the board.
    public static let strip = 62.0
    /// The strip takes two rows in a narrow window.
    public static let narrow = 620.0

    public var isFair: Bool { scale >= Self.least }

    /// In whole hundredths, so the same place is the same number in every window.
    public func board(_ point: Vec) -> Vec {
        let place = (point - origin) * (1 / scale)
        return Vec((place.x * 100).rounded() / 100, (place.y * 100).rounded() / 100)
    }
    public func screen(_ point: Vec) -> Vec { origin + point * scale }
    /// The upper edge of the board.
    public var top: Double { origin.y + Board.height * scale }

    public static func stripHeight(width: Double) -> Double { width < narrow ? strip + 46 : strip }

    /// How wide the place for the buttons of the tools is.
    public static let railWidth = 64.0

    /// `size` is the whole window, and `edges` what the device or a fold takes.
    /// The tools stand beside the board or below it, where the board stays bigger.
    public static func play(size: Vec, edges: Edges, hasTools: Bool = false) -> Bench {
        let plain = play(size, edges, left: 0, bottom: 0)
        guard hasTools else { return plain }
        var column = play(size, edges, left: railWidth, bottom: 0)
        var row = play(size, edges, left: 0, bottom: railWidth)
        column.rail = Rail(centre: Vec(column.origin.x - 36, column.screen(Board.centre).y), isColumn: true)
        row.rail = Rail(centre: Vec(row.screen(Board.centre).x, row.origin.y - 36), isColumn: false)
        let best = row.scale > column.scale + 0.001 ? row : column
        guard !best.isFair, plain.isFair else { return best }
        // Hardly any room: over the edge of the board then.
        var tight = plain
        tight.rail = Rail(centre: Vec(edges.left + 30, plain.screen(Board.centre).y), isColumn: true)
        return tight
    }

    private static func play(_ size: Vec, _ edges: Edges, left railLeft: Double, bottom railBottom: Double) -> Bench {
        let least = min(30, size.x * 0.045)
        let left = max(max(edges.left, least) + 12, edges.left + railLeft)
        let right = max(edges.right, least) + 12
        let bottom = max(max(edges.bottom, 10) + 12, edges.bottom + railBottom)
        let top = edges.top + stripHeight(width: size.x - edges.left - edges.right)
        return fit(x: left, y: bottom, width: size.x - left - right, height: size.y - top - bottom)
    }

    /// The picture on the menu lies beside the buttons, or above them in a
    /// window that is higher than wide.
    public static func menu(size: Vec, edges: Edges) -> Bench {
        let (left, right) = (edges.left + 12, max(edges.right, 20) + 8)
        if isTall(size, edges) {
            let free = size.y - edges.top - edges.bottom
            return fit(
                x: left + 20, y: edges.bottom + free * 0.54, width: size.x - left - right - 20, height: free * 0.46 - 66)
        }
        let column = left + menuColumn(width: size.x - edges.left - edges.right)
        return fit(x: column, y: edges.bottom + 20, width: size.x - column - right, height: size.y - edges.top - edges.bottom - 40)
    }

    public static func isTall(_ size: Vec, _ edges: Edges = Edges()) -> Bool {
        size.y - edges.top - edges.bottom > (size.x - edges.left - edges.right) * 0.95
    }

    /// How wide the buttons of the menu are.
    public static func menuColumn(width: Double) -> Double { min(max(width * 0.37, 230), 460) }

    private static func fit(x: Double, y: Double, width: Double, height: Double) -> Bench {
        let scale = min(most, max(0.05, min(width / Board.width, height / Board.height)))
        return Bench(
            scale: scale,
            origin: Vec(x + (width - Board.width * scale) / 2, y + (height - Board.height * scale) / 2))
    }
}

/// A screen that folds in the middle. Nothing important may lie on the fold, so
/// the game moves to one side of it.
public enum Fold {
    /// What to keep free of a window so that everything lies on the bigger side.
    /// `x`, `y`, `width` and `height` are the fold, with y going down. Of two
    /// halves about as big, the lower one is on the table, where a tap does not
    /// tip it.
    public static func clear(size: Vec, x: Double, y: Double, width: Double, height: Double) -> Edges {
        if height >= width {
            let (left, right) = (x, size.x - x - width)
            return left > right * 1.05 ? Edges(right: size.x - x) : Edges(left: x + width)
        }
        let (above, below) = (y, size.y - y - height)
        return above > below * 1.25 ? Edges(bottom: size.y - y) : Edges(top: y + height)
    }
}
