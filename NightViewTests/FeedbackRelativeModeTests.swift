import XCTest
@testable import NightView

final class FeedbackRelativeModeTests: XCTestCase {
	func testNonMetricModeUsesRelativeLanguage() {
		let engine = FeedbackPolicyEngine()
		let scene = SceneModel(timestamp: 0, overallNearestMeters: 0.8, centerNearestMeters: 0.8, zones: [
			ZoneDistance(zone: .left, nearestMeters: nil, confidence: 0.2, traversability: .unknown),
			ZoneDistance(zone: .center, nearestMeters: 0.8, confidence: 0.9, traversability: .blocked),
			ZoneDistance(zone: .right, nearestMeters: nil, confidence: 0.2, traversability: .unknown)
		], suggestedDirection: nil, walkableConfidence: 0.8, isReliable: true, warning: .tooClose, predictedHazards: [], lidarDegraded: false, verticalState: nil, acousticHazard: nil, isMetricDepth: false)
		let events = engine.evaluate(scene: scene, now: 1)
		XCTAssertTrue(events.contains(where: { $0.message.lowercased().contains("very close") || $0.message.lowercased().contains("near") }))
		XCTAssertFalse(events.contains(where: { $0.message.contains("meters") }))
	}
}
