import Foundation

enum SensorSource: String, Codable {
	case lidar
	case vision
	case acoustic
	case barometer
	case watchIMU
	case trueDepth
	case nfc
	case uwb
	case ble
}

enum SensorEvidenceKind: String, Codable {
	case hazard
	case verticalMotion
	case localization
	case heading
	case proximity
}

struct SensorEvidence: Codable, Identifiable, Equatable {
	let id: UUID
	let source: SensorSource
	let kind: SensorEvidenceKind
	let label: String
	let confidence: Float
	let timestamp: TimeInterval
	let bearingDegrees: Float?
	let distanceMeters: Float?
	let isActionable: Bool

	init(source: SensorSource, kind: SensorEvidenceKind, label: String, confidence: Float, timestamp: TimeInterval = Date().timeIntervalSince1970, bearingDegrees: Float? = nil, distanceMeters: Float? = nil, isActionable: Bool = true) {
		self.id = UUID()
		self.source = source
		self.kind = kind
		self.label = label
		self.confidence = confidence
		self.timestamp = timestamp
		self.bearingDegrees = bearingDegrees
		self.distanceMeters = distanceMeters
		self.isActionable = isActionable
	}
}
