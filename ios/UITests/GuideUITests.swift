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
        let academy = app.buttons["Academy"]; XCTAssertTrue(academy.waitForExistence(timeout: 70)); academy.tap()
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
        // On iPad the fixed navigation can obscure a below-fold action. Scroll the actual web view until the button is visible.
        for _ in 0..<4 {
            if save.isHittable { break }
            app.webViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(save.isHittable, "Save to toolkit must be reachable by scrolling")
        save.tap()
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Draft a friendly email"].waitForExistence(timeout: 20))
        capture("03-Saved")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Academy"].waitForExistence(timeout: 70)); app.buttons["Academy"].tap()
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 20))
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["Draft a friendly email"].waitForExistence(timeout: 20))
        app.buttons["Learn"].tap()
        XCTAssertTrue(app.staticTexts["Learn at your pace"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Meet your new tool")).firstMatch.exists)
        capture("04-Learn")
        app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Meet your new tool")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Meet your new tool"].waitForExistence(timeout: 20))
        capture("05-Lesson")
        app.buttons["Academy"].tap()
        XCTAssertTrue(app.buttons["Start learning"].waitForExistence(timeout: 20) || app.buttons["Continue learning"].exists)
    }

    func testLocalReminderAndShare() throws {
        let app = XCUIApplication()
        app.launch()
        let menu = app.buttons["Study and sharing options"]
        XCTAssertTrue(menu.waitForExistence(timeout: 70))
        menu.tap()
        let schedule = app.buttons["Set daily study reminder at 6 PM"]
        XCTAssertTrue(schedule.waitForExistence(timeout: 10))
        schedule.tap()
        let confirm = app.buttons["Remind me daily at 6 PM"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        confirm.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 5) {
            allow.tap()
        }
        let ok = app.alerts["Study reminder"].buttons["OK"]
        XCTAssertTrue(ok.waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Daily reminder set for 6 PM on this device."].exists)
        ok.tap()
        menu.tap()
        app.buttons["Remove study reminder"].tap()
        XCTAssertTrue(app.staticTexts["Study reminder removed."].waitForExistence(timeout: 10))
        app.alerts["Study reminder"].buttons["OK"].tap()
        menu.tap()
        app.buttons["Share Wholewren link"].tap()
        let close = app.buttons["Close"]
        XCTAssertTrue(close.waitForExistence(timeout: 15))
        capture("06-Share")
        close.tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
    }

    func testAccessibilityAudit() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["Academy"].waitForExistence(timeout: 70)); app.buttons["Academy"].tap()
        if #available(iOS 17.0, *) {
            for name in ["Overview","Learn","Practice","Saved"] {
                app.buttons[name].tap()
                capture("Accessibility-\(name)")
                if name == "Learn" {
                    XCTAssertTrue(app.staticTexts["Learn at your pace"].waitForExistence(timeout: 15))
                    XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Meet your new tool")).firstMatch.exists)
                }
                try app.performAccessibilityAudit(for: [.elementDetection, .sufficientElementDescription, .hitRegion, .contrast, .textClipped]) { issue in
                    print("ACCESSIBILITY_AUDIT_FINDING \(issue.auditType) \(issue.compactDescription) | \(issue.detailedDescription) | \(issue.element?.debugDescription ?? "no element")")
                    // Static labels and read-only progress indicators are not touch controls.
                    if issue.auditType == .hitRegion, let element = issue.element {
                        if element.elementType == .staticText { return true }
                        if element.elementType == .other && element.label == "Lessons completed" { return true }
                    }
                    return false
                }
            }
        } else {
            throw XCTSkip("Audits require iOS 17 or later")
        }
    }

    func testExpandedWorkspace() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Build something better."].waitForExistence(timeout: 60))
        capture("Wholewren-Home")
        app.buttons["Studio"].tap()
        XCTAssertTrue(app.staticTexts["Make ideas tangible."].waitForExistence(timeout: 15))
        capture("Wholewren-Studio")
        let planner = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Website project planner")).firstMatch
        XCTAssertTrue(planner.waitForExistence(timeout: 10))
        planner.tap()
        XCTAssertTrue(app.staticTexts["Website project planner"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Save plan"].exists)
        capture("Wholewren-WebsitePlanner")
        app.buttons["Portal"].tap()
        XCTAssertTrue(app.buttons["Try sample workspace"].waitForExistence(timeout: 15))
        capture("Wholewren-Portal")
        app.buttons["Try sample workspace"].tap()
        XCTAssertTrue(app.staticTexts["Harbor Studio website"].waitForExistence(timeout: 10))
        capture("Wholewren-PortalSample")
        app.buttons["Account"].tap()
        XCTAssertTrue(app.buttons["Manage client account"].waitForExistence(timeout: 10))
        capture("Wholewren-Account")
    }

}
