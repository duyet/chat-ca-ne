import Foundation
import Testing

@testable import GameCore

@Suite struct ProgressTests {
    private func temporaryStore() -> (ProgressStore, URL) {
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("chatcane-\(UUID().uuidString)/progress.json")
        return (ProgressStore(file: file), file)
    }

    @Test func finishingALevelOpensTheNext() {
        var progress = Progress()
        #expect(progress.isUnlocked(level: 1))
        #expect(!progress.isUnlocked(level: 2))
        progress.finish(level: 1, Record(time: 9, misses: 3))
        #expect(progress.isUnlocked(level: 2))
        #expect(!progress.isUnlocked(level: 3))
    }

    @Test func onlyAFasterRunReplacesTheBest() {
        var progress = Progress()
        let first = progress.finish(level: 1, Record(time: 9, misses: 3))
        #expect(first)
        let slower = progress.finish(level: 1, Record(time: 10, misses: 1))
        #expect(!slower)
        #expect(progress.best[1] == Record(time: 9, misses: 3))
        let faster = progress.finish(level: 1, Record(time: 4, misses: 5))
        #expect(faster)
        #expect(progress.best[1] == Record(time: 4, misses: 5))
    }

    @Test func knivesUnlockWithProgress() {
        var progress = Progress()
        progress.choose(.tre)
        #expect(progress.knife == .thep)
        for level in 1...4 { progress.finish(level: level, Record(time: 5, misses: 1)) }
        progress.choose(.tre)
        #expect(progress.knife == .tre)
        #expect(!progress.isUnlocked(.vang))
        for level in 5...10 { progress.finish(level: level, Record(time: 5, misses: 1)) }
        #expect(progress.isUnlocked(.vang))
    }

    @Test func savedProgressComesBack() throws {
        let (store, file) = temporaryStore()
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        var progress = Progress()
        for level in 1...4 { progress.finish(level: level, Record(time: 5.25, misses: level)) }
        progress.choose(.tre)
        progress.soundOn = false
        try store.save(progress)
        #expect(store.load() == progress)
    }

    @Test func missingOrBrokenFileStartsANewGame() throws {
        let (store, file) = temporaryStore()
        #expect(store.load() == Progress())
        try store.save(Progress())
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        try Data("not json".utf8).write(to: file)
        #expect(store.load() == Progress())
    }

    private func load(_ text: String) throws -> GameCore.Progress {
        let (store, file) = temporaryStore()
        try store.save(Progress())
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        try Data(text.utf8).write(to: file)
        return store.load()
    }

    /// Build 0 had no music switch.
    @Test func aFileFromAnOlderVersionKeepsItsRecords() throws {
        let progress = try load(#"{"best":{"1":{"time":5.5,"misses":2}},"knife":"thep","soundOn":false,"hapticsOn":true}"#)
        #expect(progress.best == [1: Record(time: 5.5, misses: 2)])
        #expect(!progress.soundOn)
        #expect(progress.musicOn)
    }

    @Test func aFileFromANewerVersionKeepsWhatIsKnown() throws {
        let progress = try load(
            #"{"best":{"1":{"time":5.5,"misses":2,"stars":3}},"knife":"laser","musicOn":false,"coins":7}"#)
        #expect(progress.best[1] == Record(time: 5.5, misses: 2))
        #expect(progress.knife == .thep)
        #expect(!progress.musicOn)
    }

    @Test func impossibleRecordsAndLockedKnivesAreDropped() throws {
        let progress = try load(
            #"{"best":{"1":{"time":-4,"misses":2},"2":{"time":6,"misses":-1},"3":{"time":6,"misses":1},"77":{"time":1,"misses":1}},"knife":"vang"}"#)
        #expect(progress.best == [3: Record(time: 6, misses: 1)])
        #expect(progress.knife == .thep)
    }

    /// The write is atomic, so a kill leaves the whole old file or the whole
    /// new one. A cut file still must not crash.
    @Test func aFileCutAnywhereNeverCrashes() throws {
        var progress = Progress()
        for level in 1...10 { progress.finish(level: level, Record(time: 5.25, misses: level)) }
        let text = String(decoding: try JSONEncoder().encode(progress), as: UTF8.self)
        for length in stride(from: 0, to: text.count, by: 7) {
            let cut = try load(String(text.prefix(length)))
            #expect(cut == Progress())
        }
        let whole = try load(text)
        #expect(whole == progress)
    }

    @Test func recordsOnlyGetFasterOverManyRuns() {
        var progress = Progress()
        var rng = SeededRandom(seed: 5)
        var fastest = Double.infinity
        for _ in 0..<500 {
            let run = Record(time: .random(in: 1...60, using: &rng), misses: .random(in: 0...20, using: &rng))
            let isBest = progress.finish(level: 4, run)
            #expect(isBest == (run.time < fastest))
            fastest = min(fastest, run.time)
            #expect(progress.best[4]?.time == fastest)
        }
        #expect(progress.levelsDone == 1)
    }

    @Test func playingALevelAgainUnlocksNoKnife() {
        var progress = Progress()
        for _ in 0..<20 { progress.finish(level: 1, Record(time: 5, misses: 1)) }
        #expect(!progress.isUnlocked(.tre))
    }
}
