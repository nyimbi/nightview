import Foundation
import CoreVideo

enum DepthSourceKind: String, Codable {
	case lidar
	case monocular
	case unavailable
}

struct DepthEstimation {
	let depthMap: CVPixelBuffer?
	let confidenceMap: CVPixelBuffer?
	let source: DepthSourceKind
	let isMetric: Bool
	let timestamp: TimeInterval
}

protocol DepthProvider {
	var kind: DepthSourceKind { get }
	func isAvailable() -> Bool
}
