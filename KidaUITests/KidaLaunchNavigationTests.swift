import XCTest


final class KidaLaunchNavigationTests: XCTestCase {
    @MainActor
    func testGivenFreshLaunchWhenOnboardingCompletesThenMainTabsNavigate() throws {
        let app = XCUIApplication()
        app.launchArguments.append("-kida-ui-smoke-test")
        app.launch()

        let getStarted = app.buttons["Get Started"]
        XCTAssertTrue(getStarted.waitForExistence(timeout: 5))
        getStarted.tap()

        let collectionTab = app.tabBars.buttons["Collection"]
        let scanTab = app.tabBars.buttons["Scan"]
        XCTAssertTrue(collectionTab.waitForExistence(timeout: 3))
        XCTAssertTrue(scanTab.exists)

        scanTab.tap()
        XCTAssertTrue(scanTab.isSelected)
        collectionTab.tap()
        XCTAssertTrue(collectionTab.isSelected)
    }
}
