import Foundation
import ARKit
import simd

struct FrameSnapshot {
	let timestamp: TimeInterval
	let depthMap: CVPixelBuffer
	let confidenceMap: CVPixelBuffer?
	let cameraIntrinsics: simd_float3x3
	let cameraTransform: simd_float4x4
	let imageResolution: CGSize
	let depthResolution: CGSize
	let smoothed: Bool
	let depthIsMetric: Bool
}
