/// A point on the board, in board units. The origin is bottom left, y goes up.
public struct Vec: Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static func + (a: Vec, b: Vec) -> Vec { Vec(a.x + b.x, a.y + b.y) }
    public static func - (a: Vec, b: Vec) -> Vec { Vec(a.x - b.x, a.y - b.y) }
    public static func * (a: Vec, k: Double) -> Vec { Vec(a.x * k, a.y * k) }

    public var length: Double { (x * x + y * y).squareRoot() }
}

public enum Board {
    public static let width = 1000.0
    public static let height = 460.0
    static let margin = 10.0

    /// Where the centre of a fish of this kind may be, so its body stays on the board.
    static func xRange(for kind: FishKind) -> ClosedRange<Double> {
        let inset = kind.halfLength + margin
        return inset...(width - inset)
    }

    static func yRange(for kind: FishKind) -> ClosedRange<Double> {
        let inset = kind.halfHeight + margin
        return inset...(height - inset)
    }
}

extension ClosedRange<Double> {
    func clamp(_ value: Double) -> Double { min(max(value, lowerBound), upperBound) }

    /// Bounces a value that left the range back inside.
    func reflect(_ value: Double) -> Double {
        if value < lowerBound { return clamp(2 * lowerBound - value) }
        if value > upperBound { return clamp(2 * upperBound - value) }
        return value
    }
}

/// SplitMix64. Seeded, so a test can replay a game.
public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
