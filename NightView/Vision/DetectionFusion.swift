import Foundation
import CoreVideo

final class DetectionFusion {
	func fuse(detections: [DetectedObject], depthMap: CVPixelBuffer) -> [DetectedObject] {
		detections.map { detection in
			let distance = sampleDistance(for: detection.boundingBox, depthMap: depthMap)
			return DetectedObject(label: detection.label, confidence: detection.confidence, boundingBox: detection.boundingBox, distanceMeters: distance, zone: detection.zone)
		}
	}

	private func sampleDistance(for box: CGRect, depthMap: CVPixelBuffer) -> Float? {
		let width = CVPixelBufferGetWidth(depthMap)
		let height = CVPixelBufferGetHeight(depthMap)
		let centerX = Int(box.midX * CGFloat(width))
		let centerY = Int((1 - box.midY) * CGFloat(height))
		let sampleW = max(2, Int(box.width * CGFloat(width) * 0.2))
		let sampleH = max(2, Int(box.height * CGFloat(height) * 0.2))
		CVPixelBufferLockBaseAddress(depthMap, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }
		guard let base = CVPixelBufferGetBaseAddress(depthMap) else { return nil }
		let bytesPerRow = CVPixelBufferGetBytesPerRow(depthMap)
		var values: [Float] = []
		for y in max(0, centerY - sampleH)...min(height - 1, centerY + sampleH) {
			let row = base.advanced(by: y * bytesPerRow).assumingMemoryBound(to: Float32.self)
			for x in max(0, centerX - sampleW)...min(width - 1, centerX + sampleW) {
				let d = row[x]
				if d.isFinite, d > 0.2, d < 8.0 { values.append(d) }
			}
		}
		guard !values.isEmpty else { return nil }
		values.sort()
		return values[values.count / 2]
	}
}
