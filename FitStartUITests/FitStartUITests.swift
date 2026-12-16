import XCTest

/// End-to-end journeys. The app runs with `-ui-testing`: an in-memory store, timers 10x faster
/// and no sound. Run with Cmd+U in Xcode on an iPhone simulator.
final class FitStartUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testOnboardingWorkoutAndSummary() {
        completeOnboarding()

        let start = app.buttons["today.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 5), "Today shows the first workout")
        start.tap()

        // Let the get-ready phase and the first exercise run (about 4 s at 10x), then skip the rest.
        let skip = app.buttons["player.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        sleep(6)
        let done = app.buttons["summary.done"]
        var taps = 0
        while !done.exists && taps < 80 {
            if skip.exists { skip.tap() }
            taps += 1
        }
        XCTAssertTrue(done.waitForExistence(timeout: 5), "Summary appears")
        XCTAssertTrue(app.staticTexts["Workout complete"].exists, "At least one exercise counted")
        done.tap()

        XCTAssertTrue(app.staticTexts["Done for today"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["today.start"].exists, "One plan workout a day")
    }

    func testEraseReturnsToOnboarding() {
        completeOnboarding()
        tapTab("Settings")

        let yourData = app.buttons["settings.data"]
        scroll(to: yourData)
        yourData.tap()

        let erase = app.buttons["data.erase"]
        XCTAssertTrue(erase.waitForExistence(timeout: 5))
        erase.tap()
        let confirm = app.buttons["Erase everything"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.buttons["onboarding.start"].waitForExistence(timeout: 5))
    }

    func testPlanShowsFourWeeks() {
        completeOnboarding()
        tapTab("Plan")
        XCTAssertTrue(app.staticTexts["Week 1"].waitForExistence(timeout: 5))
        scroll(to: app.staticTexts["Week 4"])
    }

    // MARK: Helpers

    private func completeOnboarding() {
        let start = app.buttons["onboarding.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()

        let next = app.buttons["onboarding.continue"]
        app.buttons["goal.strength"].tap()
        app.buttons["goal.mobility"].tap()
        next.tap()  // goals
        next.tap()  // level
        next.tap()  // days

        // Turn reminders off so no permission alert appears.
        let reminder = app.switches["onboarding.reminder"]
        XCTAssertTrue(reminder.waitForExistence(timeout: 5))
        if reminder.value as? String == "1" {
            // Tap the switch itself, at the trailing edge of the row.
            reminder.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        }
        XCTAssertEqual(reminder.value as? String, "0")
        next.tap()  // reminder
        next.tap()  // disclaimer
        XCTAssertTrue(app.staticTexts["Your plan is ready"].waitForExistence(timeout: 5))
        next.tap()  // ready
    }

    private func tapTab(_ name: String) {
        let tab = app.tabBars.buttons[name]
        if tab.waitForExistence(timeout: 3) {
            tab.tap()
        } else {
            app.buttons[name].firstMatch.tap()
        }
    }

    private func scroll(to element: XCUIElement) {
        var swipes = 0
        while !element.isHittable && swipes < 10 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(element.isHittable)
    }
}
