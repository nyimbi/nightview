import Foundation
import Vision
import CoreML
import CoreVideo

final class VisionObjectDetector {
	private var request: VNCoreMLRequest?

	func loadModel(named name: String = "yolov8n") {
		guard let url = Bundle.main.url(forResource: name, withExtension: "mlmodelc") else { return }
		do {
			let model = try MLModel(contentsOf: url)
			let vnModel = try VNCoreMLModel(for: model)
			let request = VNCoreMLRequest(model: vnModel)
			request.imageCropAndScaleOption = .scaleFill
			self.request = request
		} catch {
			self.request = nil
		}
	}

	func detect(pixelBuffer: CVPixelBuffer) -> [DetectedObject] {
		guard let request else { return [] }
		let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
		do {
			try handler.perform([request])
			let results = (request.results as? [VNRecognizedObjectObservation]) ?? []
			return results.compactMap { obs in
				guard let label = obs.labels.first, label.confidence >= 0.45 else { return nil }
				let allowed: Set<String> = ["person", "bicycle", "car", "motorcycle", "bus", "truck", "traffic light", "stop sign", "bench", "fire hydrant", "dog"]
				guard allowed.contains(label.identifier) else { return nil }
				let zone: String
				let midX = obs.boundingBox.midX
				if midX < 0.33 { zone = "left" } else if midX < 0.66 { zone = "center" } else { zone = "right" }
				return DetectedObject(label: label.identifier, confidence: label.confidence, boundingBox: obs.boundingBox, distanceMeters: nil, zone: zone)
			}
		} catch {
			return []
		}
	}
}
