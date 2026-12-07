import Foundation

final class WatchHapticsService {
	private let connectivity = WatchConnectivityService()

	func start() { connectivity.activate() }

	func send(direction: String, urgent: Bool) {
		connectivity.sendHapticCue(direction: direction, urgency: urgent ? "urgent" : "normal")
	}
}
