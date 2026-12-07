import Foundation
import AVFoundation
import CoreMotion

#if canImport(PHASE)
import PHASE
#endif

final class PhaseAudioEngine {
	private var running = false
	private let motionManager = CMMotionManager()
	private let engine = AVAudioEngine()
	private let player = AVAudioPlayerNode()
	private let mixer = AVAudioMixerNode()
	private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!

	var isRunning: Bool { running }

	func isAvailable() -> Bool {
		// Spatial panning engine is always available; PHASE path can be enabled on supported OS builds.
		return true
	}

	func start() {
		guard !running else { return }
		engine.attach(player)
		engine.attach(mixer)
		engine.connect(player, to: mixer, format: format)
		engine.connect(mixer, to: engine.mainMixerNode, format: format)
		do {
			try engine.start()
			running = true
			if motionManager.isDeviceMotionAvailable {
				motionManager.startDeviceMotionUpdates()
			}
		} catch {
			running = false
		}
	}

	func stop() {
		running = false
		player.stop()
		engine.stop()
		motionManager.stopDeviceMotionUpdates()
	}

	func update(distanceMeters: Float, bearingDegrees: Float) {
		guard running else { return }
		let heading = Float(motionManager.deviceMotion?.attitude.yaw ?? 0) * 180 / .pi
		let relativeBearing = bearingDegrees - heading
		let pan = max(-1, min(1, relativeBearing / 45))
		mixer.pan = pan
		let clampedDistance = max(0.2, min(distanceMeters, 5.0))
		let frequency = 880.0 - Double(clampedDistance) * 120.0
		let amplitude: Float = Float(max(0.03, min(0.25, 0.3 - clampedDistance * 0.04)))
		let duration = 0.06
		let frameCount = AVAudioFrameCount(duration * format.sampleRate)
		guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
		buffer.frameLength = frameCount
		let left = buffer.floatChannelData![0]
		let right = buffer.floatChannelData![1]
		for i in 0..<Int(frameCount) {
			let t = Double(i) / format.sampleRate
			let sample = Float(sin(2.0 * Double.pi * frequency * t)) * amplitude
			left[i] = sample
			right[i] = sample
		}
		if !player.isPlaying { player.play() }
		player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
	}
}
