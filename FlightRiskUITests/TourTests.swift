import UIKit
import XCTest

/// Plays through the app and attaches screenshots, so CI can show what it looks like without a phone.
final class TourTests: XCTestCase {
    let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-uitest"]
        app.launchEnvironment["ELEVEN"] = "http://127.0.0.1:8880"
        app.launch()
        // The same tour doubles as the iPad landscape check.
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCUIDevice.shared.orientation = .landscapeLeft
            sleep(2)
            let window = app.windows.firstMatch.frame
            XCTAssertGreaterThan(window.width, window.height, "the iPad tour must run in landscape")
        }
    }

    private func shot(_ name: String) {
        sleep(1)    // let transitions finish
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())   // the app's own is cropped in landscape
        a.name = name; a.lifetime = .keepAlways
        add(a)
    }

    /// On screen and not behind the title bar, which iOS 26 lets things show through.
    private func clear(_ b: XCUIElement) -> Bool {
        guard b.exists, b.isHittable else { return false }
        let bar = app.navigationBars.firstMatch
        return !bar.exists || b.frame.midY > bar.frame.maxY || bar.buttons[b.label].exists
    }

    /// Slowly, as a flick can jump past things, and one more at the top closes the sheet. And along the margin of the page,
    /// because a segmented switch under the finger would keep the drag for itself.
    private func dragDown() {
        let x = UIDevice.current.userInterfaceIdiom == .pad ? 0.735 : 0.975
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.35))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.7)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
    }

    private func tap(_ id: String) { find(id).tap() }

    private func find(_ id: String) -> XCUIElement {
        let b = app.buttons[id].firstMatch
        // Lists only build what's near the screen, so a button further down doesn't exist until we scroll to it.
        if !b.waitForExistence(timeout: 3) || !clear(b) {
            for _ in 0..<6 where !clear(b) { app.swipeUp(); usleep(500_000) }    // let it settle
            for _ in 0..<14 where !clear(b) { dragDown(); usleep(500_000) }
        }
        XCTAssertTrue(b.exists, "no button \(id)")
        return b
    }

    private func addPlayer(_ name: String) {
        tap("add-player")
        let field = app.textFields["name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "no form to add \(name)")
        field.tap()
        field.typeText(name)
        // A new iPhone's keyboard explains itself once, on top of everything.
        let tip = app.buttons["Continue"].firstMatch
        if tip.exists { tip.tap() }
        tap("save-player")
    }

    func testTour() {
        shot("01-home")
        tap("New game")
        shot("02-setup")
        addPlayer("Thandi")
        addPlayer("Gary")
        shot("03-players")
        addPlayer("Oops")
        tap("edit-players")
        shot("03a-editing")
        tap("Edit Oops")
        let name = app.textFields["name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertEqual(name.value as? String, "Oops")
        name.tap()
        name.typeText("ie")
        shot("03b-edit-player")
        tap("save-player")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Edit ' AND label CONTAINS 'ie'")).firstMatch.waitForExistence(timeout: 5), "the new name didn't stick")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Edit ' AND label CONTAINS 'ie'")).firstMatch.tap()
        tap("delete-player")
        let sure = app.alerts.buttons["Delete"]
        XCTAssertTrue(sure.waitForExistence(timeout: 5))
        sure.tap()
        XCTAssertTrue(app.buttons["save-player"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Edit ' AND label CONTAINS 'ie'")).firstMatch.exists)
        tap("edit-players")
        tap("start")
        shot("04-board")
        // A tap in the middle of the board is a bullseye.
        app.descendants(matching: .any)["board"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        shot("05-after-bull")
        tap("undo")
        tap("toggle-input")
        for _ in 0..<3 { tap("mult-3"); tap("key-20") }
        shot("06-maximum")

        for (game, name) in [("cricket", "07-cricket"), ("killer", "08-killer"), ("shanghai", "09-shanghai")] {
            tap("menu")
            tap("New game")
            for _ in 0..<3 { app.swipeDown() }
            tap("game-\(game)")
            tap("start")
            // Starting over an unfinished game asks first.
            let bin = app.buttons["Bin it and start"]
            if bin.waitForExistence(timeout: 2) { bin.tap() }
            shot(name)
        }
        // Single, double and treble 1 is a Shanghai: instant win.
        for m in 1...3 { tap("mult-\(m)"); tap("key-1") }
        XCTAssertTrue(app.staticTexts["winner"].waitForExistence(timeout: 5))
        shot("10-winner")
        // Twice more, to fill the hall of fame.
        for _ in 0..<2 {
            tap("Rematch")
            for m in 1...3 { tap("mult-\(m)"); tap("key-1") }
            XCTAssertTrue(app.staticTexts["winner"].waitForExistence(timeout: 5))
        }
        tap("Main menu")
        tap("Hall of fame")
        shot("11-hall-of-fame")
        app.swipeUp()
        shot("11a-hall-of-fame-more")
        tap("Done")
        tap("Settings")
        shot("12-settings")
        tap("voice-theme")
        app.swipeUp()
        shot("13-voices")
        tap("Done")
        // A full house is the tightest fit.
        tap("New game")
        for n in ["Veejay", "Lwazi", "Priya", "Hendrik"] { addPlayer(n) }
        for _ in 0..<3 { app.swipeDown() }
        tap("game-x01")
        tap("start")
        shot("13a-six-players")
        tap("menu")
        // Every theme's lettering and scenery.
        for theme in ["neon", "pirate", "haunted", "spy", "brit", "braai"] {
            tap("theme-\(theme)")
            shot("14-\(theme)")
            tap("New game")
            tap("start")
            let bin = app.buttons["Bin it and start"]
            if bin.waitForExistence(timeout: 2) { bin.tap() }
            shot("14-\(theme)-board")
            tap("menu")
        }
    }

    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(text)
    }

    /// Needs scripts/pretend_voices.py running on port 8880.
    func testVoices() {
        tap("Settings")
        app.swipeUp()
        if #available(iOS 26, *) {
            tap("engine-device")
            let download = app.buttons["device-download"]
            for _ in 0..<4 where !download.waitForExistence(timeout: 2) { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(download.exists, "no way to download Kokoro")
            shot("14a-on-device")
            tap("engine-kokoro")
        } else {
            tap("engine-kokoro")
            XCTAssertFalse(app.buttons["engine-device"].exists, "Kokoro crashes this version of iOS")
        }
        type("127.0.0.1", into: app.textFields["kokoro-address"])
        tap("connect")
        XCTAssertTrue(app.staticTexts["voice-connected"].waitForExistence(timeout: 10), "no connection to the pretend Kokoro")
        tap("voice-bf_emma")
        tap("voice-theme")
        shot("15-kokoro")
        tap("engine-eleven")
        type("bad", into: app.secureTextFields["eleven-key"])
        tap("save-key")
        XCTAssertTrue(app.staticTexts["voice-trouble"].waitForExistence(timeout: 10), "a wrong key should be reported")
        shot("16-eleven-bad-key")
        tap("remove-key")
        type("good", into: app.secureTextFields["eleven-key"])
        tap("save-key")
        XCTAssertTrue(app.staticTexts["8,800 credits left this month"].waitForExistence(timeout: 10))
        tap("voice-abc123")
        shot("17-eleven")
        tap("engine-kokoro")
        XCTAssertTrue(find("As you play").isSelected, "making lines as you play should be the default")
        tap("Pre-generate")
        shot("17a-pre-generate")
        XCTAssertTrue(app.staticTexts["voice-connected"].waitForExistence(timeout: 10))
        let volume = app.sliders["Voice volume"]
        for _ in 0..<6 where !volume.waitForExistence(timeout: 1) { dragDown() }
        XCTAssertTrue(volume.exists, "no volume slider")
        tap("Done")
        tap("New game")
        addPlayer("Zanele")
        shot("18-recording")
        tap("start")
        tap("toggle-input")
        for _ in 0..<3 { tap("mult-1"); tap("key-1") }
        sleep(3)
        shot("19-heckled")
    }
}
