import Foundation
import CoreVideo
import CoreML
import Vision

final class MDEDepthProvider: DepthProvider {
	let kind: DepthSourceKind = .monocular
	private let modelName: String
	private var vnModel: VNCoreMLModel?
	private var lastInferenceAt: TimeInterval = 0
	private let minInterval: TimeInterval = 0.1 // <=10 FPS

	init(modelName: String = "DepthAnythingV2SmallF16") {
		self.modelName = modelName
		self.vnModel = Self.loadModel(named: modelName) ?? Self.loadModel(named: "DepthAnythingV2Small")
	}

	func isAvailable() -> Bool { vnModel != nil }

	func estimateDepth(from pixelBuffer: CVPixelBuffer, now: TimeInterval = Date().timeIntervalSince1970) -> DepthEstimation {
		guard let vnModel else {
			return DepthEstimation(depthMap: nil, confidenceMap: nil, source: .unavailable, isMetric: false, timestamp: now)
		}
		guard now - lastInferenceAt >= minInterval else {
			return DepthEstimation(depthMap: nil, confidenceMap: nil, source: .monocular, isMetric: false, timestamp: now)
		}
		lastInferenceAt = now
		let request = VNCoreMLRequest(model: vnModel)
		request.imageCropAndScaleOption = .scaleFill
		let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
		do {
			try handler.perform([request])
			if let obs = request.results?.first as? VNPixelBufferObservation {
				return DepthEstimation(depthMap: obs.pixelBuffer, confidenceMap: nil, source: .monocular, isMetric: false, timestamp: now)
			}
		} catch {
			return DepthEstimation(depthMap: nil, confidenceMap: nil, source: .unavailable, isMetric: false, timestamp: now)
		}
		return DepthEstimation(depthMap: nil, confidenceMap: nil, source: .monocular, isMetric: false, timestamp: now)
	}

	private static func loadModel(named name: String) -> VNCoreMLModel? {
		let config = MLModelConfiguration()
		config.computeUnits = .cpuAndNeuralEngine
		guard let url = Bundle.main.url(forResource: name, withExtension: "mlmodelc") else { return nil }
		guard let ml = try? MLModel(contentsOf: url, configuration: config) else { return nil }
		return try? VNCoreMLModel(for: ml)
	}
}
