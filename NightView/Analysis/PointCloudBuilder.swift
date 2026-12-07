import Foundation
import simd

struct PointCloudPoint {
	let world: SIMD3<Float>
	let confidence: Float
}

enum PointCloudBuilder {
	static func backproject(u: Float, v: Float, depth: Float, intrinsics: simd_float3x3, cameraTransform: simd_float4x4) -> SIMD3<Float> {
		let fx = intrinsics.columns.0.x
		let fy = intrinsics.columns.1.y
		let cx = intrinsics.columns.2.x
		let cy = intrinsics.columns.2.y
		let xc = (u - cx) * depth / fx
		let yc = -(v - cy) * depth / fy
		let zc = -depth
		let world = cameraTransform * SIMD4<Float>(xc, yc, zc, 1)
		return SIMD3<Float>(world.x, world.y, world.z)
	}
}
