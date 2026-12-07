import XCTest
@testable import NightView

final class SensorFusionBusTests: XCTestCase {
	func testPublishesAndReturnsActionableHazards() {
		let bus = SensorFusionBus()
		bus.publish(SensorEvidence(source: .acoustic, kind: .hazard, label: "siren", confidence: 0.9))
		bus.publish(SensorEvidence(source: .barometer, kind: .verticalMotion, label: "stairsDown", confidence: 0.8, isActionable: true))
		let hazards = bus.actionableHazards()
		XCTAssertEqual(hazards.count, 1)
		XCTAssertEqual(hazards.first?.label, "siren")
		XCTAssertEqual(bus.verticalMotion()?.label, "stairsDown")
	}
}
