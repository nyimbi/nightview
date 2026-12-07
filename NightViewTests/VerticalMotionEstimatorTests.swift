import XCTest
@testable import NightView

final class VerticalMotionEstimatorTests: XCTestCase {
	func testClassifiesStairsAndDropoff() {
		XCTAssertEqual(VerticalMotionEstimator.classify(delta: -0.8, verticalAcceleration: 0), .stairsDown)
		XCTAssertEqual(VerticalMotionEstimator.classify(delta: 0.8, verticalAcceleration: 0), .stairsUp)
		XCTAssertEqual(VerticalMotionEstimator.classify(delta: -1.2, verticalAcceleration: -0.4), .possibleDropoff)
		XCTAssertEqual(VerticalMotionEstimator.classify(delta: 0.1, verticalAcceleration: 0), .level)
	}
}
