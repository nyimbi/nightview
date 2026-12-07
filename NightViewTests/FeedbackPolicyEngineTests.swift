import XCTest
@testable import NightView

final class FeedbackPolicyEngineTests: XCTestCase {
	func testLowConfidenceSuppressesObstacleClaims() {
		let engine = FeedbackPolicyEngine()
		let scene = SceneModel(timestamp: 0, overallNearestMeters: 0.5, centerNearestMeters: 0.5, zones: [
			ZoneDistance(zone: .left, nearestMeters: nil, confidence: 0, traversability: .unknown),
			ZoneDistance(zone: .center, nearestMeters: 0.5, confidence: 0.1, traversability: .blocked),
			ZoneDistance(zone: .right, nearestMeters: nil, confidence: 0, traversability: .unknown)
		], suggestedDirection: nil, walkableConfidence: 0.1, isReliable: false, warning: .lowConfidence, predictedHazards: [], lidarDegraded: false, verticalState: nil, acousticHazard: nil, isMetricDepth: true)
		let events = engine.evaluate(scene: scene, now: 100)
		XCTAssertEqual(events.count, 1)
		XCTAssertEqual(events.first?.message, "Depth unclear. Move phone slowly.")
	}

	func testUrgentObstaclePreempts() {
		let engine = FeedbackPolicyEngine()
		let scene = SceneModel(timestamp: 0, overallNearestMeters: 0.4, centerNearestMeters: 0.4, zones: [
			ZoneDistance(zone: .left, nearestMeters: 2.0, confidence: 1, traversability: .walkable),
			ZoneDistance(zone: .center, nearestMeters: 0.4, confidence: 1, traversability: .blocked),
			ZoneDistance(zone: .right, nearestMeters: 2.0, confidence: 1, traversability: .walkable)
		], suggestedDirection: nil, walkableConfidence: 0.8, isReliable: true, warning: .tooClose, predictedHazards: [], lidarDegraded: false, verticalState: nil, acousticHazard: nil, isMetricDepth: true)
		let events = engine.evaluate(scene: scene, now: 100)
		XCTAssertEqual(events.first?.isUrgent, true)
		XCTAssertEqual(events.first?.haptic, .urgent)
	}
}
