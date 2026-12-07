import Foundation
import CoreVideo
import simd

struct DepthSampler {
	static func depthAtPixel(_ pixelBuffer: CVPixelBuffer, x: Int, y: Int) -> Float? {
		let width = CVPixelBufferGetWidth(pixelBuffer)
		let height = CVPixelBufferGetHeight(pixelBuffer)
		guard x >= 0, y >= 0, x < width, y < height else { return nil }
		CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
		guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return nil }
		let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
		let row = base.advanced(by: y * bytesPerRow)
		let value = row.assumingMemoryBound(to: Float32.self)[x]
		return value.isFinite ? value : nil
	}

	static func depthAtNormalizedPoint(_ pixelBuffer: CVPixelBuffer, x: Float, y: Float) -> Float? {
		let width = CVPixelBufferGetWidth(pixelBuffer)
		let height = CVPixelBufferGetHeight(pixelBuffer)
		let px = min(max(Int(x * Float(width)), 0), width - 1)
		let py = min(max(Int(y * Float(height)), 0), height - 1)
		return depthAtPixel(pixelBuffer, x: px, y: py)
	}

	static func confidenceAtPixel(_ confidenceMap: CVPixelBuffer, x: Int, y: Int) -> Int {
		let width = CVPixelBufferGetWidth(confidenceMap)
		let height = CVPixelBufferGetHeight(confidenceMap)
		guard x >= 0, y >= 0, x < width, y < height else { return 0 }
		CVPixelBufferLockBaseAddress(confidenceMap, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(confidenceMap, .readOnly) }
		guard let base = CVPixelBufferGetBaseAddress(confidenceMap) else { return 0 }
		let bytesPerRow = CVPixelBufferGetBytesPerRow(confidenceMap)
		let row = base.advanced(by: y * bytesPerRow)
		return Int(row.assumingMemoryBound(to: UInt8.self)[x])
	}

	static func minMaxDepth(_ pixelBuffer: CVPixelBuffer, minValid: Float, maxValid: Float) -> (min: Float, max: Float, validRatio: Float) {
		let width = CVPixelBufferGetWidth(pixelBuffer)
		let height = CVPixelBufferGetHeight(pixelBuffer)
		CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
		guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return (minValid, maxValid, 0) }
		let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
		var minV: Float = .greatestFiniteMagnitude
		var maxV: Float = 0
		var valid = 0
		var total = 0
		for y in 0..<height {
			let row = base.advanced(by: y * bytesPerRow).assumingMemoryBound(to: Float32.self)
			for x in 0..<width {
				total += 1
				let d = row[x]
				guard d.isFinite, d >= minValid, d <= maxValid else { continue }
				valid += 1
				if d < minV { minV = d }
				if d > maxV { maxV = d }
			}
		}
		let ratio = total > 0 ? Float(valid) / Float(total) : 0
		return (minV.isFinite ? minV : minValid, maxV, ratio)
	}
}

struct IntrinsicsScaler {
	static func scaled(_ intrinsics: simd_float3x3, imageSize: CGSize, depthSize: CGSize) -> simd_float3x3 {
		let sx = Float(depthSize.width / imageSize.width)
		let sy = Float(depthSize.height / imageSize.height)
		return simd_float3x3(columns: (
			SIMD3<Float>(intrinsics.columns.0.x * sx, 0, 0),
			SIMD3<Float>(0, intrinsics.columns.1.y * sy, 0),
			SIMD3<Float>(intrinsics.columns.2.x * sx, intrinsics.columns.2.y * sy, 1)
		))
	}
}
