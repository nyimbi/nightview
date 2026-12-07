import Foundation
import CoreHaptics
import UIKit

final class HapticService {
	private var engine: CHHapticEngine?
	private var supportsHaptics = false

	func start() {
		supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
		guard supportsHaptics else { return }
		do {
			engine = try CHHapticEngine()
			engine?.resetHandler = { [weak self] in try? self?.engine?.start() }
			engine?.stoppedHandler = { _ in }
			try engine?.start()
		} catch {
			supportsHaptics = false
		}
	}

	func stop() {
		try? engine?.stop()
		engine = nil
	}

	func play(_ kind: HapticKind) {
		guard supportsHaptics, let engine else {
			let generator = UIImpactFeedbackGenerator(style: kind == .urgent ? .heavy : .light)
			generator.impactOccurred()
			return
		}
		let intensity: Float = kind == .urgent ? 1.0 : 0.4
		let sharpness: Float = kind == .urgent ? 0.9 : 0.4
		let event = CHHapticEvent(eventType: .hapticTransient, parameters: [
			CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
			CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
		], relativeTime: 0)
		do {
			let pattern = try CHHapticPattern(events: [event], parameters: [])
			let player = try engine.makePlayer(with: pattern)
			try player.start(atTime: 0)
		} catch {
			// ignore
		}
	}
}
