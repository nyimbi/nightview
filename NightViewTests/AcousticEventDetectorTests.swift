import XCTest
@testable import NightView

final class AcousticEventDetectorTests: XCTestCase {
	func testMapsKnownHazardLabels() {
		let siren = AcousticEventDetector.map(label: "siren", confidence: 0.9)
		XCTAssertEqual(siren?.label, "siren")
		XCTAssertEqual(siren?.source, .acoustic)
		let horn = AcousticEventDetector.map(label: "car_horn", confidence: 0.8)
		XCTAssertEqual(horn?.label, "vehicle")
		let low = AcousticEventDetector.map(label: "siren", confidence: 0.2)
		XCTAssertNil(low)
	}
}
