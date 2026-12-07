import Foundation
import AVFoundation
import UIKit

final class SpeechService {
	private let synthesizer = AVSpeechSynthesizer()
	private var configured = false

	func speak(_ message: String, urgent: Bool = false) {
		guard !message.isEmpty else { return }
		configureSessionIfNeeded()
		if urgent {
			synthesizer.stopSpeaking(at: .immediate)
		} else if synthesizer.isSpeaking {
			return
		}
		let utterance = AVSpeechUtterance(string: message)
		utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.05
		synthesizer.speak(utterance)
		if UIAccessibility.isVoiceOverRunning {
			UIAccessibility.post(notification: .announcement, argument: message)
		}
	}

	func stop() {
		synthesizer.stopSpeaking(at: .immediate)
	}

	private func configureSessionIfNeeded() {
		guard !configured else { return }
		let session = AVAudioSession.sharedInstance()
		try? session.setCategory(.playback, options: [.mixWithOthers, .duckOthers])
		try? session.setActive(true)
		configured = true
	}
}
