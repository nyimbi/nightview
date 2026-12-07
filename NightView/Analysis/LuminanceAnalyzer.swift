import Foundation
import CoreVideo

enum LuminanceAnalyzer {
	static func meanLuma(from pixelBuffer: CVPixelBuffer) -> Float {
		let format = CVPixelBufferGetPixelFormatType(pixelBuffer)
		guard format == kCVPixelFormatType_32BGRA || format == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange || format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange else {
			return 0
		}
		CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

		if format == kCVPixelFormatType_32BGRA {
			guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return 0 }
			let width = CVPixelBufferGetWidth(pixelBuffer)
			let height = CVPixelBufferGetHeight(pixelBuffer)
			let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
			var total: Float = 0
			var count = 0
			for y in stride(from: 0, to: height, by: 8) {
				let row = base.advanced(by: y * bytesPerRow).assumingMemoryBound(to: UInt8.self)
				for x in stride(from: 0, to: width, by: 8) {
					let i = x * 4
					let b = Float(row[i])
					let g = Float(row[i + 1])
					let r = Float(row[i + 2])
					total += (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
					count += 1
				}
			}
			return count > 0 ? total / Float(count) : 0
		}

		guard let yPlane = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0) else { return 0 }
		let width = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
		let height = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
		let bytesPerRow = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
		var total: Float = 0
		var count = 0
		for y in stride(from: 0, to: height, by: 8) {
			let row = yPlane.advanced(by: y * bytesPerRow).assumingMemoryBound(to: UInt8.self)
			for x in stride(from: 0, to: width, by: 8) {
				total += Float(row[x]) / 255.0
				count += 1
			}
		}
		return count > 0 ? total / Float(count) : 0
	}
}
