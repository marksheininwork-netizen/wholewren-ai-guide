import XCTest

final class GuideUITests: XCTestCase {
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testOfflineLearningAndSavedPrompts() throws {
        let app = XCUIApplication()
        app.launch()
        let start = app.buttons["Start learning"]
        let resume = app.buttons["Continue learning"]
        XCTAssertTrue(start.waitForExistence(timeout: 70) || resume.exists)
        capture("01-Today")
        app.buttons["Practice"].tap()
        let example = app.buttons["Write"]
        XCTAssertTrue(example.waitForExistence(timeout: 20))
        example.tap()
        let save = app.buttons["Save to toolkit"]
        XCTAssertTrue(save.waitForExistence(timeout: 15))
        capture("02-Practice")
        save.tap()
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Draft a friendly email"].waitForExistence(timeout: 20))
        capture("03-Saved")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 70))
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Draft a friendly email"].waitForExistence(timeout: 20))
        app.buttons["Learn"].tap()
        XCTAssertTrue(app.staticTexts["Learn at your pace"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Meet your new tool")).firstMatch.exists)
        capture("04-Learn")
        app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Meet your new tool")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Meet your new tool"].waitForExistence(timeout: 20))
        capture("05-Lesson")
        app.buttons["Today"].tap()
        XCTAssertTrue(app.buttons["Start learning"].waitForExistence(timeout: 20) || app.buttons["Continue learning"].exists)
    }
}
