import Foundation
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

final class WatchConnectivityService: NSObject {
	var isSupported: Bool {
		#if canImport(WatchConnectivity)
		return WCSession.isSupported()
		#else
		return false
		#endif
	}

	func activate() {
		#if canImport(WatchConnectivity)
		guard WCSession.isSupported() else { return }
		let session = WCSession.default
		session.delegate = self
		session.activate()
		#endif
	}

	func sendHapticCue(direction: String, urgency: String) {
		#if canImport(WatchConnectivity)
		guard WCSession.default.isReachable else { return }
		WCSession.default.sendMessage(["type": "haptic", "direction": direction, "urgency": urgency], replyHandler: nil)
		#endif
	}
}

#if canImport(WatchConnectivity)
extension WatchConnectivityService: WCSessionDelegate {
	func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
	func sessionDidBecomeInactive(_ session: WCSession) {}
	func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}
#endif
