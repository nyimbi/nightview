import XCTest
@testable import NightView

final class IndoorRoutePlannerTests: XCTestCase {
	func testShortestPath() {
		let a = UUID(); let b = UUID(); let c = UUID()
		let map = TopologicalMap(nodes: [
			WaypointNode(id: a, name: "A", x: 0, y: 0, z: 0, radiusMeters: 0.5, accessibilityTags: []),
			WaypointNode(id: b, name: "B", x: 1, y: 0, z: 0, radiusMeters: 0.5, accessibilityTags: []),
			WaypointNode(id: c, name: "C", x: 2, y: 0, z: 0, radiusMeters: 0.5, accessibilityTags: [])
		], edges: [
			WaypointEdge(id: UUID(), from: a, to: b, traversable: true, clearanceScore: 1, traversabilityClass: .smooth, lastVerifiedAt: Date()),
			WaypointEdge(id: UUID(), from: b, to: c, traversable: true, clearanceScore: 1, traversabilityClass: .smooth, lastVerifiedAt: Date())
		])
		let path = IndoorRoutePlanner().shortestPath(from: a, to: c, map: map)
		XCTAssertEqual(path, [a, b, c])
	}
}
