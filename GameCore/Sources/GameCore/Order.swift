/// What the customer of a level wants. It pays the second star, and often asks
/// for another plan than the points do.
public enum Order: Equatable, Sendable {
    /// Not more misses than this.
    case misses(Int)
    /// So many chops at most.
    case chops(Int)
    /// Faster than so many seconds.
    case time(Double)
    /// One fish in so many slices.
    case slices(Int)
    /// So many plates of even slices.
    case neat(Int)
    /// So many of this, chopped.
    case cut(ToppingKind, Int)
    /// Do not touch it.
    case avoid(ToppingKind)

    /// How far it is: `done` of `goal`. For a limit, `done` is what was used.
    public struct State: Equatable, Sendable {
        public var done: Int
        public var goal: Int
        /// A limit is kept until it breaks. The others are open until they are met.
        public var isLimit: Bool
        public var isMet: Bool { isLimit ? done <= goal : done >= goal }
        public var isBroken: Bool { isLimit && done > goal }
    }

    /// The food it is about.
    public var topping: ToppingKind? {
        switch self {
        case .cut(let kind, _), .avoid(let kind): kind
        default: nil
        }
    }

    /// The key of its words in Strings/.
    public var name: String {
        switch self {
        case .misses: "misses"
        case .chops: "chops"
        case .time: "time"
        case .slices: "slices"
        case .neat: "neat"
        case .cut: "cut"
        case .avoid: "avoid"
        }
    }
}

extension Game {
    public var orderState: Order.State {
        switch level.order {
        case .misses(let most): .init(done: misses, goal: most, isLimit: true)
        case .chops(let most): .init(done: spent, goal: most, isLimit: true)
        case .time(let most): .init(done: Int(elapsed.rounded(.up)), goal: Int(most), isLimit: true)
        case .slices(let count): .init(done: plates.filter { !$0.isSpoiled }.map(\.slices).max() ?? 0, goal: count, isLimit: false)
        case .neat(let count): .init(done: plates.count(where: \.isNeat), goal: count, isLimit: false)
        case .cut(let kind, let count): .init(done: chopped[kind] ?? 0, goal: count, isLimit: false)
        case .avoid(let kind): .init(done: chopped[kind] ?? 0, goal: 0, isLimit: true)
        }
    }
}
