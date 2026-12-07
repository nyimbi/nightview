import Foundation
import ARKit

final class ARSessionManager: NSObject, ARSessionDelegate {
	let session = ARSession()
	var onFrame: ((FrameSnapshot) -> Void)?
	var onError: ((Error) -> Void)?
	var onInterrupted: ((String) -> Void)?
	var onInterruptionEnded: (() -> Void)?
	var thermalStateProvider: () -> ProcessInfo.ThermalState = { ProcessInfo.processInfo.thermalState }
	private let processingQueue = DispatchQueue(label: "nightview.ar.processing", qos: .userInitiated)
	private var isRunning = false
	private var frameCounter: Int = 0

	func start() {
		guard ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) else {
			onError?(NSError(domain: "NightView", code: 1, userInfo: [NSLocalizedDescriptionKey: "LiDAR not supported"]))
			return
		}
		let config = ARWorldTrackingConfiguration()
		config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]
		config.planeDetection = [.horizontal]
		config.environmentTexturing = .none
		session.delegate = self
		session.delegateQueue = processingQueue
		session.run(config, options: [.resetTracking, .removeExistingAnchors])
		isRunning = true
	}

	func pause() {
		session.pause()
		isRunning = false
	}

	func resume() {
		guard ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) else { return }
		let config = ARWorldTrackingConfiguration()
		config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]
		config.planeDetection = [.horizontal]
		config.environmentTexturing = .none
		session.run(config, options: [])
		isRunning = true
	}

	func session(_ session: ARSession, didUpdate frame: ARFrame) {
		guard isRunning else { return }
		frameCounter += 1
		let thermal = thermalStateProvider()
		let decimation: Int
		switch thermal {
		case .serious: decimation = 2
		case .critical: decimation = 3
		default: decimation = 1
		}
		guard frameCounter % decimation == 0 else { return }
		let depthData = frame.smoothedSceneDepth ?? frame.sceneDepth
		guard let depthData else { return }
		let snapshot = FrameSnapshot(
			timestamp: frame.timestamp,
			depthMap: depthData.depthMap,
			confidenceMap: depthData.confidenceMap,
			cameraIntrinsics: frame.camera.intrinsics,
			cameraTransform: frame.camera.transform,
			imageResolution: frame.camera.imageResolution,
			depthResolution: CGSize(width: CVPixelBufferGetWidth(depthData.depthMap), height: CVPixelBufferGetHeight(depthData.depthMap)),
			smoothed: frame.smoothedSceneDepth != nil,
			depthIsMetric: true
		)
		onFrame?(snapshot)
	}

	func sessionWasInterrupted(_ session: ARSession) {
		isRunning = false
		onInterrupted?("Session interrupted")
	}

	func sessionInterruptionEnded(_ session: ARSession) {
		onInterruptionEnded?()
	}

	func session(_ session: ARSession, didFailWithError error: Error) {
		isRunning = false
		onError?(error)
	}
}
