import Foundation
import CoreVideo
import CoreGraphics
import UIKit
import Accelerate

final class DepthRenderer {
	func render(depthMap: CVPixelBuffer, style: DepthStyle, minDepth: Float = Defaults.minValidDistanceMeters, maxDepth: Float = Defaults.maxValidDistanceMeters) -> UIImage? {
		let width = CVPixelBufferGetWidth(depthMap)
		let height = CVPixelBufferGetHeight(depthMap)
		CVPixelBufferLockBaseAddress(depthMap, .readOnly)
		defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }
		guard let base = CVPixelBufferGetBaseAddress(depthMap) else { return nil }
		let bytesPerRow = CVPixelBufferGetBytesPerRow(depthMap)
		var pixels = [UInt8](repeating: 0, count: width * height * 4)

		for y in 0..<height {
			let row = base.advanced(by: y * bytesPerRow).assumingMemoryBound(to: Float32.self)
			for x in 0..<width {
				let d = row[x]
				let offset = (y * width + x) * 4
				guard d.isFinite, d >= minDepth, d <= maxDepth else {
					pixels[offset + 3] = 255
					continue
				}
				let t = min(max((d - minDepth) / (maxDepth - minDepth), 0), 1)
				let rgba = Self.rgba(for: t, style: style)
				pixels[offset] = rgba.0
				pixels[offset + 1] = rgba.1
				pixels[offset + 2] = rgba.2
				pixels[offset + 3] = 255
			}
		}

		let colorSpace = CGColorSpaceCreateDeviceRGB()
		guard let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
			  let cgImage = context.makeImage() else { return nil }
		return UIImage(cgImage: cgImage)
	}

	private static func rgba(for t: Float, style: DepthStyle) -> (UInt8, UInt8, UInt8) {
		switch style {
		case .grayscale:
			let v = UInt8((1 - t) * 255)
			return (v, v, v)
		case .heatmap, .contour:
			let r = UInt8(min(max(255 * (1 - t), 0), 255))
			let g = UInt8(min(max(255 * (1 - abs(t - 0.5) * 2), 0), 255))
			let b = UInt8(min(max(255 * t, 0), 255))
			return (r, g, b)
		}
	}
}
