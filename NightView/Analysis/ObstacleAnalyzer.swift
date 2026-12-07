import Foundation
import CoreVideo

final class ObstacleAnalyzer {
	func analyze(snapshot: FrameSnapshot, minValid: Float = Defaults.minValidDistanceMeters, maxValid: Float = Defaults.maxValidDistanceMeters) -> SceneModel {
		let width = CVPixelBufferGetWidth(snapshot.depthMap)
		let height = CVPixelBufferGetHeight(snapshot.depthMap)
		CVPixelBufferLockBaseAddress(snapshot.depthMap, .readOnly)
		if let confidenceMap = snapshot.confidenceMap {
			CVPixelBufferLockBaseAddress(confidenceMap, .readOnly)
		}
		defer {
			CVPixelBufferUnlockBaseAddress(snapshot.depthMap, .readOnly)
			if let confidenceMap = snapshot.confidenceMap {
				CVPixelBufferUnlockBaseAddress(confidenceMap, .readOnly)
			}
		}

		guard let depthBase = CVPixelBufferGetBaseAddress(snapshot.depthMap) else {
			return Self.invalid(timestamp: snapshot.timestamp)
		}
		let depthBytesPerRow = CVPixelBufferGetBytesPerRow(snapshot.depthMap)
		let confBase = snapshot.confidenceMap.flatMap { CVPixelBufferGetBaseAddress($0) }
		let confBytesPerRow = snapshot.confidenceMap.map { CVPixelBufferGetBytesPerRow($0) } ?? 0

		var zoneDepths: [ZoneID: [Float]] = [.left: [], .center: [], .right: []]
		var zoneConf: [ZoneID: [Float]] = [.left: [], .center: [], .right: []]
		var total = 0
		var valid = 0

		let step = 4
		for y in stride(from: 0, to: height, by: step) {
			let depthRow = depthBase.advanced(by: y * depthBytesPerRow).assumingMemoryBound(to: Float32.self)
			let confRow = confBase?.advanced(by: y * confBytesPerRow).assumingMemoryBound(to: UInt8.self)
			for x in stride(from: 0, to: width, by: step) {
				total += 1
				let d = depthRow[x]
				let c = confRow.map { Int($0[x]) } ?? 2
				guard d.isFinite, d >= minValid, d <= min(maxValid, Defaults.depthFadeOutMeters), c > 0 else { continue }
				valid += 1
				let zone = Self.zone(forX: x, width: width)
				zoneDepths[zone, default: []].append(d)
				zoneConf[zone, default: []].append(Float(c) / 2.0)
			}
		}

		let overallValidRatio = total > 0 ? Float(valid) / Float(total) : 0
		let zones = ZoneID.allCases.map { zone -> ZoneDistance in
			let depths = zoneDepths[zone] ?? []
			let confs = zoneConf[zone] ?? []
			let zoneValidRatio = total > 0 ? Float(depths.count) / Float(total / 3) : 0
			let nearest = Self.robustMin(depths)
			let meanConf = confs.isEmpty ? 0 : confs.reduce(0, +) / Float(confs.count)
			let confidence = min(max(zoneValidRatio * (0.5 + 0.5 * meanConf), 0), 1)
			let traversability: Traversability
			if nearest == nil { traversability = .unknown }
			else if let n = nearest, n < Defaults.alertDistanceMeters { traversability = .blocked }
			else { traversability = .walkable }
			return ZoneDistance(zone: zone, nearestMeters: nearest, confidence: confidence, traversability: traversability)
		}

		let overallNearest = zones.compactMap(\.nearestMeters).min()
		let centerNearest = zones.first(where: { $0.zone == .center })?.nearestMeters
		let isReliable = overallValidRatio >= 0.15 && zones.map(\.confidence).max() ?? 0 >= Defaults.confidenceThreshold
		let warning: SceneWarning?
		if !isReliable {
			warning = .lowConfidence
		} else if let nearest = overallNearest, nearest < Defaults.urgentDistanceMeters {
			warning = .tooClose
		} else {
			warning = nil
		}

		return SceneModel(
			timestamp: snapshot.timestamp,
			overallNearestMeters: overallNearest,
			centerNearestMeters: centerNearest,
			zones: zones,
			suggestedDirection: nil,
			walkableConfidence: overallValidRatio,
			isReliable: isReliable,
			warning: warning,
			predictedHazards: [],
			lidarDegraded: false
		)
	}

	private static func zone(forX x: Int, width: Int) -> ZoneID {
		let ratio = Float(x) / Float(max(width, 1))
		if ratio < 0.33 { return .left }
		if ratio < 0.66 { return .center }
		return .right
	}

	private static func robustMin(_ values: [Float]) -> Float? {
		guard !values.isEmpty else { return nil }
		let sorted = values.sorted()
		if sorted.count < 20 { return sorted.first }
		let index = max(0, Int(Float(sorted.count) * 0.05))
		return sorted[index]
	}

	private static func invalid(timestamp: TimeInterval) -> SceneModel {
		SceneModel(timestamp: timestamp, overallNearestMeters: nil, centerNearestMeters: nil, zones: ZoneID.allCases.map { ZoneDistance(zone: $0, nearestMeters: nil, confidence: 0, traversability: .unknown) }, suggestedDirection: nil, walkableConfidence: 0, isReliable: false, warning: .invalidDepth, predictedHazards: [], lidarDegraded: false)
	}
}
