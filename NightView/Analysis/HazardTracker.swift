import Foundation

struct TrackedHazard: Identifiable {
	let id: UUID
	let label: String
	var bearingDegrees: Float
	var distanceMeters: Float
	var velocityMetersPerSecond: Float
	var lastSeen: TimeInterval
	var confidence: Float
}

final class HazardTracker {
	private var tracks: [UUID: TrackedHazard] = [:]

	func update(detections: [DetectedObject], timestamp: TimeInterval) -> [TrackedHazard] {
		var updated: [UUID: TrackedHazard] = [:]
		for detection in detections {
			let bearing: Float = detection.zone == "left" ? -20 : (detection.zone == "right" ? 20 : 0)
			let distance = detection.distanceMeters ?? 3.0
			let existing = tracks.values.first { $0.label == detection.label && abs($0.bearingDegrees - bearing) < 15 }
			if var track = existing {
				let dt = max(timestamp - track.lastSeen, 0.016)
				track.velocityMetersPerSecond = (track.distanceMeters - distance) / Float(dt)
				track.bearingDegrees = bearing
				track.distanceMeters = distance
				track.lastSeen = timestamp
				track.confidence = detection.confidence
				updated[track.id] = track
			} else {
				let track = TrackedHazard(id: UUID(), label: detection.label, bearingDegrees: bearing, distanceMeters: distance, velocityMetersPerSecond: 0, lastSeen: timestamp, confidence: detection.confidence)
				updated[track.id] = track
			}
		}
		tracks = updated.filter { timestamp - $0.value.lastSeen <= 1.0 }
		return Array(tracks.values)
	}
}
