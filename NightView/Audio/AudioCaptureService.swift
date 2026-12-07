import Foundation
import AVFoundation

final class AudioCaptureService {
	private let engine = AVAudioEngine()
	private var detector: AcousticEventDetector?
	var onEvidence: ((SensorEvidence) -> Void)?

	func start() throws {
		let session = AVAudioSession.sharedInstance()
		try? session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetoothA2DP, .mixWithOthers])
		try? session.setActive(true)

		let input = engine.inputNode
		let format = input.outputFormat(forBus: 0)
		let detector = AcousticEventDetector(format: format)
		detector.onEvidence = { [weak self] evidence in self?.onEvidence?(evidence) }
		self.detector = detector
		input.removeTap(onBus: 0)
		input.installTap(onBus: 0, bufferSize: 8192, format: format) { [weak self] buffer, time in
			self?.detector?.analyze(buffer: buffer, at: time)
		}
		if !engine.isRunning {
			try engine.start()
		}
	}

	func stop() {
		engine.inputNode.removeTap(onBus: 0)
		if engine.isRunning { engine.stop() }
		detector = nil
	}
}
