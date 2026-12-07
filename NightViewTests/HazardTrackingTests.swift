import XCTest
@testable import NightView

final class HazardTrackingTests: XCTestCase {
	func testMotionPredictorUsesClassHorizon() {
		let predictor = MotionPredictor()
		let pedestrian = TrackedHazard(id: UUID(), label: "person", bearingDegrees: 0, distanceMeters: 3.0, velocityMetersPerSecond: 1.0, lastSeen: 0, confidence: 0.9)
		let bike = TrackedHazard(id: UUID(), label: "bicycle", bearingDegrees: 0, distanceMeters: 6.0, velocityMetersPerSecond: 2.0, lastSeen: 0, confidence: 0.9)
		let p = predictor.predict(track: pedestrian)
		let b = predictor.predict(track: bike)
		XCTAssertEqual(p.horizonSeconds, 0.5)
		XCTAssertEqual(b.horizonSeconds, 1.0)
		XCTAssertLessThan(b.predictedDistanceMeters, bike.distanceMeters)
	}
}
