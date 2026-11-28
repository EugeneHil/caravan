import XCTest

/// Walks the whole demo journey like a user would: feed → item detail →
/// "Reveal phone" sheet, attaching a screenshot at every step.
final class CaravanUITests: XCTestCase {
    @MainActor
    func testFullDemoJourney() throws {
        let app = XCUIApplication()
        app.launch()

        let firstCardTitle = app.staticTexts["iPhone 13, 128 GB"]
        XCTAssertTrue(firstCardTitle.waitForExistence(timeout: 15), "feed did not load")

        firstCardTitle.tap()

        let revealButton = app.buttons["Reveal phone"]
        XCTAssertTrue(revealButton.waitForExistence(timeout: 15), "item screen did not load")
        attachScreenshot(named: "2-item-detail")
        sleep(1)

        revealButton.tap()

        let sheetTitle = app.staticTexts["Seller phone"]
        XCTAssertTrue(sheetTitle.waitForExistence(timeout: 15), "sheet did not appear")
        XCTAssertTrue(app.buttons["Call seller"].exists, "call button missing")
        attachScreenshot(named: "3-reveal-phone-sheet")
        sleep(2)
    }

    @MainActor
    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
