import Foundation

enum ZoneID: String, CaseIterable, Codable {
	case left
	case center
	case right
}

enum Traversability: String, Codable {
	case walkable
	case blocked
	case uncertain
	case unknown
}

enum SceneWarning: String, Codable {
	case lowConfidence
	case tooClose
	case noClearPath
	case possibleDropOff
	case invalidDepth
	case cameraOccluded
}

struct ZoneDistance: Codable {
	let zone: ZoneID
	let nearestMeters: Float?
	let confidence: Float
	let traversability: Traversability
}

struct DirectionSuggestion: Codable {
	let bearingDegrees: Float
	let clearanceMeters: Float
	let confidence: Float
	let label: String
}

struct SceneModel: Codable {
	let timestamp: TimeInterval
	let overallNearestMeters: Float?
	let centerNearestMeters: Float?
	let zones: [ZoneDistance]
	let suggestedDirection: DirectionSuggestion?
	let walkableConfidence: Float
	let isReliable: Bool
	let warning: SceneWarning?
	let predictedHazards: [String]
	let lidarDegraded: Bool
	let verticalState: String?
	let acousticHazard: String?
	let isMetricDepth: Bool
}
