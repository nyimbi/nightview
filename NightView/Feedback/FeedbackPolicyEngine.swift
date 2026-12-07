import Foundation

struct FeedbackEvent: Equatable {
	let priority: Int
	let message: String
	let isUrgent: Bool
	let haptic: HapticKind?
}

enum HapticKind: Equatable {
	case near
	case urgent
}

final class FeedbackPolicyEngine {
	private var lastSpokenMessage: String = ""
	private var lastSpokenAt: TimeInterval = 0
	private var lastHapticAt: TimeInterval = 0
	private var lastClearAt: TimeInterval = 0

	func evaluate(scene: SceneModel, now: TimeInterval = Date().timeIntervalSince1970) -> [FeedbackEvent] {
		var events: [FeedbackEvent] = []

		if scene.warning == .cameraOccluded {
			if now - lastSpokenAt > 5 {
				lastSpokenAt = now
				lastSpokenMessage = "Camera occluded"
				events.append(FeedbackEvent(priority: 90, message: "Camera may be covered.", isUrgent: false, haptic: nil))
			}
			return events
		}

		guard scene.isReliable else {
			if now - lastSpokenAt > 5 {
				lastSpokenAt = now
				lastSpokenMessage = "Depth unclear"
				events.append(FeedbackEvent(priority: 20, message: "Depth unclear. Move phone slowly.", isUrgent: false, haptic: nil))
			}
			return events
		}

		if let acoustic = scene.acousticHazard, !acoustic.isEmpty {
			let message = "Acoustic hazard: \(acoustic) behind or nearby."
			if now - lastSpokenAt >= Defaults.speechCooldownSeconds || lastSpokenMessage != message {
				lastSpokenAt = now
				lastSpokenMessage = message
				events.append(FeedbackEvent(priority: 85, message: message, isUrgent: false, haptic: .near))
			}
			return events
		}

		if let hazard = scene.predictedHazards.first {
			let message = "\(hazard) approaching."
			if now - lastSpokenAt >= Defaults.speechCooldownSeconds || lastSpokenMessage != message {
				lastSpokenAt = now
				lastSpokenMessage = message
				events.append(FeedbackEvent(priority: 80, message: message, isUrgent: false, haptic: .near))
			}
			return events
		}

		if let vertical = scene.verticalState, ["stairsDown","possibleDropoff","stairsUp","elevator"].contains(vertical) {
			let message: String
			switch vertical {
			case "possibleDropoff": message = "Possible drop off. Stop and check."
			case "stairsDown": message = "Descending steps detected."
			case "stairsUp": message = "Ascending steps detected."
			case "elevator": message = "Elevator motion detected."
			default: message = "Vertical change detected."
			}
			if now - lastSpokenAt >= Defaults.speechCooldownSeconds || lastSpokenMessage != message {
				lastSpokenAt = now
				lastSpokenMessage = message
				events.append(FeedbackEvent(priority: 75, message: message, isUrgent: vertical == "possibleDropoff", haptic: vertical == "possibleDropoff" ? .urgent : .near))
			}
			return events
		}

		if let nearest = scene.overallNearestMeters, nearest < Defaults.urgentDistanceMeters {
			let zone = scene.zones.min(by: { ($0.nearestMeters ?? 99) < ($1.nearestMeters ?? 99) })?.zone.rawValue ?? "center"
			let message = "Very close, \(zone)."
			if now - lastSpokenAt >= Defaults.urgentSpeechCooldownSeconds || lastSpokenMessage != message {
				lastSpokenAt = now
				lastSpokenMessage = message
				events.append(FeedbackEvent(priority: 100, message: message, isUrgent: true, haptic: .urgent))
			} else if now - lastHapticAt >= 1.0 / Defaults.hapticUrgentHz {
				events.append(FeedbackEvent(priority: 100, message: "", isUrgent: true, haptic: .urgent))
			}
			lastHapticAt = now
			return events
		}

		if let nearest = scene.overallNearestMeters, nearest < Defaults.alertDistanceMeters {
			let zone = scene.zones.min(by: { ($0.nearestMeters ?? 99) < ($1.nearestMeters ?? 99) })?.zone ?? .center
			let proximity = !scene.isMetricDepth ? (nearest < Defaults.urgentDistanceMeters ? "very near" : "near") : String(format: "%.1f meters", nearest)
			let message = scene.isMetricDepth ? "\(zone.rawValue.capitalized) \(proximity)." : "Object \(proximity) \(zone.rawValue)."
			if now - lastSpokenAt >= Defaults.speechCooldownSeconds || lastSpokenMessage != message {
				lastSpokenAt = now
				lastSpokenMessage = message
				events.append(FeedbackEvent(priority: 70, message: message, isUrgent: false, haptic: .near))
				lastHapticAt = now
			}
			return events
		}

		if now - lastClearAt > 4 {
			lastClearAt = now
		}
		return events
	}

	func summary(for scene: SceneModel) -> String {
		guard scene.isReliable else { return "Depth unclear. Move phone slowly." }
		if let warning = scene.warning, warning == .noClearPath {
			return "No clear path ahead."
		}
		let parts = scene.zones.map { zone -> String in
			if let meters = zone.nearestMeters {
				if scene.isMetricDepth {
					return "\(zone.zone.rawValue.capitalized) \(String(format: "%.1f", meters)) meters"
				}
				let label = meters < Defaults.urgentDistanceMeters ? "very near" : (meters < Defaults.alertDistanceMeters ? "near" : "far")
				return "\(zone.zone.rawValue.capitalized) \(label)"
			}
			return "\(zone.zone.rawValue.capitalized) clear"
		}
		if let direction = scene.suggestedDirection {
			return parts.joined(separator: ". ") + ". Path \(direction.label)."
		}
		return parts.joined(separator: ". ") + "."
	}
}
