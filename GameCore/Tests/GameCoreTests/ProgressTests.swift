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
}
