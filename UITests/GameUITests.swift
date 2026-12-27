import XCTest

/// Runs the real app on a simulator and keeps screenshots of every screen.
@MainActor
final class GameUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    private func launch(_ arguments: String...) {
        app.launchArguments = ["--demo-fresh"] + arguments
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id] }

    private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    private func waitForMisses(_ count: Int) {
        let changed = expectation(
            for: NSPredicate(format: "label BEGINSWITH %@", "\(count) "), evaluatedWith: element("misses"))
        wait(for: [changed], timeout: 8)
    }

    func testMenuPages() {
        launch("-demoLevelsDone", "6")
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        pause(2)
        keep("01-menu")
        app.buttons["levels"].tap()
        XCTAssertTrue(app.buttons["level-7"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["level-7"].isEnabled)
        XCTAssertFalse(app.buttons["level-8"].isEnabled)
        pause(0.5)
        keep("02-levels")
        app.buttons["Quay lại"].tap()
        app.buttons["knives"].tap()
        XCTAssertTrue(app.buttons["Quay lại"].waitForExistence(timeout: 5))
        pause(0.5)
        keep("03-knives")
        app.buttons["Quay lại"].tap()
        app.buttons["Cài đặt"].tap()
        XCTAssertTrue(app.switches["Âm thanh"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches["Nhạc nền"].exists)
        keep("04-settings")
    }

    /// Real touches: the first chop is dodged and counts as a miss.
    func testChoppingByHand() {
        launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        app.buttons["play"].tap()
        let board = element("board")
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        pause(1)
        // The hand shows where to tap.
        keep("05-tutorial")
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).tap()
        waitForMisses(1)
        keep("06-after-one-miss")
        // A drag chops where the finger lifts.
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.8))
            .press(forDuration: 0.1, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.35)))
        waitForMisses(2)
        app.buttons["pause"].tap()
        XCTAssertTrue(app.buttons["Chơi tiếp"].waitForExistence(timeout: 5))
        pause(0.5)
        keep("07-pause")
    }

    func testWinningSavesAndOpensTheNextLevel() {
        launch("-demoLevel", "1", "--demo-auto")
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 60))
        pause(0.6)
        keep("08-result")
        // Saved at once: a new launch without demo data continues.
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Chơi màn 2"].waitForExistence(timeout: 20))
    }

    /// Slow motion catches the tell, the dodge and the dizzy window.
    func testScreenshotsInPlay() {
        for level in [1, 3, 4, 5, 6, 7, 9, 10] {
            launch("-demoLevel", "\(level)", "--demo-auto", "-demoTimeScale", "0.12")
            XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 20))
            pause(1)
            keep(String(format: "10-level-%02d-a", level))
            pause(2.5)
            keep(String(format: "10-level-%02d-b", level))
        }
    }

    func testScreenshotsOfCutFish() {
        for level in [1, 3, 5, 7, 10] {
            launch("-demoLevel", "\(level)", "--demo-auto", "--demo-hide-result")
            XCTAssertTrue(element("time").waitForExistence(timeout: 20))
            // The clock stops when the level is won.
            var last = ""
            let limit = Date().addingTimeInterval(60)
            while Date() < limit {
                let now = element("time").label
                if now == last { break }
                last = now
                pause(0.7)
            }
            keep(String(format: "20-cut-%02d", level))
        }
    }

    /// Simulator numbers. They say nothing certain about a real iPhone.
    func testFrameTimes() {
        launch("-demoLevel", "9", "--demo-auto", "--demo-measure")
        let measured = element("measured")
        XCTAssertTrue(measured.waitForExistence(timeout: 120))
        let text = XCTAttachment(string: measured.label)
        text.name = "performance"
        text.lifetime = .keepAlways
        add(text)
        let values = Dictionary(
            uniqueKeysWithValues: measured.label.split(separator: " ").compactMap { pair -> (String, Double)? in
                let sides = pair.split(separator: "=")
                guard sides.count == 2, let value = Double(sides[1]) else { return nil }
                return (String(sides[0]), value)
            })
        // The game's own work must leave most of a 120 Hz frame (8.3 ms) free.
        XCTAssertLessThan(values["update95"] ?? .infinity, 4)
        XCTAssertLessThan(values["memory"] ?? .infinity, 400)
    }

    /// Plays three levels at normal speed for the video.
    func testVideoTour() {
        launch()
        pause(4)
        for level in [1, 3, 7] {
            launch("-demoLevel", "\(level)", "--demo-auto")
            _ = app.buttons["next"].waitForExistence(timeout: 30)
            pause(1.5)
        }
    }
}
