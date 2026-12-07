import Foundation
import simd

final class RANSACPlaneEstimator {
	func estimateFloorPlane(points: [SIMD3<Float>]) -> FloorPlane? {
		guard points.count >= 3 else { return nil }
		let sorted = points.sorted { $0.y < $1.y }
		let candidates = Array(sorted.prefix(max(30, sorted.count * 4 / 10)))
		var best: (plane: FloorPlane, inliers: Int)?
		for _ in 0..<200 {
			let p1 = candidates.randomElement()!
			let p2 = candidates.randomElement()!
			let p3 = candidates.randomElement()!
			var normal = simd_normalize(simd_cross(p2 - p1, p3 - p1))
			guard normal.x.isFinite, simd_length(normal) > 0.0001 else { continue }
			if normal.y < 0 { normal = -normal }
			guard normal.y >= 0.80 else { continue }
			let dPlane = -simd_dot(normal, p1)
			var inliers = 0
			for p in candidates {
				if abs(simd_dot(normal, p) + dPlane) < 0.03 { inliers += 1 }
			}
			if inliers > (best?.inliers ?? 0) {
				best = (FloorPlane(normal: normal, dPlane: dPlane), inliers)
			}
		}
		guard let best, Float(best.inliers) / Float(candidates.count) >= 0.20, best.plane.normal.y >= 0.85 else { return nil }
		return best.plane
	}
}
