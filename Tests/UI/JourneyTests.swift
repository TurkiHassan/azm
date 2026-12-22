import XCTest

@MainActor
final class JourneyTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ page: String, _ extras: [String] = [], language: String = "en") {
        continueAfterFailure = false
        app.launchArguments = ["-nosave", "-fresh", "-samplesteps", "-lang", language,
                               "-scheme", "proStyle", "-page", page] + extras
        app.launch()
    }

    @discardableResult
    private func tap(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let button = app.buttons[identifier].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), "Missing \(identifier)", file: file, line: line)
        button.tap()
        return button
    }

    func testWelcomeToHomeAndRoutine() {
        launch("onboarding", ["-empty"], language: "ar")
        tap("welcome.continue")
        tap("setup.complete")
        tap("home.hero")
        tap("routine.start")
        XCTAssertTrue(app.buttons["focus.complete"].waitForExistence(timeout: 6))
    }

    func testStartGoesStraightToTheFirstSet() {
        launch("home", ["-empty"], language: "ar")
        tap("home.start")
        XCTAssertTrue(app.buttons["focus.complete"].waitForExistence(timeout: 6))
        tap("focus.guide")
    }

    func testHistoryFromArabicHome() {
        launch("home", language: "ar")
        tap("home.day.-1")
        tap("home.day.0")
        tap("home.history")
        tap("history.row")
        XCTAssertTrue(app.staticTexts["recap.title"].waitForExistence(timeout: 5))
    }

    func testProgressDayAndFirstWorkout() {
        launch("progress")
        tap("progress.replay")
        let line = app.descendants(matching: .any)["progress.line"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 6))
        line.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'First logged session'")).firstMatch.waitForExistence(timeout: 4),
                      "Touching the start of the line shows the first session")
        tap("progress.day")
        tap("history.row")
        XCTAssertTrue(app.staticTexts["recap.title"].waitForExistence(timeout: 6))
        launch("progress", ["-empty"])
        tap("progress.first")
        XCTAssertTrue(app.buttons["New workout"].waitForExistence(timeout: 6))
    }

    func testPortionAndEdit() {
        launch("nutrition", ["-empty"])
        tap("nutrition.add")
        tap("food.oats")
        tap("portion.save")
        tap("meal.edit")
        tap("portion.save")
        XCTAssertTrue(app.buttons["nutrition.add"].waitForExistence(timeout: 5))
    }

    /// In the list of sets, the picture plays the movement and the rest of the row still folds.
    func testListPictureOpensTheFilm() {
        launch("session", ["-list"], language: "ar")
        tap("list.guide")
        XCTAssertTrue(app.buttons["exercise.close"].waitForExistence(timeout: 6))
        tap("exercise.close")
        XCTAssertTrue(app.buttons["exercise.close"].waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.buttons["session.finish"].exists)
    }

    func testFocusAndListStayInSync() {
        launch("session", ["-width", "320", "-rest"])
        tap("rest.skip")
        tap("focus.edit")
        tap("set.done")
        tap("focus.complete")
        tap("focus.undo")
        XCTAssertTrue(app.buttons["focus.complete"].waitForExistence(timeout: 4))
        tap("session.mode")
        XCTAssertTrue(app.buttons["focus.complete"].waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.buttons["session.mode"].exists)
        tap("session.mode")
        tap("session.finish")
        tap("Save and finish")
        tap("summary.done")
        XCTAssertTrue(app.buttons["home.history"].waitForExistence(timeout: 6))
    }
}
