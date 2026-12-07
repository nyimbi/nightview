import XCTest
@testable import NightView

final class ObstacleAnalyzerTests: XCTestCase {
	func testFeedbackSummaryForNoData() {
		let engine = FeedbackPolicyEngine()
		let scene = SceneModel(timestamp: 0, overallNearestMeters: nil, centerNearestMeters: nil, zones: [
			ZoneDistance(zone: .left, nearestMeters: nil, confidence: 0, traversability: .unknown),
			ZoneDistance(zone: .center, nearestMeters: nil, confidence: 0, traversability: .unknown),
			ZoneDistance(zone: .right, nearestMeters: nil, confidence: 0, traversability: .unknown)
		], suggestedDirection: nil, walkableConfidence: 0, isReliable: false, warning: .lowConfidence, predictedHazards: [], lidarDegraded: false, verticalState: nil, acousticHazard: nil, isMetricDepth: true)
		XCTAssertEqual(engine.summary(for: scene), "Depth unclear. Move phone slowly.")
	}
}
