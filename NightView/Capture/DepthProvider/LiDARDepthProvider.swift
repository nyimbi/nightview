import Foundation
import ARKit

final class LiDARDepthProvider: DepthProvider {
	let kind: DepthSourceKind = .lidar
	func isAvailable() -> Bool { ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) }
}
