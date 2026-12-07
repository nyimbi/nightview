import XCTest
@testable import NightView

final class RouteGuidanceEngineTests: XCTestCase {
	func testNextCueReportsUnreliableLocation() {
		let engine = RouteGuidanceEngine()
		let state = engine.nextCue(locationAccuracyMeters: 50)
		XCTAssertFalse(state.isLocationReliable)
	}
}
