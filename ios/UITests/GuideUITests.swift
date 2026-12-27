import XCTest

final class GuideUITests: XCTestCase {
    func testOfflineLearningAndSavedPrompts() throws {
        let app = XCUIApplication()
        app.launch()
        let start = app.buttons["Start learning"]
        let resume = app.buttons["Continue learning"]
        XCTAssertTrue(start.waitForExistence(timeout: 70) || resume.exists)
        app.buttons["Practice"].tap()
        let example = app.buttons["Write"]
        XCTAssertTrue(example.waitForExistence(timeout: 20))
        example.tap()
        let save = app.buttons["Save to toolkit"]
        XCTAssertTrue(save.waitForExistence(timeout: 15))
        save.tap()
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Draft a friendly email"].waitForExistence(timeout: 20))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 70))
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Draft a friendly email"].waitForExistence(timeout: 20))
        app.buttons["Learn"].tap()
        XCTAssertTrue(app.staticTexts["Learn at your pace"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Meet your new tool")).firstMatch.exists)
        app.buttons["Today"].tap()
        XCTAssertTrue(app.buttons["Start learning"].waitForExistence(timeout: 20) || app.buttons["Continue learning"].exists)
    }
}
