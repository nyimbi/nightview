import XCTest
import simd
@testable import NightView

final class DepthSamplerTests: XCTestCase {
	func testIntrinsicsScaling() {
		let intrinsics = simd_float3x3(columns: (
			SIMD3<Float>(100, 0, 0),
			SIMD3<Float>(0, 120, 0),
			SIMD3<Float>(50, 60, 1)
		))
		let scaled = IntrinsicsScaler.scaled(intrinsics, imageSize: CGSize(width: 640, height: 480), depthSize: CGSize(width: 320, height: 240))
		XCTAssertEqual(scaled.columns.0.x, 50, accuracy: 0.001)
		XCTAssertEqual(scaled.columns.1.y, 60, accuracy: 0.001)
		XCTAssertEqual(scaled.columns.2.x, 25, accuracy: 0.001)
		XCTAssertEqual(scaled.columns.2.y, 30, accuracy: 0.001)
	}
}
