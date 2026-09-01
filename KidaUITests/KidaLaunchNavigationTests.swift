import XCTest

final class KidaLaunchNavigationTests: XCTestCase {
    @MainActor
    func testGivenFreshLaunchWhenOnboardingCompletesThenMainTabsNavigate() throws {
        let app = launch()

        let getStarted = app.buttons["onboarding.getStarted"]
        XCTAssertTrue(getStarted.waitForExistence(timeout: 5))
        getStarted.tap()

        let collectionTab = app.tabBars.buttons["Collection"]
        let scanTab = app.tabBars.buttons["Scan"]
        XCTAssertTrue(collectionTab.waitForExistence(timeout: 3))
        XCTAssertTrue(scanTab.exists)
        XCTAssertTrue(app.descendants(matching: .any)["collection.root"].exists)

        scanTab.tap()
        XCTAssertTrue(scanTab.isSelected)
        XCTAssertTrue(app.descendants(matching: .any)["scan.readyOverlay"].waitForExistence(timeout: 3))

        collectionTab.tap()
        XCTAssertTrue(collectionTab.isSelected)
    }

    @MainActor
    func testGivenPlacedSmokeStateThenScanControlsAndConfirmationsAreAddressable() throws {
        let app = launch(extraArguments: ["-kida-ui-smoke-placed"])
        XCTAssertTrue(app.buttons["onboarding.getStarted"].waitForExistence(timeout: 5))
        app.buttons["onboarding.getStarted"].tap()
        XCTAssertTrue(app.tabBars.buttons["Scan"].waitForExistence(timeout: 3))
        app.tabBars.buttons["Scan"].tap()

        XCTAssertTrue(app.textFields["scan.messageField"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["scan.messageAction"].exists)

        let close = app.buttons["scan.close"]
        XCTAssertTrue(close.exists)
        close.tap()
        let cancelClose = app.buttons["scan.closeConfirmation.cancel"]
        XCTAssertTrue(cancelClose.waitForExistence(timeout: 2))
        cancelClose.tap()

        let save = app.buttons["scan.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 2))
        save.tap()
        let notNow = app.buttons["scan.saveConfirmation.notNow"]
        XCTAssertTrue(notNow.waitForExistence(timeout: 2))
        notNow.tap()
    }

    @MainActor
    private func launch(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-kida-ui-smoke-test"] + extraArguments
        app.launch()
        return app
    }
}
