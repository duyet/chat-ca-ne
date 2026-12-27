import XCTest

/// Runs the real app on a simulator and keeps screenshots of the main screens.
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

    private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    func testMenuPages() {
        launch("-demoLevelsDone", "6")
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        pause(1)
        keep("01-menu")
        app.buttons["levels"].tap()
        XCTAssertTrue(app.buttons["level-7"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["level-7"].isEnabled)
        XCTAssertFalse(app.buttons["level-8"].isEnabled)
        keep("02-levels")
        app.buttons["Quay lại"].tap()
        app.buttons["knives"].tap()
        keep("03-knives")
        app.buttons["Quay lại"].tap()
        app.buttons["Cài đặt"].tap()
        XCTAssertTrue(app.switches["Âm thanh"].waitForExistence(timeout: 5))
        keep("04-settings")
    }

    /// Real taps: the first chop is dodged, counts as a miss and leaves a mark.
    func testChoppingByHand() {
        launch()
        app.buttons["play"].tap()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 5))
        keep("05-intro")
        app.buttons["start"].tap()
        let board = app.descendants(matching: .any)["board"]
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).tap()
        let misses = app.descendants(matching: .any)["misses"]
        let one = expectation(for: NSPredicate(format: "label BEGINSWITH '1 '"), evaluatedWith: misses)
        wait(for: [one], timeout: 5)
        // A drag chops where the finger lifts.
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.8))
            .press(forDuration: 0.1, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.35)))
        let two = expectation(for: NSPredicate(format: "label BEGINSWITH '2 '"), evaluatedWith: misses)
        wait(for: [two], timeout: 5)
        keep("06-after-misses")
        app.buttons["pause"].tap()
        XCTAssertTrue(app.buttons["Chơi tiếp"].waitForExistence(timeout: 5))
        keep("07-pause")
    }

    func testWinningALevelOpensTheNextOne() {
        launch("-demoLevel", "1", "--demo-auto")
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 60))
        keep("08-result")
        // The level was saved, so a new launch without demo data can continue.
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Chơi màn 2"].waitForExistence(timeout: 20))
    }

    func testScreenshotsInPlay() {
        for level in [1, 3, 4, 5, 6, 7, 9, 10] {
            launch("-demoLevel", "\(level)", "--demo-auto", "-demoTimeScale", "0.12")
            XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 20))
            pause(0.5)
            keep(String(format: "10-level-%02d-a", level))
            pause(2.5)
            keep(String(format: "10-level-%02d-b", level))
        }
    }

    func testScreenshotsOfCutFish() {
        for level in [1, 3, 5, 7, 9, 10] {
            launch("-demoLevel", "\(level)", "--demo-auto", "--demo-hide-result", "-demoTimeScale", "2")
            let misses = app.descendants(matching: .any)["misses"]
            XCTAssertTrue(misses.waitForExistence(timeout: 20))
            // The clock stops when the level is won.
            let time = app.descendants(matching: .any)["time"]
            var last = ""
            let limit = Date().addingTimeInterval(60)
            while Date() < limit {
                let now = time.label
                if now == last { break }
                last = now
                pause(0.6)
            }
            keep(String(format: "20-cut-%02d", level))
        }
    }
}
