import Foundation
import simd

struct PlaceMapMetadata: Codable, Identifiable, Equatable {
	let id: UUID
	var name: String
	let createdAt: Date
	var updatedAt: Date
	var coverageScore: Float
	var notes: String?
	var worldMapFilename: String
	var version: Int
}

enum LocalizationState: String, Codable {
	case scanning
	case localized
	case uncertain
	case failed
}

struct LocalizationResult: Codable {
	let placeID: UUID
	let state: LocalizationState
	let poseConfidence: Float
	let positionMeters: SIMD3<Float>?
	let yawDegrees: Float?
	let message: String
}
