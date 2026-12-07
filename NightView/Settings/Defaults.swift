import Foundation

enum Defaults {
	static let alertDistanceMeters: Float = 1.5
	static let urgentDistanceMeters: Float = 0.6
	static let minValidDistanceMeters: Float = 0.2
	static let maxValidDistanceMeters: Float = 5.0
	static let confidenceThreshold: Float = 0.5
	static let speechCooldownSeconds: TimeInterval = 2.0
	static let urgentSpeechCooldownSeconds: TimeInterval = 1.5
	static let hapticNearHz: Double = 2.0
	static let hapticUrgentHz: Double = 6.0
	static let walkableMinConfidence: Float = 0.6
	static let directionHysteresis: Float = 0.15
	static let depthFadeOutMeters: Float = 4.5
	static let maxPredictionHorizonSeconds: TimeInterval = 1.2
}