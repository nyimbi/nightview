import Foundation
import CoreVideo
import simd
import ARKit

struct FloorPlane {
	let normal: SIMD3<Float>
	let dPlane: Float
}

final class WalkableSpaceEstimator {
	private var previousBearing: Float = 0

	func analyze(snapshot: FrameSnapshot, anchors: [ARAnchor] = []) -> (suggestedDirection: DirectionSuggestion?, walkableConfidence: Float, warning: SceneWarning?) {
		let points = samplePoints(snapshot: snapshot)
		guard points.count >= 50 else {
			return (nil, 0, .lowConfidence)
		}

		let floor = detectFloorPlane(points: points, anchors: anchors, cameraTransform: snapshot.cameraTransform)
		guard let floor else {
			return (nil, 0, .lowConfidence)
		}

		let sectors = Self.makeSectors()
		var bins: [Int: [SectorBinSample]] = [:]
		for point in points {
			let local = localFramePoint(point.world, cameraTransform: snapshot.cameraTransform)
			let bearing = atan2(local.x, local.z) * 180 / .pi
			let range = hypot(local.x, local.z)
			guard range >= 0.5, range <= 4.0, abs(bearing) <= 45 else { continue }
			let sectorIndex = Self.sectorIndex(for: bearing, sectors: sectors)
			let binIndex = min(Int((range - 0.5) / 0.5), 6)
			let key = sectorIndex * 10 + binIndex
			let height = simd_dot(floor.normal, point.world) + floor.dPlane
			bins[key, default: []].append(SectorBinSample(heightAboveFloor: height, confidence: point.confidence))
		}

		var sectorScores: [(sector: Sector, score: Float, clearance: Float, confidence: Float)] = []
		var blockedAllForward = true
		var possibleDropOff = false

		for sector in sectors {
			var clearance: Float = 4.0
			var walkableVotes = 0
			var totalVotes = 0
			var blocked = false
			for bin in 0..<7 {
				let samples = bins[sector.index * 10 + bin] ?? []
				totalVotes += 1
				let floorSupport = samples.isEmpty ? 0 : Float(samples.filter { $0.heightAboveFloor >= -0.05 && $0.heightAboveFloor <= 0.12 }.count) / Float(samples.count)
				let obstacleScore = samples.isEmpty ? 0 : Float(samples.filter { $0.heightAboveFloor > 0.18 && $0.heightAboveFloor < 1.8 }.count) / Float(samples.count)
				let unknown = samples.count < 3
				let isNear = bin <= 2
				if isNear && floorSupport < 0.10 && obstacleScore == 0 {
					possibleDropOff = true
					blocked = true
					clearance = min(clearance, Float(bin) * 0.5 + 0.5)
					continue
				}
				if obstacleScore >= 0.08 {
					blocked = true
					clearance = min(clearance, Float(bin) * 0.5 + 0.5)
					break
				}
				if unknown || floorSupport < 0.20 {
					if isNear { possibleDropOff = possibleDropOff || floorSupport < 0.10 }
					continue
				}
				walkableVotes += 1
			}
			if !blocked { blockedAllForward = false }
			let confidence = totalVotes > 0 ? Float(walkableVotes) / Float(totalVotes) : 0
			let clearanceScore = min(max(clearance / 3.0, 0), 1)
			let continuity = 1 - abs(sector.mid - previousBearing) / 45
			let score = 0.6 * clearanceScore + 0.3 * confidence + 0.1 * max(continuity, 0)
			sectorScores.append((sector, score, clearance, confidence))
		}

		guard let best = sectorScores.max(by: { $0.score < $1.score }) else {
			return (nil, 0, .lowConfidence)
		}

		if best.confidence < Defaults.walkableMinConfidence || best.clearance < 0.8 {
			return (nil, best.confidence, blockedAllForward ? .noClearPath : .lowConfidence)
		}

		if abs(best.sector.mid - previousBearing) > 0.1 {
			let previous = sectorScores.first(where: { abs($0.sector.mid - previousBearing) < 0.1 })
			if let previous, best.score <= previous.score + Defaults.directionHysteresis {
				previousBearing = previous.sector.mid
				return (DirectionSuggestion(bearingDegrees: previous.sector.mid, clearanceMeters: previous.clearance, confidence: previous.confidence, label: Self.label(for: previous.sector.mid)), previous.confidence, possibleDropOff ? .possibleDropOff : nil)
			}
		}

		previousBearing = best.sector.mid
		return (DirectionSuggestion(bearingDegrees: best.sector.mid, clearanceMeters: best.clearance, confidence: best.confidence, label: Self.label(for: best.sector.mid)), best.confidence, possibleDropOff ? .possibleDropOff : (blockedAllForward ? .noClearPath : nil))
	}

	private struct SamplePoint {
		let world: SIMD3<Float>
		let confidence: Float
	}

	private struct Sector {
		let index: Int
		let min: Float
		let max: Float
		let mid: Float
	}

	private struct SectorBinSample {
		let heightAboveFloor: Float
		let confidence: Float
	}

	private func samplePoints(snapshot: FrameSnapshot) -> [SamplePoint] {
		let width = CVPixelBufferGetWidth(snapshot.depthMap)
		let height = CVPixelBufferGetHeight(snapshot.depthMap)
		CVPixelBufferLockBaseAddress(snapshot.depthMap, .readOnly)
		if let confidenceMap = snapshot.confidenceMap { CVPixelBufferLockBaseAddress(confidenceMap, .readOnly) }
		defer {
			CVPixelBufferUnlockBaseAddress(snapshot.depthMap, .readOnly)
			if let confidenceMap = snapshot.confidenceMap { CVPixelBufferUnlockBaseAddress(confidenceMap, .readOnly) }
		}
		guard let depthBase = CVPixelBufferGetBaseAddress(snapshot.depthMap) else { return [] }
		let depthBytesPerRow = CVPixelBufferGetBytesPerRow(snapshot.depthMap)
		let confBase = snapshot.confidenceMap.flatMap { CVPixelBufferGetBaseAddress($0) }
		let confBytesPerRow = snapshot.confidenceMap.map { CVPixelBufferGetBytesPerRow($0) } ?? 0
		let intrinsics = IntrinsicsScaler.scaled(snapshot.cameraIntrinsics, imageSize: snapshot.imageResolution, depthSize: snapshot.depthResolution)
		let fx = intrinsics.columns.0.x
		let fy = intrinsics.columns.1.y
		let cx = intrinsics.columns.2.x
		let cy = intrinsics.columns.2.y
		var points: [SamplePoint] = []
		points.reserveCapacity((width / 6) * (height / 6))

		for y in stride(from: 0, to: height, by: 6) {
			let depthRow = depthBase.advanced(by: y * depthBytesPerRow).assumingMemoryBound(to: Float32.self)
			let confRow = confBase?.advanced(by: y * confBytesPerRow).assumingMemoryBound(to: UInt8.self)
			for x in stride(from: 0, to: width, by: 6) {
				let d = depthRow[x]
				let cRaw = confRow.map { Int($0[x]) } ?? 2
				guard d.isFinite, d >= Defaults.minValidDistanceMeters, d <= 5.0, cRaw > 0 else { continue }
				let u = Float(x)
				let v = Float(y)
				let xc = (u - cx) * d / fx
				let yc = -(v - cy) * d / fy
				let zc = -d
				let world = snapshot.cameraTransform * SIMD4<Float>(xc, yc, zc, 1)
				points.append(SamplePoint(world: SIMD3<Float>(world.x, world.y, world.z), confidence: Float(cRaw) / 2.0))
			}
		}
		return points
	}

	private func detectFloorPlane(points: [SamplePoint], anchors: [ARAnchor], cameraTransform: simd_float4x4) -> FloorPlane? {
		let cameraPos = SIMD3<Float>(cameraTransform.columns.3.x, cameraTransform.columns.3.y, cameraTransform.columns.3.z)
		for anchor in anchors {
			guard let plane = anchor as? ARPlaneAnchor, plane.alignment == .horizontal else { continue }
			let pos = SIMD3<Float>(plane.transform.columns.3.x, plane.transform.columns.3.y, plane.transform.columns.3.z)
			let dx = pos.x - cameraPos.x
			let dz = pos.z - cameraPos.z
			guard hypot(dx, dz) < 2.0 else { continue }
			let normal = SIMD3<Float>(plane.transform.columns.1.x, plane.transform.columns.1.y, plane.transform.columns.1.z)
			let up = simd_length(normal) > 0 ? simd_normalize(normal) : SIMD3<Float>(0, 1, 0)
			return FloorPlane(normal: up.y < 0 ? -up : up, dPlane: -simd_dot(up.y < 0 ? -up : up, pos))
		}

		let sortedByY = points.sorted { $0.world.y < $1.world.y }
		let count = max(30, sortedByY.count * 4 / 10)
		let candidates = Array(sortedByY.prefix(count))
		guard candidates.count >= 3 else { return nil }

		var best: (plane: FloorPlane, inliers: Int)?
		for _ in 0..<200 {
			let p1 = candidates.randomElement()!.world
			let p2 = candidates.randomElement()!.world
			let p3 = candidates.randomElement()!.world
			var normal = simd_normalize(simd_cross(p2 - p1, p3 - p1))
			guard normal.x.isFinite, simd_length(normal) > 0.0001 else { continue }
			if normal.y < 0 { normal = -normal }
			guard normal.y >= 0.80 else { continue }
			let dPlane = -simd_dot(normal, p1)
			var inliers = 0
			for p in candidates {
				let dist = abs(simd_dot(normal, p.world) + dPlane)
				if dist < 0.03 { inliers += 1 }
			}
			if inliers > (best?.inliers ?? 0) {
				best = (FloorPlane(normal: normal, dPlane: dPlane), inliers)
			}
		}

		guard let best, Float(best.inliers) / Float(candidates.count) >= 0.20, best.plane.normal.y >= 0.85 else {
			return nil
		}
		return best.plane
	}

	private func localFramePoint(_ world: SIMD3<Float>, cameraTransform: simd_float4x4) -> SIMD3<Float> {
		let camPos = SIMD3<Float>(cameraTransform.columns.3.x, cameraTransform.columns.3.y, cameraTransform.columns.3.z)
		let forward = -SIMD3<Float>(cameraTransform.columns.2.x, cameraTransform.columns.2.y, cameraTransform.columns.2.z)
		let forwardXZ = simd_normalize(SIMD3<Float>(forward.x, 0, forward.z))
		let rightXZ = simd_normalize(simd_cross(forwardXZ, SIMD3<Float>(0, 1, 0)))
		let delta = world - camPos
		return SIMD3<Float>(simd_dot(delta, rightXZ), 0, simd_dot(delta, forwardXZ))
	}

	private static func makeSectors() -> [Sector] {
		let ranges: [(Float, Float)] = [(-45, -30), (-30, -15), (-15, -5), (-5, 5), (5, 15), (15, 30), (30, 45)]
		return ranges.enumerated().map { index, range in
			Sector(index: index, min: range.0, max: range.1, mid: (range.0 + range.1) / 2)
		}
	}

	private static func sectorIndex(for bearing: Float, sectors: [Sector]) -> Int {
		for sector in sectors {
			if bearing >= sector.min && bearing <= sector.max { return sector.index }
		}
		return bearing < 0 ? 0 : sectors.count - 1
	}

	private static func label(for bearing: Float) -> String {
		switch bearing {
		case -7.5...7.5: return "forward"
		case -22.5 ..< -7.5: return "slight left"
		case ..<(-22.5): return "left"
		case 7.5...22.5: return "slight right"
		default: return "right"
		}
	}
}
