import Foundation
import SoundAnalysis
import AVFoundation

final class AcousticEventDetector: NSObject, SNResultsObserving {
	var onEvidence: ((SensorEvidence) -> Void)?
	private let analyzer: SNAudioStreamAnalyzer
	private let request: SNClassifySoundRequest?

	init(format: AVAudioFormat) {
		self.analyzer = SNAudioStreamAnalyzer(format: format)
		self.request = try? SNClassifySoundRequest(classifierIdentifier: .version1)
		super.init()
		if let request {
			try? analyzer.add(request, withObserver: self)
		}
	}

	func analyze(buffer: AVAudioPCMBuffer, at time: AVAudioTime) {
		analyzer.analyze(buffer, atAudioFramePosition: time.sampleTime)
	}

	func request(_ request: SNRequest, didProduce result: SNResult) {
		guard let result = result as? SNClassificationResult,
			  let top = result.classifications.first else { return }
		guard let mapped = Self.map(label: top.identifier, confidence: Float(top.confidence)) else { return }
		onEvidence?(mapped)
	}

	static func map(label: String, confidence: Float, timestamp: TimeInterval = Date().timeIntervalSince1970) -> SensorEvidence? {
		guard confidence >= 0.6 else { return nil }
		let normalized = label.lowercased()
		let hazardLabel: String
		if normalized.contains("siren") { hazardLabel = "siren" }
		else if normalized.contains("horn") || normalized.contains("vehicle") || normalized.contains("car") { hazardLabel = "vehicle" }
		else if normalized.contains("bicycle") || normalized.contains("bike") || normalized.contains("bell") { hazardLabel = "bicycle" }
		else if normalized.contains("dog") || normalized.contains("bark") { hazardLabel = "dog" }
		else if normalized.contains("speech") || normalized.contains("shout") || normalized.contains("scream") { hazardLabel = "voice" }
		else { return nil }
		return SensorEvidence(source: .acoustic, kind: .hazard, label: hazardLabel, confidence: confidence, timestamp: timestamp, bearingDegrees: nil, distanceMeters: nil, isActionable: true)
	}
}
