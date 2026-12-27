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
        app.buttons["book"].tap()
        XCTAssertTrue(app.buttons["fish-ho"].waitForExistence(timeout: 5))
        app.buttons["fish-loc"].tap()
        pause(0.6)
        keep("03-book")
        app.buttons["fish-ho"].tap()
        XCTAssertTrue(app.staticTexts["???"].waitForExistence(timeout: 5))
        pause(0.6)
        keep("03-book-unknown")
        app.buttons["Quay lại"].tap()
        app.buttons["Cài đặt"].tap()
        XCTAssertTrue(app.switches["Âm thanh"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches["Nhạc nền"].exists)
        pause(0.4)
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
        // It measures about 0.1 ms, 57 fps and 220 MB on a CI simulator.
        XCTAssertLessThan(values["update95"] ?? .infinity, 1)
        XCTAssertLessThan(values["p95"] ?? .infinity, 34)
        XCTAssertGreaterThan(values["fps"] ?? 0, 45)
        XCTAssertLessThan(values["memory"] ?? .infinity, 300)
    }

    /// CI turns Reduce Motion on in the simulator before it runs this one.
    func testBossWithReduceMotion() {
        launch("-demoLevel", "10", "--demo-auto", "--demo-measure")
        XCTAssertTrue(app.buttons["retry"].waitForExistence(timeout: 90))
        XCTAssertTrue(element("measured").waitForExistence(timeout: 60))
        XCTAssertTrue(element("measured").label.contains("calm=1"), "the app did not see Reduce Motion")
        keep("30-boss-reduce-motion")
    }

    func testBossIsTheLastLevel() {
        launch("-demoLevel", "10", "--demo-auto")
        XCTAssertTrue(app.buttons["retry"].waitForExistence(timeout: 90))
        XCTAssertFalse(app.buttons["next"].exists)
        pause(0.6)
        keep("09-boss-result")
    }

    func testRetryStartsOver() {
        launch("-demoLevel", "1", "--demo-auto")
        XCTAssertTrue(app.buttons["retry"].waitForExistence(timeout: 60))
        let before = element("misses").label
        XCTAssertFalse(before.hasPrefix("0 "))
        app.buttons["retry"].tap()
        // The simulated player wins the new try too, so the card must go first.
        XCTAssertTrue(app.buttons["retry"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["retry"].waitForExistence(timeout: 60))
    }

    func testPauseStopsTheClockAndResumeStartsIt() {
        launch("-demoLevel", "1")
        let board = element("board")
        XCTAssertTrue(board.waitForExistence(timeout: 20))
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.8)).tap()
        waitForMisses(1)
        app.buttons["pause"].tap()
        XCTAssertTrue(app.buttons["Chơi tiếp"].waitForExistence(timeout: 5))
        let stopped = element("time").label
        pause(1.5)
        XCTAssertEqual(element("time").label, stopped)
        app.buttons["Chơi tiếp"].tap()
        pause(1.5)
        XCTAssertNotEqual(element("time").label, stopped)
        XCTAssertEqual(element("misses").label.prefix(2), "1 ")
    }

    func testLeavingTheAppPausesTheLevel() {
        launch("-demoLevel", "1")
        let board = element("board")
        XCTAssertTrue(board.waitForExistence(timeout: 20))
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.8)).tap()
        waitForMisses(1)
        XCUIDevice.shared.press(.home)
        pause(2)
        app.activate()
        XCTAssertTrue(app.buttons["Chơi tiếp"].waitForExistence(timeout: 10))
        let stopped = element("time").label
        pause(1)
        XCTAssertEqual(element("time").label, stopped)
    }

    /// A kill in the middle of a level loses that try and nothing else.
    func testKilledInTheMiddleOfALevel() {
        launch("-demoLevel", "1", "--demo-auto")
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 60))
        app.buttons["next"].tap()
        XCTAssertTrue(element("board").waitForExistence(timeout: 5))
        app.terminate()
        app.launchArguments = []
        app.launch()
        let play = app.buttons["play"]
        XCTAssertTrue(play.waitForExistence(timeout: 20))
        // The simulated player may have won level 2 before the kill.
        XCTAssertNotEqual(play.label, "Chơi màn 1")
    }

    func testSwitchesStayAfterARelaunch() {
        launch()
        let names = ["Nhạc nền", "Âm thanh", "Rung"]
        openSettings()
        for name in names {
            XCTAssertEqual(app.switches[name].value as? String, "1")
            // The switch itself is at the right end of the row.
            app.switches[name].coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
            XCTAssertEqual(app.switches[name].value as? String, "0")
        }
        app.terminate()
        app.launchArguments = []
        app.launch()
        openSettings()
        for name in names { XCTAssertEqual(app.switches[name].value as? String, "0", name) }
    }

    private func openSettings() {
        XCTAssertTrue(app.buttons["Cài đặt"].waitForExistence(timeout: 20))
        app.buttons["Cài đặt"].tap()
        XCTAssertTrue(app.switches["Rung"].waitForExistence(timeout: 5))
    }

    /// A second finger must not chop.
    func testTwoFingersChopOnce() {
        launch("-demoLevel", "1")
        let board = element("board")
        XCTAssertTrue(board.waitForExistence(timeout: 20))
        board.twoFingerTap()
        waitForMisses(1)
        pause(1)
        XCTAssertEqual(element("misses").label.prefix(2), "1 ")
    }

    /// Every button has a spoken name and is on the screen, big enough to hit.
    func testButtonsAreNamedAndReachable() throws {
        launch("-demoLevelsDone", "10")
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        try checkButtons("menu")
        for page in ["levels", "knives", "book", "Cài đặt"] {
            app.buttons[page].tap()
            XCTAssertTrue(app.buttons["Quay lại"].waitForExistence(timeout: 5))
            try checkButtons(page)
            app.buttons["Quay lại"].tap()
            XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 5))
        }
        app.buttons["play"].tap()
        XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 5))
        try checkButtons("game")
        app.buttons["pause"].tap()
        XCTAssertTrue(app.buttons["Chơi tiếp"].waitForExistence(timeout: 5))
        try checkButtons("pause")
    }

    private func checkButtons(_ page: String) throws {
        pause(0.6)
        let screen = app.windows.firstMatch.frame
        for button in app.buttons.allElementsBoundByIndex {
            XCTAssertFalse(button.label.isEmpty, "\(page): a button has no name")
            XCTAssertTrue(screen.contains(button.frame), "\(page): \(button.label) is cut off at \(button.frame)")
            XCTAssertGreaterThanOrEqual(min(button.frame.width, button.frame.height), 44, "\(page): \(button.label)")
        }
        try app.performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion, .trait])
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
