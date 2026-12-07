import Foundation
import CoreMotion

final class HeadphoneMotionService {
	private let manager = CMHeadphoneMotionManager()
	private(set) var yawDegrees: Float = 0

	func start() {
		guard manager.isDeviceMotionAvailable else { return }
		manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
			guard let yaw = motion?.attitude.yaw else { return }
			self?.yawDegrees = Float(yaw * 180 / .pi)
		}
	}

	func stop() {
		manager.stopDeviceMotionUpdates()
	}
}
