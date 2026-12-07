import Foundation
import CoreMotion

enum VerticalMotionState: String, Codable {
	case level
	case stairsUp
	case stairsDown
	case elevator
	case possibleDropoff
}

final class VerticalMotionEstimator {
	private var altitudeHistory: [(t: TimeInterval, z: Double)] = []
	private let windowSeconds: TimeInterval = 3.0
	private var lastActionableState: VerticalMotionState = .level
	private var lastActionableAt: TimeInterval = 0

	func ingest(relativeAltitudeMeters: Double, verticalAcceleration: Double = 0, now: TimeInterval = Date().timeIntervalSince1970) -> SensorEvidence {
		altitudeHistory.append((now, relativeAltitudeMeters))
		altitudeHistory.removeAll { now - $0.t > windowSeconds }
		let first = altitudeHistory.first?.z ?? relativeAltitudeMeters
		let last = altitudeHistory.last?.z ?? relativeAltitudeMeters
		let delta = last - first
		let duration = max(0.1, (altitudeHistory.last?.t ?? now) - (altitudeHistory.first?.t ?? now))
		let rate = delta / duration
		let state = Self.classify(delta: delta, rateMetersPerSecond: rate, verticalAcceleration: verticalAcceleration)
		let confidence = min(1.0, Float(abs(delta) / 0.8))

		// Hysteresis: require sustained actionable state for 1s before surfacing.
		if state != .level {
			if lastActionableState == state {
				// keep
			} else {
				lastActionableState = state
				lastActionableAt = now
			}
		} else {
			lastActionableState = .level
		}
		let sustained = state == .level || (now - lastActionableAt >= 1.0)
		let actionable = sustained && state != .level

		return SensorEvidence(source: .barometer, kind: .verticalMotion, label: state.rawValue, confidence: max(0.35, confidence), timestamp: now, bearingDegrees: nil, distanceMeters: nil, isActionable: actionable)
	}

	static func classify(delta: Double, rateMetersPerSecond: Double = 0, verticalAcceleration: Double) -> VerticalMotionState {
		if delta <= -1.0 && (verticalAcceleration < -0.2 || rateMetersPerSecond < -0.4) { return .possibleDropoff }
		if delta <= -0.6 { return .stairsDown }
		if delta >= 0.6 { return .stairsUp }
		if abs(delta) >= 1.5 && abs(rateMetersPerSecond) > 0.5 { return .elevator }
		return .level
	}
}
