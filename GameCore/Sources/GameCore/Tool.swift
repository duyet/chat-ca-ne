/// What the cook may take along. Each is used by putting it on the board, a few
/// times in a game, and none is best everywhere.
public enum Tool: String, CaseIterable, Codable, Sendable {
    /// Dries the board and the hand: no sliding, no sauce and no egg for a while,
    /// and a fish that landed gets up more slowly.
    case towel
    /// Draws one calm fish that forgets everything for a moment. Nobody bites
    /// while a lookout is awake.
    case bait
    /// No fish lands near it, and one that wanted to is dazed.
    case salt
    /// Holds a dizzy fish by the tail a little longer. Not on a wet board.
    case tongs
    /// Stands on the board. No fish gets past it, and beside it is a corner.
    case lid

    /// How many the cook takes along.
    public static let most = 2

    /// The level that opens it once it is won.
    public var level: Int {
        switch self {
        case .towel: 6
        case .bait: 7
        case .salt: 9
        case .tongs: 11
        case .lid: 13
        }
    }

    /// How often it can be used in one game.
    public var uses: Int {
        switch self {
        case .towel, .bait, .lid: 1
        case .salt, .tongs: 2
        }
    }

    /// Seconds it stays on the board. 0 works at once.
    public var lasts: Double {
        switch self {
        case .towel: 7
        case .bait: 4
        case .salt: 8
        case .tongs: 0
        case .lid: 14
        }
    }

    /// How far it works, in board units.
    public var reach: Double {
        switch self {
        case .towel: 150
        case .bait: 480
        case .salt: 170
        case .tongs: 170
        case .lid: 120
        }
    }

    /// Seconds more on the back, held by the tongs.
    static let grip = 0.3
    /// Seconds more on the back on a dry board. Twice as much for a slider.
    static let dry = 0.1

    /// Seconds more on the back after it cut a jump short.
    var stop: Double {
        switch self {
        case .salt: 0.22
        case .lid: 0.3
        case .towel, .bait, .tongs: 0
        }
    }
}

/// A tool that lies on the board.
public struct Prop: Identifiable, Equatable, Sendable {
    public let id: Int
    public let tool: Tool
    public let position: Vec
    public internal(set) var remaining: Double
}

extension Game {
    /// Puts a tool there with the next step. False when there is none left, or
    /// nothing for it to do: then it is not used up.
    @discardableResult
    public mutating func use(_ tool: Tool, at point: Vec) -> Bool {
        guard !isOver, tools[tool, default: 0] > 0 else { return false }
        let place = Board.clamp(point)
        if tool == .tongs, held(near: place) == nil { return false }
        begin()
        tools[tool, default: 0] -= 1
        placing.append((tool, place))
        return true
    }

    /// The dizzy fish the tongs would hold. On a wet board they slip.
    private func held(near place: Vec) -> Int? {
        isSlippery ? nil : fish.indices.filter { i in
            if case .dizzy = fish[i].phase { (fish[i].position - place).length < Tool.tongs.reach } else { false }
        }.min { (fish[$0].position - place).length < (fish[$1].position - place).length }
    }

    mutating func moveTools(_ dt: Double, _ events: inout [GameEvent]) {
        for (tool, place) in placing {
            switch tool {
            case .towel:
                effects.dry = tool.lasts
                effects.spill = 0
                // A dry handle is easier on the hand, too.
                knife.fatigue = 0
                for topping in toppings where topping.kind.isTrap && (topping.position - place).length < tool.reach {
                    toppings.removeAll { $0.id == topping.id }
                    events.append(.toppingLeft(topping))
                }
            case .tongs:
                guard let i = held(near: place), case .dizzy(let remaining, let total) = fish[i].phase else {
                    // It got up in the same moment.
                    tools[tool, default: 0] += 1
                    continue
                }
                fish[i].phase = .dizzy(remaining: remaining + Tool.grip, total: total + Tool.grip)
                events.append(.gripped(fish: fish[i].id))
            case .bait, .salt, .lid:
                propCount += 1
                props.append(Prop(id: propCount, tool: tool, position: place, remaining: tool.lasts))
            }
            events.append(.toolPlaced(tool, at: place))
        }
        placing = []
        for i in props.indices.reversed() {
            props[i].remaining -= dt
            if props[i].remaining <= 0 { events.append(.toolGone(props.remove(at: i))) }
        }
        nibble(&events)
    }

    /// The nearest calm fish cannot resist, but each falls for it only once.
    private mutating func nibble(_ events: inout [GameEvent]) {
        guard let p = props.firstIndex(where: { $0.tool == .bait }) else { return }
        let place = props[p].position
        let calm = fish.indices.filter {
            fish[$0].phase == .alert && fish[$0].calmFor > 0.15 && !fish[$0].hasBitten && fish[$0].kind != .ho
                && helper(.lookout, for: $0) == nil
                && (fish[$0].position - place).length < Tool.bait.reach
        }
        guard let i = calm.min(by: { (fish[$0].position - place).length < (fish[$1].position - place).length }) else { return }
        fish[i].hasBitten = true
        let time = Fish.showOffTime + kit.charm
        fish[i].phase = .showingOff(remaining: time, total: time)
        events.append(.nibbled(fish: fish[i].id, props.remove(at: p)))
    }

    /// Steals a tool that lies near it.
    mutating func snatch(_ i: Int, _ events: inout [GameEvent]) -> Bool {
        guard let p = props.firstIndex(where: { ($0.position - fish[i].position).length < 420 }) else { return false }
        events.append(.toolStolen(props.remove(at: p), by: fish[i].id))
        return true
    }
}
