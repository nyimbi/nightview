import Foundation

final class SensorFusionBus {
	private var latestBySource: [SensorSource: SensorEvidence] = [:]
	private var historyBySource: [SensorSource: [SensorEvidence]] = [:]
	private let maxHistory = 20

	func publish(_ evidence: SensorEvidence) {
		latestBySource[evidence.source] = evidence
		var history = historyBySource[evidence.source, default: []]
		history.append(evidence)
		if history.count > maxHistory { history.removeFirst(history.count - maxHistory) }
		historyBySource[evidence.source] = history
	}

	func latest(for source: SensorSource) -> SensorEvidence? {
		latestBySource[source]
	}

	func recent(for source: SensorSource, within seconds: TimeInterval, now: TimeInterval = Date().timeIntervalSince1970) -> [SensorEvidence] {
		(historyBySource[source] ?? []).filter { now - $0.timestamp <= seconds }
	}

	func actionableHazards(minConfidence: Float = 0.6, maxAgeSeconds: TimeInterval = 2.0, now: TimeInterval = Date().timeIntervalSince1970) -> [SensorEvidence] {
		latestBySource.values
			.filter { $0.kind == .hazard && $0.isActionable && $0.confidence >= minConfidence && (now - $0.timestamp) <= maxAgeSeconds }
			.sorted { lhs, rhs in
				if lhs.confidence == rhs.confidence { return lhs.timestamp > rhs.timestamp }
				return lhs.confidence > rhs.confidence
			}
	}

	func verticalMotion(maxAgeSeconds: TimeInterval = 2.0, now: TimeInterval = Date().timeIntervalSince1970) -> SensorEvidence? {
		guard let evidence = latestBySource[.barometer], (now - evidence.timestamp) <= maxAgeSeconds else { return nil }
		return evidence
	}
}
