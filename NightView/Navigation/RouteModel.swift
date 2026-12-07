import Foundation

struct RouteStepCue: Codable, Identifiable {
	let id: UUID
	let instruction: String
	let distanceMeters: Double
	let isTurn: Bool
}

struct RouteState: Codable {
	let destinationName: String
	let nextCue: RouteStepCue?
	let remainingMeters: Double
	let locationAccuracyMeters: Double
	let isLocationReliable: Bool
}
