import Foundation
import AVFoundation

final class ToneService {
	private let engine = AVAudioEngine()
	private let player = AVAudioPlayerNode()
	private let mixer = AVAudioMixerNode()
	private var isRunning = false
	private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!

	func start() {
		guard !isRunning else { return }
		engine.attach(player)
		engine.attach(mixer)
		engine.connect(player, to: mixer, format: format)
		engine.connect(mixer, to: engine.mainMixerNode, format: format)
		do {
			try engine.start()
			isRunning = true
		} catch {
			isRunning = false
		}
	}

	func stop() {
		player.stop()
		engine.stop()
		isRunning = false
	}

	func playTone(distanceMeters: Float, pan: Float) {
		guard isRunning else { return }
		let clampedDistance = max(0.2, min(distanceMeters, 5.0))
		let frequency = 880.0 - Double(clampedDistance) * 120.0
		let amplitude: Float = Float(max(0.05, min(0.35, 0.4 - clampedDistance * 0.05)))
		let duration = 0.08
		let frameCount = AVAudioFrameCount(duration * format.sampleRate)
		guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
		buffer.frameLength = frameCount
		let left = buffer.floatChannelData![0]
		let right = buffer.floatChannelData![1]
		let leftGain = max(0, min(1, 1 - max(0, pan)))
		let rightGain = max(0, min(1, 1 + min(0, pan)))
		for i in 0..<Int(frameCount) {
			let t = Double(i) / format.sampleRate
			let sample = Float(sin(2.0 * Double.pi * frequency * t)) * amplitude
			left[i] = sample * leftGain
			right[i] = sample * rightGain
		}
		mixer.outputVolume = 1.0
		player.pan = max(-1, min(1, pan))
		if !player.isPlaying { player.play() }
		player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
	}
}
