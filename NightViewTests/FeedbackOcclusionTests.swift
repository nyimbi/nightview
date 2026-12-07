import XCTest
@testable import NightView

final class FeedbackOcclusionTests: XCTestCase {
	func testCameraOccludedWarningProducesMessage() {
		let engine = FeedbackPolicyEngine()
		let scene = SceneModel(timestamp: 0, overallNearestMeters: nil, centerNearestMeters: nil, zones: [
			ZoneDistance(zone: .left, nearestMeters: nil, confidence: 0, traversability: .unknown),
			ZoneDistance(zone: .center, nearestMeters: nil, confidence: 0, traversability: .unknown),
			ZoneDistance(zone: .right, nearestMeters: nil, confidence: 0, traversability: .unknown)
		], suggestedDirection: nil, walkableConfidence: 0, isReliable: false, warning: .cameraOccluded, predictedHazards: [], lidarDegraded: false, verticalState: nil, acousticHazard: nil, isMetricDepth: true)
		let events = engine.evaluate(scene: scene, now: 10)
		XCTAssertEqual(events.first?.message, "Camera may be covered.")
	}
}
