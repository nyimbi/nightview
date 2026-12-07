import Foundation

struct PredictedHazard {
	let label: String
	let predictedDistanceMeters: Float
	let horizonSeconds: Float
	let confidence: Float
}

final class MotionPredictor {
	func predict(track: TrackedHazard) -> PredictedHazard {
		let horizon: Float
		switch track.label {
		case "bicycle", "scooter":
			horizon = 1.0
		case "car", "motorcycle", "bus", "truck":
			horizon = 1.2
		default:
			horizon = 0.5
		}
		let predicted = max(0.2, track.distanceMeters - track.velocityMetersPerSecond * horizon)
		return PredictedHazard(label: track.label, predictedDistanceMeters: predicted, horizonSeconds: horizon, confidence: track.confidence)
	}
}
