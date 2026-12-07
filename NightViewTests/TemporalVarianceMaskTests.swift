import XCTest
@testable import NightView

final class TemporalVarianceMaskTests: XCTestCase {
	func testMarksUnstablePixelsAfterFiveFrames() {
		let mask = TemporalVarianceMask(maxFrames: 5)
		var result: [Bool] = []
		for i in 0..<5 {
			let value: Float = i % 2 == 0 ? 1.0 : 2.0
			result = mask.updateAndMask(values: [value, 1.0])
		}
		XCTAssertEqual(result.count, 2)
		XCTAssertTrue(result[0])
		XCTAssertFalse(result[1])
	}
}
