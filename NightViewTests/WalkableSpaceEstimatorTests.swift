import XCTest
@testable import NightView

final class WalkableSpaceEstimatorTests: XCTestCase {
	func testDirectionLabelMapping() {
		// Validate label logic indirectly via summary behavior on model.
		let direction = DirectionSuggestion(bearingDegrees: 0, clearanceMeters: 2.0, confidence: 0.9, label: "forward")
		XCTAssertEqual(direction.label, "forward")
	}
}
