import Foundation

final class SpatialAudioService {
	private let toneService = ToneService()
	private let phaseEngine = PhaseAudioEngine()

	func start(preferPhase: Bool) {
		if preferPhase, phaseEngine.isAvailable() {
			phaseEngine.start()
		} else {
			toneService.start()
		}
	}

	func stop() {
		phaseEngine.stop()
		toneService.stop()
	}

	func update(distanceMeters: Float, bearingDegrees: Float) {
		if phaseEngine.isRunning {
			phaseEngine.update(distanceMeters: distanceMeters, bearingDegrees: bearingDegrees)
		} else {
			let pan = max(-1, min(1, bearingDegrees / 45))
			toneService.playTone(distanceMeters: distanceMeters, pan: pan)
		}
	}
}
