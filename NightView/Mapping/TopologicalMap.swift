import Foundation
import simd

struct WaypointNode: Codable, Identifiable, Equatable {
	let id: UUID
	var name: String
	var x: Float
	var y: Float
	var z: Float
	var radiusMeters: Float
	var accessibilityTags: [String]
}

enum TraversabilityClass: String, Codable {
	case smooth
	case carpet
	case gravel
	case incline
	case threshold
	case unknown
}

struct WaypointEdge: Codable, Identifiable, Equatable {
	let id: UUID
	var from: UUID
	var to: UUID
	var traversable: Bool
	var clearanceScore: Float
	var traversabilityClass: TraversabilityClass
	var lastVerifiedAt: Date
}

struct TopologicalMap: Codable, Equatable {
	var nodes: [WaypointNode]
	var edges: [WaypointEdge]
}
