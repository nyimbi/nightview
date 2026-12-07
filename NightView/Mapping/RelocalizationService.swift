import Foundation
import ARKit

final class RelocalizationService {
	func relocalize(using map: ARWorldMap, session: ARSession) {
		guard ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) else { return }
		let config = ARWorldTrackingConfiguration()
		config.initialWorldMap = map
		config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]
		config.planeDetection = [.horizontal]
		config.environmentTexturing = .none
		session.run(config, options: [.resetTracking, .removeExistingAnchors])
	}

	func status(for frame: ARFrame?, placeID: UUID) -> LocalizationResult {
		guard let frame else {
			return LocalizationResult(placeID: placeID, state: .scanning, poseConfidence: 0, positionMeters: nil, yawDegrees: nil, message: "Scanning...")
		}
		let tracking = frame.camera.trackingState
		let mapping = frame.worldMappingStatus
		let position = SIMD3<Float>(frame.camera.transform.columns.3.x, frame.camera.transform.columns.3.y, frame.camera.transform.columns.3.z)
		let forward = -SIMD3<Float>(frame.camera.transform.columns.2.x, frame.camera.transform.columns.2.y, frame.camera.transform.columns.2.z)
		let yaw = atan2(forward.x, -forward.z) * 180 / .pi

		switch (tracking, mapping) {
		case (.normal, .mapped):
			return LocalizationResult(placeID: placeID, state: .localized, poseConfidence: 0.9, positionMeters: position, yawDegrees: yaw, message: "Localized")
		case (.normal, .extending):
			return LocalizationResult(placeID: placeID, state: .localized, poseConfidence: 0.7, positionMeters: position, yawDegrees: yaw, message: "Localized (extending map)")
		case (.limited, _):
			return LocalizationResult(placeID: placeID, state: .uncertain, poseConfidence: 0.4, positionMeters: position, yawDegrees: yaw, message: "Place not recognized yet. Keep scanning.")
		default:
			return LocalizationResult(placeID: placeID, state: .scanning, poseConfidence: 0.2, positionMeters: nil, yawDegrees: nil, message: "Scanning...")
		}
	}
}
