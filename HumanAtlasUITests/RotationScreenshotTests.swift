import XCTest

/// Walks the main screens in every orientation and saves a screenshot of each, so
/// layout overlap after rotation can be reviewed on any simulator (iPhone Duo included).
/// Screenshots go to `$SCREENSHOT_DIR` when set (pass `TEST_RUNNER_SCREENSHOT_DIR` to
/// xcodebuild), and are always attached to the test result.
final class RotationScreenshotTests: XCTestCase {
    private let orientations: [(String, UIDeviceOrientation)] = [
        ("portrait", .portrait),
        ("landscapeLeft", .landscapeLeft),
        ("upsideDown", .portraitUpsideDown),
        ("landscapeRight", .landscapeRight),
    ]

    @MainActor
    func testScreensInAllOrientations() throws {
        let app = XCUIApplication()
        app.launch()
        let device = XCUIDevice.shared
        device.orientation = .portrait

        // The atlas honeycomb on the All tab (the default).
        XCTAssertTrue(app.buttons["Human"].waitForExistence(timeout: 10))
        capture(app, page: "home", device: device)

        // Human atlas: wait for it to load, then select a structure so the detail card
        // is showing (the tallest panel state).
        app.buttons["Human"].tap()
        let loading = app.staticTexts["Preparing your atlas"]
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: loading)
        waitForExpectations(timeout: 180)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).tap()
        capture(app, page: "human", device: device)

        // Animal atlases, opened from the honeycomb.
        for (bubble, page) in [("Whales", "whale"), ("Birds", "bird"), ("Dogs", "dog"), ("Cats", "cat"), ("Horses", "horse")] {
            app.buttons["Back to Discover"].firstMatch.tap()
            XCTAssertTrue(app.buttons[bubble].waitForExistence(timeout: 10))
            app.buttons[bubble].tap()
            _ = app.buttons["Species field notes"].waitForExistence(timeout: 30)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            capture(app, page: page, device: device)
        }

        // Profile tab. The tab bar is hidden inside an atlas, so go back first.
        app.buttons["Back to Discover"].firstMatch.tap()
        tab("Profile", in: app).tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10))
        capture(app, page: "profile", device: device)
    }

    /// Tab bar buttons live in `tabBars` on iPhone; iPad's top tab bar exposes them as
    /// plain buttons, so fall back to those.
    @MainActor
    private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let inTabBar = app.tabBars.buttons[name]
        if inTabBar.waitForExistence(timeout: 5) { return inTabBar }
        return app.buttons[name].firstMatch
    }

    @MainActor
    private func capture(_ app: XCUIApplication, page: String, device: XCUIDevice) {
        for (name, orientation) in orientations {
            device.orientation = orientation
            sleep(2)
            let label = "\(page)-\(name)"
            let shot = XCUIScreen.main.screenshot()
            let attachment = XCTAttachment(screenshot: shot)
            attachment.name = label
            attachment.lifetime = .keepAlways
            add(attachment)
            if let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] {
                let mainDir = URL(fileURLWithPath: dir).appendingPathComponent("main")
                try? FileManager.default.createDirectory(at: mainDir, withIntermediateDirectories: true)
                try? shot.pngRepresentation.write(to: mainDir.appendingPathComponent("\(label).png"))
            }
            requestHostScreenshot(label)
        }
        device.orientation = .portrait
        // Let the rotation finish so the next tap lands where the test expects.
        sleep(2)
    }

    /// `XCUIScreen` can't reliably capture iPhone Duo's outer display, so when
    /// `$SCREENSHOT_DIR` is set, a script on the Mac watches for `<label>.ready`, takes the
    /// screenshot with `simctl io --display`, and answers with `<label>.done`.
    private func requestHostScreenshot(_ label: String) {
        guard let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { return }
        let base = URL(fileURLWithPath: dir)
        let done = base.appendingPathComponent("\(label).done")
        FileManager.default.createFile(atPath: base.appendingPathComponent("\(label).ready").path, contents: nil)
        let deadline = Date().addingTimeInterval(20)
        while !FileManager.default.fileExists(atPath: done.path), Date() < deadline {
            usleep(200_000)
        }
    }
}
