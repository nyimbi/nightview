import XCTest
import simd
@testable import NightView

final class RANSACPlaneEstimatorTests: XCTestCase {
	func testEstimatesHorizontalFloorPlane() {
		let estimator = RANSACPlaneEstimator()
		var points: [SIMD3<Float>] = []
		for x in stride(from: Float(-1.0), through: 1.0, by: 0.2) {
			for z in stride(from: Float(1.0), through: 3.0, by: 0.2) {
				points.append(SIMD3<Float>(x, 0.0, z))
			}
		}
		// outliers
		points.append(SIMD3<Float>(0, 1.0, 2.0))
		points.append(SIMD3<Float>(0.2, 0.8, 2.2))
		let plane = estimator.estimateFloorPlane(points: points)
		XCTAssertNotNil(plane)
		XCTAssertGreaterThan(plane?.normal.y ?? 0, 0.9)
	}

	func testNoPlaneForTooFewPoints() {
		let estimator = RANSACPlaneEstimator()
		XCTAssertNil(estimator.estimateFloorPlane(points: [SIMD3<Float>(0,0,0), SIMD3<Float>(1,0,0)]))
	}
}
