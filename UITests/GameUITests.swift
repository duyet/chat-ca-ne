import XCTest

/// Runs the real app on a simulator and keeps screenshots of every screen.
@MainActor
final class GameUITests: XCTestCase {
    private let app = XCUIApplication()
    private var language = "vi"

    override func setUp() async throws {
        continueAfterFailure = false
        open(flat)
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    /// How far a folding phone is open. Other devices have no hinge.
    private let flat = CGFloat.pi
    private var isOpen = true
    private func open(_ angle: CGFloat) {
        isOpen = angle > 0
        hinge?.setValue(angle, forKey: "angle")
    }

    /// Asked for by name, because Xcode 27.2 and older do not have it. It
    /// works from iOS 27.3 on.
    private var hinge: NSObject? {
        let device = XCUIDevice.shared
        guard device.responds(to: NSSelectorFromString("hinge")) else { return nil }
        return device.value(forKey: "hinge") as? NSObject
    }

    private func launch(_ arguments: String...) {
        launch(arguments)
    }

    private func launch(_ arguments: [String]) {
        app.launchArguments = ["--demo-fresh", "-AppleLanguages", "(\(language))"] + arguments
        app.launch()
    }

    /// Opens the app the way a player does, with what was saved.
    private func relaunch() {
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(\(language))"]
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id] }

    private func keep(_ name: String) {
        // After unfolding, the main screen can still be the dark one outside.
        let isUnfolded = hinge != nil && isOpen
        let shot = XCTAttachment(screenshot: isUnfolded ? app.screenshot() : XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    private func waitForMisses(_ count: Int) {
        let changed = expectation(
            for: NSPredicate(format: "label BEGINSWITH %@", "\(count) "), evaluatedWith: element("misses"))
        // Right after the first launch one look alone can take 8 seconds.
        XCTAssertEqual(
            XCTWaiter().wait(for: [changed], timeout: 30), .completed, "says \(element("misses").label), not \(count)")
    }

    func testMenuPages() {
        launch("-demoLevelsDone", "6", "-demoSecrets", "9")
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        pause(2)
        keep("01-menu")
        app.buttons["levels"].tap()
        XCTAssertTrue(app.buttons["level-7"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["level-7"].isEnabled)
        XCTAssertFalse(app.buttons["level-8"].isEnabled)
        pause(0.5)
        keep("02-levels")
        // Only levels that were won can be played the hard way.
        app.buttons["hard"].tap()
        XCTAssertTrue(app.buttons["level-6"].isEnabled)
        XCTAssertFalse(app.buttons["level-7"].isEnabled)
        pause(0.3)
        keep("02-levels-hard")
        back()
        open("practice")
        XCTAssertTrue(app.buttons["practice-feint"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["practice-slice"].isEnabled)
        pause(0.4)
        keep("03-practice")
        // The tabs lead from page to page without the menu.
        app.buttons["tab-knives"].tap()
        XCTAssertTrue(app.buttons["knife-tre"].waitForExistence(timeout: 5))
        pause(0.5)
        keep("03-knives")
        app.buttons["tab-book"].tap()
        XCTAssertTrue(app.buttons["fish-ho"].waitForExistence(timeout: 5))
        app.buttons["fish-loc"].tap()
        pause(0.6)
        keep("03-book")
        app.buttons["fish-ho"].tap()
        XCTAssertTrue(app.staticTexts["???"].waitForExistence(timeout: 5))
        pause(0.6)
        keep("03-book-unknown")
        app.buttons["book-foods"].tap()
        pause(0.4)
        keep("03-book-foods")
        app.buttons["book-dishes"].tap()
        XCTAssertTrue(element("dishes").waitForExistence(timeout: 5))
        pause(0.4)
        keep("03-book-dishes")
        app.buttons["book-secrets"].tap()
        XCTAssertTrue(element("secrets").waitForExistence(timeout: 5))
        XCTAssertTrue(element("secrets").label.contains("9"))
        pause(0.4)
        keep("03-book-secrets")
        app.buttons["tab-skills"].tap()
        XCTAssertTrue(app.buttons["all-skills"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["skill-focus"].exists, "all of them only when asked for")
        pause(0.4)
        keep("03-skills")
        app.buttons["all-skills"].tap()
        XCTAssertTrue(app.buttons["skill-focus"].waitForExistence(timeout: 5))
        pause(0.4)
        keep("03-skills-all")
        back()
        openSettings()
        pause(0.4)
        keep("04-settings")
    }

    /// Every page, and the way there from the menu.
    private let pages = ["levels", "practice", "knives", "skills", "book", "settings"]

    private func open(_ page: String) {
        if ["levels", "settings"].contains(page) {
            app.buttons[page].tap()
        } else {
            app.buttons["kitchen"].tap()
            XCTAssertTrue(app.buttons["tab-\(page)"].waitForExistence(timeout: 5), page)
            app.buttons["tab-\(page)"].tap()
        }
        XCTAssertTrue(app.buttons["back"].waitForExistence(timeout: 5), page)
    }

    private func back() {
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 5))
    }

    /// Real touches: the first chop is dodged and counts as a miss.
    func testChoppingByHand() {
        launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        // A new player sees only what there is to do now.
        XCTAssertTrue(app.buttons["settings"].exists)
        XCTAssertFalse(app.buttons["levels"].exists)
        XCTAssertFalse(app.buttons["kitchen"].exists)
        keep("01-menu-new")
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
        XCTAssertTrue(app.buttons["resume"].waitForExistence(timeout: 5))
        pause(0.5)
        keep("07-pause")
    }

    func testWinningSavesAndOpensTheNextLevel() {
        launch("-demoLevel", "1", "--demo-auto")
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 60))
        pause(0.6)
        keep("08-result")
        app.buttons["details"].tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 5))
        pause(0.4)
        keep("08-details")
        app.buttons["close"].tap()
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 5))
        // Saved at once: a new launch without demo data continues.
        relaunch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        XCTAssertEqual(app.buttons["play"].label, "Chơi màn 2")
    }

    /// The card says how close it was, and the next try starts at once.
    func testLosingAndTryingAgain() {
        launch("-demoLevel", "9", "-demoLevelsDone", "8", "-demoLosses", "8", "--demo-lose")
        XCTAssertTrue(element("lost").waitForExistence(timeout: 90))
        XCTAssertTrue(app.buttons["help"].exists, "no help after many losses")
        XCTAssertFalse(app.buttons["next"].exists)
        XCTAssertTrue(app.buttons["pack"].exists, "the way to the tools")
        pause(0.5)
        keep("08-lost")
        let began = Date()
        app.buttons["retry"].tap()
        XCTAssertTrue(app.buttons["retry"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["pause"].isHittable)
        // Mostly the time XCTest itself takes.
        XCTAssertLessThan(Date().timeIntervalSince(began), 4)
    }

    /// Scales make the knife better, and points teach a skill. Both stay.
    func testUpgradingAndLearning() {
        launch("-demoLevelsDone", "6")
        XCTAssertTrue(app.buttons["kitchen"].waitForExistence(timeout: 20))
        open("knives")
        XCTAssertTrue(element("scales").waitForExistence(timeout: 5))
        let before = element("scales").label
        app.buttons["upgrade"].tap()
        pause(0.6)
        XCTAssertNotEqual(element("scales").label, before)
        keep("12-upgraded")
        let after = element("scales").label
        app.buttons["tab-skills"].tap()
        XCTAssertTrue(element("points").waitForExistence(timeout: 5))
        let points = element("points").label
        // One of the three that are suggested.
        app.buttons["train-quick"].tap()
        XCTAssertNotEqual(element("points").label, points)
        let left = element("points").label
        // And one out of all of them.
        app.buttons["all-skills"].tap()
        XCTAssertTrue(app.buttons["skill-steady"].waitForExistence(timeout: 5))
        app.buttons["skill-steady"].tap()
        app.buttons["train"].tap()
        XCTAssertNotEqual(element("points").label, left)
        keep("12-learned")
        relaunch()
        XCTAssertTrue(app.buttons["kitchen"].waitForExistence(timeout: 20))
        open("knives")
        XCTAssertTrue(element("scales").waitForExistence(timeout: 5))
        XCTAssertEqual(element("scales").label, after)
    }

    /// Each lesson comes while the game goes on, the first time it matters, and
    /// not again.
    func testLessonsComeOnce() {
        let slow = ["--demo-auto", "--demo-guides", "-demoTimeScale", "0.25"]
        launch(["-demoLevel", "5", "-demoLevelsDone", "4"] + slow)
        XCTAssertTrue(element("guide-parry").waitForExistence(timeout: 90))
        keep("16-guide-parry")
        launch(["-demoLevel", "3", "-demoLevelsDone", "2"] + slow)
        XCTAssertTrue(element("guide-order").waitForExistence(timeout: 20))
        keep("16-guide-order")
        XCTAssertTrue(element("guide-feast").waitForExistence(timeout: 60))
        pause(1)
        keep("16-guide-feast")
        XCTAssertTrue(app.buttons["retry"].waitForExistence(timeout: 90))
        app.buttons["retry"].tap()
        XCTAssertTrue(element("hint").waitForExistence(timeout: 10), "the hint of the level")
        XCTAssertFalse(element("guide-order").exists)
        XCTAssertFalse(element("guide-feast").waitForExistence(timeout: 20))
    }

    /// The first time there are tools: pick some, then use one on the board. After
    /// that a level starts at once, and the way to the tools is on the map.
    func testPackingForALevel() {
        launch("-demoLevelsDone", "10")
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        app.buttons["play"].tap()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 5))
        for tool in ["towel", "bait", "salt", "tongs", "lid"] where app.buttons["tool-\(tool)"].isSelected {
            app.buttons["tool-\(tool)"].tap()
        }
        app.buttons["tool-towel"].tap()
        app.buttons["tool-salt"].tap()
        XCTAssertTrue(app.buttons["tool-towel"].isSelected)
        XCTAssertTrue(app.buttons["tool-salt"].isSelected)
        keep("17-prep")
        app.buttons["start"].tap()
        let salt = app.buttons["tool-salt"]
        XCTAssertTrue(salt.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["tool-bait"].exists)
        let full = salt.label
        salt.tap()
        XCTAssertTrue(salt.isSelected)
        element("board").coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).tap()
        let used = expectation(for: NSPredicate(format: "label != %@", full), evaluatedWith: salt)
        XCTAssertEqual(XCTWaiter().wait(for: [used], timeout: 10), .completed, "one salt less")
        XCTAssertFalse(salt.isSelected)
        XCTAssertTrue(element("misses").label.hasPrefix("0 "), "salting is no miss")
        keep("17-salt")
        app.buttons["pause"].tap()
        XCTAssertTrue(app.buttons["leave"].waitForExistence(timeout: 5))
        app.buttons["leave"].tap()
        XCTAssertTrue(app.buttons["level-11"].waitForExistence(timeout: 5), "back on the map")
        app.buttons["level-11"].tap()
        XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 5), "at once this time")
        XCTAssertFalse(app.buttons["start"].exists)
        XCTAssertTrue(app.buttons["tool-salt"].exists, "with the tools of the last time")
        app.buttons["pause"].tap()
        XCTAssertTrue(app.buttons["leave"].waitForExistence(timeout: 5))
        app.buttons["leave"].tap()
        XCTAssertTrue(app.buttons["pack"].waitForExistence(timeout: 5))
        app.buttons["pack"].tap()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 5))
    }

    /// Poking the duck three times is a secret, and it is told once.
    func testFindingASecret() {
        launch("-demoLevelsDone", "4")
        XCTAssertTrue(app.buttons["levels"].waitForExistence(timeout: 20))
        app.buttons["levels"].tap()
        XCTAssertTrue(app.buttons["duck"].waitForExistence(timeout: 5))
        for _ in 0..<3 { app.buttons["duck"].tap() }
        XCTAssertTrue(element("secret").waitForExistence(timeout: 3))
        keep("13-secret")
        XCTAssertTrue(element("secret").waitForNonExistence(timeout: 6))
        app.buttons["duck"].tap()
        XCTAssertFalse(element("secret").waitForExistence(timeout: 1))
        back()
        open("book")
        app.buttons["book-secrets"].tap()
        XCTAssertTrue(element("secrets").waitForExistence(timeout: 5))
        XCTAssertTrue(element("secrets").label.contains("1"))
    }

    /// The hidden levels, and what the knives leave on each board.
    func testHiddenLevelsAndMarks() {
        for level in [101, 102] {
            launch("-demoLevel", "\(level)", "--demo-auto", "-demoTimeScale", "0.3")
            XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 20))
            pause(4)
            keep("14-hidden-\(level)")
        }
        for (i, level) in [3, 8, 11, 14, 17].enumerated() {
            let knife = ["thep", "tre", "vang", "kho", "thep"][i]
            launch("-demoLevel", "\(level)", "-demoKnife", knife, "-demoChops", "36", "--demo-hide-result")
            XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 20))
            pause(1.5)
            keep("15-marks-\(level)-\(knife)")
        }
    }

    /// 500 chops on one board must stay as light as the first ones.
    func testFrameTimesAfter500Chops() {
        launch("-demoLevel", "17", "-demoChops", "500", "--demo-auto", "--demo-measure")
        checkFrames("performance-500-chops")
    }

    /// The practice board takes real gestures and never ends.
    func testPracticeBoard() {
        launch("-demoPractice", "heavy")
        let board = element("board")
        XCTAssertTrue(board.waitForExistence(timeout: 20))
        pause(0.8)
        keep("11-practice")
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).press(forDuration: 0.8)
        pause(1)
        XCTAssertTrue(app.buttons["pause"].isHittable)
        XCTAssertTrue(element("practised").exists)
    }

    /// The words change at once, and stay after a new start.
    func testLanguageSwitch() {
        launch()
        openSettings()
        choose("en")
        XCTAssertTrue(app.staticTexts["Settings"].waitForExistence(timeout: 5))
        pause(0.3)
        keep("04-settings-en")
        back()
        XCTAssertEqual(app.buttons["play"].label, "Play level 1")
        keep("01-menu-en")
        app.terminate()
        // Without the argument, which would win over the saved choice.
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["play"].label.hasPrefix("Play level"))
        openSettings()
        choose("vi")
        XCTAssertTrue(app.staticTexts["Cài đặt"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["play"].label.hasPrefix("Chơi màn"))
    }

    /// The list with the languages opens over the page.
    private func choose(_ language: String) {
        app.buttons["list-language"].tap()
        XCTAssertTrue(app.buttons["language-\(language)"].waitForExistence(timeout: 5))
        pause(0.3)
        keep("04-languages")
        app.buttons["language-\(language)"].tap()
    }

    /// The main screens in all ten languages, and what iOS thinks is cut off.
    func testEveryLanguage() throws {
        for code in ["vi", "en", "zh-Hans", "ja", "ko", "th", "id", "es", "pt-BR", "fr"] {
            language = code
            var clipped: [String] = []
            launch("-demoLevelsDone", "8")
            XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
            pause(0.8)
            keep("50-\(code)-1-menu")
            for page in pages where page != "levels" {
                open(page)
                pause(0.5)
                keep("50-\(code)-2-\(page)")
                try app.performAccessibilityAudit(for: .textClipped) { issue in
                    clipped.append("\(page): \(issue.element?.label ?? issue.compactDescription)")
                    return true
                }
                if page == "book" {
                    app.buttons["book-foods"].tap()
                    pause(0.4)
                    keep("50-\(code)-2-foods")
                }
                back()
            }
            app.buttons["play"].tap()
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 5))
            pause(0.5)
            keep("50-\(code)-2-prep")
            try app.performAccessibilityAudit(for: .textClipped) { issue in
                clipped.append("prep: \(issue.element?.label ?? issue.compactDescription)")
                return true
            }
            launch("-demoLevel", "8", "-demoLevelsDone", "7", "--demo-auto", "-demoTimeScale", "0.3")
            XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 20))
            pause(4)
            keep("50-\(code)-3-play")
            launch("-demoLevel", "3", "-demoLevelsDone", "2", "--demo-auto")
            XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 60))
            pause(0.8)
            keep("50-\(code)-4-won")
            let report = XCTAttachment(string: clipped.isEmpty ? "nothing" : clipped.joined(separator: "\n"))
            report.name = "clipped-\(code)"
            report.lifetime = .keepAlways
            add(report)
        }
    }

    /// Slow motion catches the tell, the dodge and the dizzy window.
    func testScreenshotsInPlay() {
        for level in [2, 4, 6, 7, 9, 11, 13, 15, 17, 20] {
            launch("-demoLevel", "\(level)", "--demo-auto", "-demoTimeScale", "0.12")
            XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 20))
            pause(1)
            keep(String(format: "10-level-%02d-a", level))
            pause(2.5)
            keep(String(format: "10-level-%02d-b", level))
        }
    }

    /// Stops right when it happens, so the picture shows it every time.
    func testLittleKnifeAndManySlices() {
        for (level, moment) in [(5, "parry"), (8, "parry"), (5, "beaten"), (3, "slices"), (13, "slices"), (20, "slices")] {
            let trick = moment == "slices" ? [] : ["-demoTrick", "parry"]
            launch(["-demoLevel", "\(level)", "--demo-auto", "--demo-hide-result", "-demoFreeze", moment] + trick)
            XCTAssertTrue(element("measured").waitForExistence(timeout: 90), "\(moment) never came on level \(level)")
            keep(String(format: "21-%@-%02d", moment, level))
        }
    }

    /// Every trick, a tool on the board and the shield of the boss.
    func testTricksAndTools() {
        let tricks = ["umbrella", "lid", "decoy", "boat", "clamp", "thief", "rope", "phone", "whistle", "banner", "duel"]
        var scenes = tricks.map { ("trick-\($0)", $0 == "duel" ? 20 : 15, "trick", ["-demoTrick", $0]) }
        scenes += [("salt", 12, "tool", ["-demoTools", "salt,towel"]), ("lid", 13, "tool", ["-demoTools", "lid"]), ("adapt", 20, "adapt", [])]
        for (name, level, moment, more) in scenes {
            launch(["-demoLevel", "\(level)", "--demo-auto", "--demo-hide-result", "-demoFreeze", moment] + more)
            XCTAssertTrue(element("measured").waitForExistence(timeout: 90), "\(name) never came on level \(level)")
            keep("22-\(name)")
        }
    }

    /// Clean pictures of the real game for the App Store, on a folding phone
    /// open and closed. Runs only when somebody starts the workflow by hand.
    func testStorePictures() {
        for (state, angle) in hinge == nil ? [("", flat)] : [("open-", flat), ("closed-", 0)] {
            open(angle)
            // The big screen of the Duo lies the other way.
            XCUIDevice.shared.orientation = state == "open-" ? .portrait : .landscapeLeft
            for code in ["vi", "en"] {
                language = code
                let name = "\(state)\(code)"
                let scenes = [
                    ("1-taunt", 2, "taunt", "--demo-lose"), ("2-slices", 10, "slices", "--demo-auto"),
                    ("3-parry", 8, "parry", "--demo-auto"), ("4-foods", 15, "foods", "--demo-auto"),
                    ("5-market", 7, "dodge", "--demo-auto"), ("8-hard", 20, "taunt", "--demo-hard"),
                ]
                for (scene, level, moment, how) in state == "open-" ? scenes : Array(scenes.prefix(1)) {
                    launch(
                        "-demoLevel", "\(level)", "-demoLevelsDone", "\(level - 1)", how, how == "--demo-hard" ? "--demo-lose" : how,
                        "--demo-hide-result", "-demoFreeze", moment, "-demoTrick", moment == "parry" ? moment : "")
                    XCTAssertTrue(element("measured").waitForExistence(timeout: 90), "\(scene) never came")
                    keep("store-\(name)-\(scene)")
                }
                guard state == "open-" else { continue }
                launch("-demoLevelsDone", "17", "-demoSecrets", "9", "-demoUpgrades", "3")
                XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
                pause(2)
                keep("store-\(name)-9-menu")
                for (page, scene) in [("knives", "6-knives"), ("skills", "6-skills"), ("levels", "7-map")] {
                    open(page)
                    pause(1)
                    keep("store-\(name)-\(scene)")
                    back()
                }
            }
        }
    }

    func testScreenshotsOfCutFish() {
        for level in [1, 6, 10, 14, 20] {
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
        launch("-demoLevel", "19", "--demo-auto", "--demo-measure")
        checkFrames("performance")
    }

    private func checkFrames(_ name: String) {
        let measured = element("measured")
        XCTAssertTrue(measured.waitForExistence(timeout: 120))
        let text = XCTAttachment(string: measured.label)
        text.name = name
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
        launch("-demoLevel", "20", "--demo-auto", "--demo-measure")
        XCTAssertTrue(app.buttons["retry"].waitForExistence(timeout: 90))
        XCTAssertTrue(element("measured").waitForExistence(timeout: 60))
        XCTAssertTrue(element("measured").label.contains("calm=1"), "the app did not see Reduce Motion")
        keep("30-boss-reduce-motion")
    }

    func testBossIsTheLastLevel() {
        launch("-demoLevel", "20", "--demo-auto")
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
        XCTAssertTrue(app.buttons["resume"].waitForExistence(timeout: 5))
        let stopped = element("time").label
        pause(1.5)
        XCTAssertEqual(element("time").label, stopped)
        app.buttons["resume"].tap()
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
        XCTAssertTrue(app.buttons["resume"].waitForExistence(timeout: 10))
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
        relaunch()
        let play = app.buttons["play"]
        XCTAssertTrue(play.waitForExistence(timeout: 20))
        // The simulated player may have won level 2 before the kill.
        XCTAssertNotEqual(play.label, "Chơi màn 1")
    }

    func testSwitchesStayAfterARelaunch() {
        launch()
        let names = ["music", "sound", "voices", "haptics"].map { "switch-\($0)" }
        openSettings()
        for name in names {
            XCTAssertEqual(app.switches[name].value as? String, "1")
            // The switch itself is at the right end of the row.
            app.switches[name].coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
            XCTAssertEqual(app.switches[name].value as? String, "0")
        }
        relaunch()
        openSettings()
        for name in names { XCTAssertEqual(app.switches[name].value as? String, "0", name) }
    }

    private func openSettings() {
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 20))
        app.buttons["settings"].tap()
        XCTAssertTrue(app.switches["switch-haptics"].waitForExistence(timeout: 5))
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
        for page in pages {
            open(page)
            try checkButtons(page)
            if page == "skills" {
                app.buttons["all-skills"].tap()
                try checkButtons("all skills")
            }
            if page == "settings" {
                app.buttons["list-language"].tap()
                XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 5))
                try checkButtons("languages")
                app.buttons["close"].tap()
            }
            back()
        }
        app.buttons["play"].tap()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 5))
        try checkButtons("prep")
        app.buttons["start"].tap()
        XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 5))
        try checkButtons("game")
        app.buttons["pause"].tap()
        XCTAssertTrue(app.buttons["resume"].waitForExistence(timeout: 5))
        try checkButtons("pause")
        launch("-demoLevel", "6", "-demoLevelsDone", "5", "--demo-auto")
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 90))
        try checkButtons("won")
        app.buttons["details"].tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 5))
        try checkButtons("details")
        launch("-demoLevel", "9", "-demoLevelsDone", "8", "-demoLosses", "8", "--demo-lose")
        XCTAssertTrue(app.buttons["help"].waitForExistence(timeout: 90))
        try checkButtons("lost")
    }

    private func checkButtons(_ page: String) throws {
        pause(0.6)
        checkFrames(page, in: app.windows.firstMatch.frame)
        try app.performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion, .trait])
    }

    /// A page that scrolls may go on below the screen, but never beside it. The
    /// map goes on at every side.
    private func checkFrames(_ page: String, in screen: CGRect) {
        let scrolls = app.scrollViews.count > 0
        let mapScrolls = scrolls && app.buttons["duck"].exists
        for button in app.buttons.allElementsBoundByIndex {
            XCTAssertFalse(button.label.isEmpty, "\(page): a button has no name")
            var place = button.frame
            if scrolls { place.origin.y = screen.minY; place.size.height = min(place.height, screen.height) }
            if !mapScrolls {
                XCTAssertTrue(screen.contains(place), "\(page): \(button.label) is cut off at \(button.frame) in \(screen)")
            }
            XCTAssertGreaterThanOrEqual(min(button.frame.width, button.frame.height), 44, "\(page): \(button.label)")
        }
    }

    // MARK: Sizes

    /// Every page and the board in windows as other devices, Split View and a
    /// hand that pulls at the corner make them. Runs on a big iPad.
    func testEverySize() {
        let sizes = [(375, 1000), (507, 960), (600, 1000), (678, 466), (560, 400), (951, 669), (669, 951), (1000, 420), (1032, 640)]
        for (width, height) in sizes {
            let name = "60-\(width)x\(height)"
            let size = ["-demoSizes", "\(width)x\(height)"]
            launch(["-demoLevelsDone", "10"] + size)
            XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
            let screen = app.windows.firstMatch.frame
            let window = CGRect(x: screen.midX - Double(width) / 2, y: screen.midY - Double(height) / 2, width: Double(width), height: Double(height))
                .insetBy(dx: -1, dy: -1)
            pause(1)
            keep("\(name)-menu")
            checkFrames("\(name) menu", in: window)
            for page in pages {
                open(page)
                pause(0.6)
                keep("\(name)-\(page)")
                checkFrames("\(name) \(page)", in: window)
                back()
            }
            app.buttons["play"].tap()
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 5))
            pause(0.6)
            keep("\(name)-prep")
            checkFrames("\(name) prep", in: window)
            launch(["-demoLevel", "8", "-demoLevelsDone", "7", "--demo-auto", "-demoTimeScale", "0.3"] + size)
            // Too narrow for a fair board: it says so and plays nothing.
            if width < 520 {
                XCTAssertTrue(element("no-room").waitForExistence(timeout: 20))
                keep("\(name)-play")
                checkFrames("\(name) no room", in: window)
                continue
            }
            XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 20))
            XCTAssertFalse(element("no-room").exists, "\(name) has room")
            pause(4)
            keep("\(name)-play")
            checkFrames("\(name) play", in: window)
            launch(["-demoLevel", "3", "-demoLevelsDone", "2", "--demo-auto"] + size)
            XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 60))
            pause(0.8)
            keep("\(name)-won")
            checkFrames("\(name) won", in: window)
        }
    }

    /// The window changes again and again while the simulated player plays,
    /// also when it is too small for a while. The game goes on and is won.
    func testResizingDuringTheBoss() {
        launch("-demoLevel", "20", "--demo-auto", "-demoSizeWait", "5",
            "-demoSizes", "1000x700,600x1000,375x900,678x466,951x669,1032x700")
        XCTAssertTrue(element("no-room").waitForExistence(timeout: 40))
        XCTAssertTrue(element("no-room").waitForNonExistence(timeout: 20))
        XCTAssertTrue(app.buttons["retry"].waitForExistence(timeout: 120))
        keep("61-boss-resized")
    }

    /// Turning the device stops the clock, counts down and goes on with the
    /// same numbers.
    func testTurningDuringALevel() {
        // Slow enough for the test to see the short countdown: looking for it
        // can take a second on a busy simulator.
        launch("-demoLevel", "1", "-demoTimeScale", "0.4")
        startAndMiss()
        XCUIDevice.shared.orientation = .portrait
        checkCountdown("62-turned")
        XCUIDevice.shared.orientation = .landscapeRight
        checkCountdown("62-turned-back")
        XCUIDevice.shared.orientation = .portrait
        launch("-demoLevelsDone", "10")
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        pause(1)
        keep("62-portrait-menu")
        for page in pages {
            open(page)
            pause(0.6)
            keep("62-portrait-\(page)")
            checkFrames("portrait \(page)", in: app.windows.firstMatch.frame)
            back()
        }
    }

    /// iPhone Duo: closed, open and partly folded in the middle of a level.
    func testFoldingDuringALevel() {
        XCTAssertNotNil(hinge, "this device cannot fold")
        launch("-demoLevel", "1")
        startAndMiss()
        open(0)
        pause(1)
        app.activate()
        if app.buttons["resume"].waitForExistence(timeout: 5) { app.buttons["resume"].tap() }
        checkRunning("63-closed")
        open(flat)
        pause(1)
        if app.buttons["resume"].waitForExistence(timeout: 3) { app.buttons["resume"].tap() }
        checkRunning("63-open")
        open(.pi / 2)
        pause(4)
        keep("63-half-folded")
        XCTAssertTrue(app.buttons["pause"].exists || element("no-room").exists)
        XCTAssertEqual(element("misses").label.prefix(2), "1 ")
        XCUIDevice.shared.orientation = .portrait
        // One way around the fold lies across, the other way down the middle.
        pause(8)
        keep("63-half-folded-turned")
        XCTAssertTrue(app.buttons["pause"].exists || element("no-room").exists)
        XCTAssertEqual(element("misses").label.prefix(2), "1 ")
        open(0)
        launch("-demoLevelsDone", "10")
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
        pause(1)
        keep("63-closed-menu")
        for page in pages {
            open(page)
            pause(0.6)
            keep("63-closed-\(page)")
            checkFrames("closed \(page)", in: app.windows.firstMatch.frame)
            back()
        }
    }

    /// The layout on both sides of a fold, with a fold that the app pretends in
    /// a window as big as an open iPhone Duo.
    func testFoldedLayouts() {
        let size = ["-demoSizes", "951x669"]
        for (fold, isPlayable) in [("across", true), ("down", false)] {
            launch(["-demoLevel", "8", "-demoLevelsDone", "7", "--demo-auto", "-demoTimeScale", "0.3", "-demoFold", fold] + size)
            XCTAssertTrue(element(isPlayable ? "pause" : "no-room").waitForExistence(timeout: 20))
            pause(3)
            keep("64-fold-\(fold)")
            XCTAssertEqual(element("no-room").exists, !isPlayable)
            checkFrames("fold \(fold)", in: app.windows.firstMatch.frame)
            launch(["-demoLevelsDone", "10", "-demoFold", fold] + size)
            XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 20))
            pause(1)
            keep("64-fold-\(fold)-menu")
        }
    }

    private func startAndMiss() {
        let board = element("board")
        XCTAssertTrue(board.waitForExistence(timeout: 20))
        pause(1)
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.7)).tap()
        waitForMisses(1)
    }

    private func checkCountdown(_ name: String) {
        XCTAssertTrue(element("countdown").waitForExistence(timeout: 5), "no countdown")
        keep("\(name)-count")
        XCTAssertTrue(element("countdown").waitForNonExistence(timeout: 8))
        checkRunning(name)
    }

    private func checkRunning(_ name: String) {
        _ = element("countdown").waitForNonExistence(timeout: 8)
        keep(name)
        XCTAssertEqual(element("misses").label.prefix(2), "1 ")
        let time = element("time").label
        pause(1.5)
        XCTAssertNotEqual(element("time").label, time, "the clock stands still")
    }

    /// Plays three levels at normal speed for the video.
    func testVideoTour() {
        launch()
        pause(4)
        for level in [1, 8, 20] {
            launch("-demoLevel", "\(level)", "--demo-auto")
            _ = app.buttons["next"].waitForExistence(timeout: 40)
            pause(1.5)
        }
    }
}
