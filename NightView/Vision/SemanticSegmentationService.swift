import Foundation
import Vision
import CoreML
import CoreVideo

final class SemanticSegmentationService {
	private var request: VNCoreMLRequest?

	func loadModel(named name: String = "TraversabilitySegmentation") {
		guard let url = Bundle.main.url(forResource: name, withExtension: "mlmodelc") else { return }
		do {
			let model = try MLModel(contentsOf: url)
			let vnModel = try VNCoreMLModel(for: model)
			self.request = VNCoreMLRequest(model: vnModel)
		} catch {
			self.request = nil
		}
	}

	func personMask(pixelBuffer: CVPixelBuffer) -> CVPixelBuffer? {
		let request = VNGeneratePersonSegmentationRequest()
		request.qualityLevel = .balanced
		request.outputPixelFormat = kCVPixelFormatType_OneComponent8
		let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
		do {
			try handler.perform([request])
			return request.results?.first?.pixelBuffer
		} catch {
			return nil
		}
	}
}
