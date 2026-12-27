/// Turns one finger into chops. It works in screen points, so a small and a
/// large phone feel the same.
public struct Gesture: Sendable {
    public enum Move: Equatable, Sendable {
        /// The finger moved or came down: the knife goes there.
        case drag
        case tap
        case hold
        case swipe
        case slice
    }

    /// A finger that shakes less than this has not moved.
    static let slack = 22.0
    /// Seconds without moving before a tap becomes a heavy chop.
    public static let holdTime = 0.42
    /// A swipe must be quick. A slow drag only carries the knife.
    static let swipeTime = 0.32
    /// Longer swipes are slices.
    static let sliceLength = 170.0

    public let start: Vec
    public private(set) var last: Vec
    private let began: Double
    private var hasMoved = false

    public init(at point: Vec, time: Double) {
        start = point
        last = point
        began = time
    }

    public mutating func move(to point: Vec) {
        last = point
        if (point - start).length > Self.slack { hasMoved = true }
    }

    public var isDragging: Bool { hasMoved }

    /// 0 to 1 while a long press fills up, or 0 for anything else.
    public func charge(at time: Double) -> Double {
        guard !hasMoved else { return 0 }
        // The first moment shows nothing, so a tap never flashes the ring.
        return min(1, max(0, (time - began - 0.14) / (Self.holdTime - 0.14)))
    }

    /// What the finger meant when it lifts.
    public mutating func end(at point: Vec, time: Double) -> Move {
        move(to: point)
        let length = (point - start).length
        guard hasMoved else { return time - began >= Self.holdTime ? .hold : .tap }
        if time - began <= Self.swipeTime, length > Self.slack * 1.5 {
            return length > Self.sliceLength ? .slice : .swipe
        }
        return .drag
    }
}
