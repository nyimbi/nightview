import XCTest

final class NightViewUITests: XCTestCase {
	func testLaunch() throws {
		let app = XCUIApplication()
		app.launch()
		XCTAssertTrue(app.tabBars.buttons["Awareness"].exists || app.staticTexts["Awareness"].exists)
	}
}
