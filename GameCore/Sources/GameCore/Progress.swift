import Foundation

public enum KnifeStyle: String, CaseIterable, Codable, Sendable {
    case thep, tre, vang

    /// Levels to finish before this look unlocks. Looks change nothing in play.
    public var levelsNeeded: Int {
        switch self {
        case .thep: 0
        case .tre: 4
        case .vang: 10
        }
    }
}

public struct Record: Codable, Equatable, Sendable {
    public var time: Double
    public var misses: Int

    public init(time: Double, misses: Int) {
        self.time = time
        self.misses = misses
    }
}

public struct Progress: Codable, Equatable, Sendable {
    /// The fastest run of each finished level, by level number.
    public private(set) var best: [Int: Record] = [:]
    /// The most stars one run of each finished level earned, 1 to 3.
    public private(set) var stars: [Int: Int] = [:]
    public private(set) var knife = KnifeStyle.thep
    public var soundOn = true
    public var musicOn = true
    public var hapticsOn = true

    public init() {}

    /// Reads each part on its own. A file from another version of the app may
    /// lack one, and that must not cost the player the rest.
    public init(from decoder: Decoder) throws {
        let file = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, or standard: Value) -> Value {
            (try? file.decode(Value.self, forKey: key)) ?? standard
        }
        best = read(.best, or: [:]).filter { id, record in
            Level.all.contains { $0.id == id } && record.time.isFinite && record.time > 0 && record.misses >= 0
        }
        let saved = read(.stars, or: [Int: Int]())
        for (id, record) in best { stars[id] = min(3, max(saved[id] ?? 1, Self.count(record, on: id))) }
        soundOn = read(.soundOn, or: true)
        musicOn = read(.musicOn, or: true)
        hapticsOn = read(.hapticsOn, or: true)
        choose(read(.knife, or: .thep))
    }

    public var levelsDone: Int { best.count }

    /// Level 1 is open. Finishing a level opens the next one.
    public func isUnlocked(level: Int) -> Bool { level == 1 || best[level - 1] != nil }

    public func isUnlocked(_ knife: KnifeStyle) -> Bool { levelsDone >= knife.levelsNeeded }

    /// Returns true when this is a new best time.
    @discardableResult
    public mutating func finish(level: Int, _ record: Record) -> Bool {
        stars[level] = max(stars[level] ?? 1, Self.count(record, on: level))
        if let old = best[level], old.time <= record.time { return false }
        best[level] = record
        return true
    }

    private static func count(_ record: Record, on level: Int) -> Int {
        Level.all.first { $0.id == level }?.stars(for: record).count { $0 } ?? 1
    }

    /// A species is in the fish book once a level with it is finished.
    public func hasCaught(_ kind: FishKind) -> Bool {
        Level.all.contains { best[$0.id] != nil && $0.fish.contains { $0.kind == kind } }
    }

    public mutating func choose(_ knife: KnifeStyle) {
        if isUnlocked(knife) { self.knife = knife }
    }
}

/// Keeps the progress in one small file on the device.
public struct ProgressStore: Sendable {
    private let file: URL

    public init(file: URL) { self.file = file }

    /// A missing or broken file starts a new game.
    public func load() -> Progress {
        guard let data = try? Data(contentsOf: file) else { return Progress() }
        return (try? JSONDecoder().decode(Progress.self, from: data)) ?? Progress()
    }

    public func save(_ progress: Progress) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(progress).write(to: file, options: .atomic)
    }
}
