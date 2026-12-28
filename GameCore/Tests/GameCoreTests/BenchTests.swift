import Testing

@testable import GameCore

/// The windows of real devices, in points, and what the system takes of them.
enum Window {
    static let phone = Edges(left: 62, bottom: 21, right: 62)
    static let tablet = Edges(top: 24, bottom: 20)
    static let all: [(name: String, size: Vec, edges: Edges)] = [
        ("iPhone SE", Vec(667, 375), Edges()),
        ("iPhone", Vec(874, 402), phone),
        ("iPhone Pro Max", Vec(956, 440), phone),
        ("iPhone Duo closed", Vec(678, 466), Edges(left: 20, bottom: 21, right: 20)),
        ("iPhone Duo open", Vec(951, 669), Edges(bottom: 21)),
        ("iPhone Duo open, upright", Vec(669, 951), Edges(top: 30, bottom: 21)),
        ("iPad mini", Vec(1133, 744), tablet),
        ("iPad 11", Vec(1210, 834), tablet),
        ("iPad 11 upright", Vec(834, 1210), tablet),
        ("iPad 13", Vec(1376, 1032), tablet),
        ("iPad 13 upright", Vec(1032, 1376), tablet),
        ("half an iPad 11", Vec(600, 834), tablet),
        ("half an iPad 13", Vec(683, 1032), tablet),
        ("a flat window", Vec(1000, 420), Edges()),
    ]
}

@Suite struct BenchTests {
    /// The whole board, below the strip, and big enough for a finger.
    @Test func theBoardFitsEveryWindow() {
        for (name, size, edges) in Window.all {
            let bench = Bench.play(size: size, edges: edges)
            #expect(bench.isFair, "\(name): \(bench.scale)")
            let (low, high) = (bench.screen(.zero), bench.screen(Vec(Board.width, Board.height)))
            #expect(low.x >= edges.left && high.x <= size.x - edges.right, "\(name)")
            let strip = Bench.stripHeight(width: size.x - edges.left - edges.right)
            #expect(low.y >= edges.bottom && high.y <= size.y - edges.top - strip + 1e-9, "\(name)")
        }
    }

    /// The buttons of the tools lie in the window, off the board, and cost it little.
    @Test func theToolsStandBesideTheBoard() {
        for (name, size, edges) in Window.all {
            let (plain, bench) = (Bench.play(size: size, edges: edges), Bench.play(size: size, edges: edges, hasTools: true))
            #expect(plain.rail == nil)
            #expect(bench.isFair && bench.scale > plain.scale * 0.9, "\(name): \(bench.scale) of \(plain.scale)")
            let rail = bench.rail!
            let half = rail.isColumn ? Vec(26, 56) : Vec(56, 26)
            let (low, high) = (rail.centre - half, rail.centre + half)
            #expect(low.x >= edges.left && low.y >= edges.bottom && high.x <= size.x - edges.right, "\(name)")
            #expect(rail.isColumn ? high.x <= bench.origin.x : high.y <= bench.origin.y, "\(name)")
        }
    }

    @Test func aWindowTooSmallToPlayIsNoticed() {
        for size in [Vec(375, 834), Vec(320, 1032), Vec(420, 300)] {
            #expect(!Bench.play(size: size, edges: Edges()).isFair)
        }
    }

    /// A fold down the middle leaves no fair half; one across does.
    @Test func theBoardNeverLiesOnTheFold() {
        let across = Fold.clear(size: Vec(669, 951), x: 0, y: 465, width: 669, height: 20)
        #expect(across == Edges(top: 485))
        #expect(Fold.clear(size: Vec(669, 951), x: 0, y: 500, width: 669, height: 20) == Edges(top: 520))
        #expect(Fold.clear(size: Vec(669, 951), x: 0, y: 700, width: 669, height: 20) == Edges(bottom: 251))
        let half = Bench.play(size: Vec(669, 951), edges: across)
        #expect(half.isFair && half.top <= 951 - 485)
        let down = Fold.clear(size: Vec(951, 669), x: 465, y: 0, width: 20, height: 669)
        #expect(down == Edges(left: 485))
        #expect(!Bench.play(size: Vec(951, 669), edges: down).isFair)
        #expect(Fold.clear(size: Vec(951, 669), x: 700, y: 0, width: 20, height: 669) == Edges(right: 251))
    }

    @Test func theMenuPictureKeepsOffTheButtons() {
        for (name, size, edges) in Window.all {
            let bench = Bench.menu(size: size, edges: edges)
            if Bench.isTall(size, edges) {
                #expect(bench.origin.y > size.y * 0.45, "\(name)")
            } else {
                #expect(bench.origin.x >= edges.left + Bench.menuColumn(width: size.x - edges.left - edges.right), "\(name)")
            }
            #expect(bench.scale > 0.3, "\(name)")
        }
    }
}

/// One recorded game: what the finger did, and when.
private struct Recording {
    var inputs: [(at: Double, input: Input)] = []
    var length = 0.0

    /// A simulated person plays, and only their fingers are kept.
    init(level: Level, seed: UInt64) {
        var game = Game(level: level, seed: seed)
        var player = AutoPlayer(seed: seed, skill: .average)
        while !game.isOver, length < 60 {
            let before = game.knife
            player.act(on: &game)
            // In the middle of a step, so rounding cannot move it to another one.
            if let chop = game.knife.queued, before.queued == nil {
                inputs += [(length + 0.004, .touch(chop.point)), (length + 0.0041, .chop(chop))]
            } else if game.knife.position != before.position {
                inputs.append((length + 0.004, .move(game.knife.position)))
            }
            _ = game.step(tick)
            length += tick
        }
    }

    struct End: Equatable {
        var score, misses, spent: Int
        var isWon: Bool
        var events: Int
    }

    /// Plays it again on a screen of this size and speed. `breaks` are moments
    /// when the window changes.
    func play(level: Level, seed: UInt64, frames: (Int) -> Double, sizes: [Vec] = [Vec(874, 402)], breaks: Int = 0) -> End {
        var game = Game(level: level, seed: seed)
        var ticker = Ticker()
        var (clock, next, frame, events) = (0.0, 0, 0, 0)
        var bench = Bench.play(size: sizes[0], edges: Edges())
        while clock < length + 2, !game.isOver {
            let passed = frames(frame)
            frame += 1
            if breaks > 0, frame % breaks == 0 {
                ticker.forgetMoves()
                bench = Bench.play(size: sizes[(frame / breaks) % sizes.count], edges: Edges())
            }
            // From the board to the screen and back.
            func through(_ point: Vec) -> Vec { bench.board(bench.screen(Vec(point.x.rounded(), point.y.rounded()))) }
            while next < inputs.count, inputs[next].at <= clock + passed {
                let share = (inputs[next].at - clock) / passed
                switch inputs[next].input {
                case .touch(let point): ticker.add(.touch(through(point)), share: share, of: passed)
                case .move(let point): ticker.add(.move(through(point)), share: share, of: passed)
                case .use(let tool, let point): ticker.add(.use(tool, point), share: share, of: passed)
                case .chop(var chop):
                    chop.point = through(chop.point)
                    ticker.add(.chop(chop), share: share, of: passed)
                }
                next += 1
            }
            clock += passed
            ticker.pass(passed)
            while ticker.next(&game) { events += game.step(Ticker.step).count }
        }
        return End(score: game.score, misses: game.misses, spent: game.spent, isWon: game.isWon, events: events)
    }
}

@Suite struct ReplayTests {
    private static let frames: [(name: String, length: @Sendable (Int) -> Double)] = [
        ("60 Hz", { _ in 1.0 / 60 }), ("120 Hz", { _ in 1.0 / 120 }), ("90 Hz", { _ in 1.0 / 90 }),
        ("uneven", uneven),
    ]
    @Sendable private static func uneven(_ frame: Int) -> Double {
        let refreshes: [Double] = [1, 2, 3, 1]
        return refreshes[frame % 4] / 120
    }

    /// The same fingers give the same game on every screen.
    @Test(arguments: [1, 4, 8, 12, 16, 20]) func theSameGameOnEveryScreen(id: Int) {
        let level = Level.all[id - 1]
        for seed in 1...3 as ClosedRange<UInt64> {
            let recording = Recording(level: level, seed: seed)
            let first = recording.play(level: level, seed: seed, frames: Self.frames[1].length)
            #expect(first.events > 5)
            for (name, length) in Self.frames {
                for (window, size, _) in Window.all {
                    let end = recording.play(level: level, seed: seed, frames: length, sizes: [size])
                    #expect(end == first, "\(name) on \(window)")
                }
            }
            // The window changes all the time, also under a falling blade.
            let sizes = Window.all.map(\.size)
            let end = recording.play(level: level, seed: seed, frames: Self.frames[1].length, sizes: sizes, breaks: 13)
            #expect(end == first, "resized")
        }
    }

    /// The game stops right after a tool was put down: it still counts, once.
    @Test func aToolIsNeitherLostNorUsedTwice() {
        var game = Game(level: Level.all[14], seed: 3, tools: [.salt])
        var ticker = Ticker()
        ticker.add(.use(.salt, Board.centre), share: 0.2, of: 1.0 / 60)
        ticker.forgetMoves()
        for _ in 0..<4 {
            ticker.pass(1.0 / 60)
            while ticker.next(&game) { _ = game.step(Ticker.step) }
        }
        #expect(game.props.count == 1 && game.tools[.salt] == Tool.salt.uses - 1)
    }

    @Test func aChopIsNeitherLostNorCountedTwice() {
        var game = Game(level: Level.all[4], seed: 3)
        var ticker = Ticker()
        func frame() {
            ticker.pass(1.0 / 60)
            while ticker.next(&game) { _ = game.step(Ticker.step) }
        }
        ticker.add(.touch(Vec(20, 20)), share: 0.2, of: 1.0 / 60)
        ticker.add(.chop(Chop(at: Vec(20, 20))), share: 0.5, of: 1.0 / 60)
        ticker.forgetMoves()
        frame()
        #expect(game.chops == 1 && game.knife.isFalling)
        // The game waits, the blade in the air.
        ticker.forgetMoves()
        #expect(game.knife.isFalling && game.misses == 0)
        for _ in 0..<60 { frame() }
        #expect(game.chops == 1 && game.misses == 1)
    }
}
