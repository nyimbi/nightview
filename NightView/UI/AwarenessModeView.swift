import SwiftUI

struct AwarenessModeView: View {
	@Environment(AppState.self) private var appState

	var body: some View {
		VStack(spacing: 16) {
			StatusBanner(text: appState.statusMessage)
			Spacer()
			if let scene = appState.latestSceneModel {
				VStack(spacing: 12) {
					ForEach(scene.zones, id: \.zone) { zone in
						HStack {
							Text(zone.zone.rawValue.capitalized)
							Spacer()
							Text(zone.nearestMeters.map { String(format: "%.2f m", $0) } ?? "Clear")
						}
						.font(.title3)
						.accessibilityElement(children: .combine)
					}
					if let direction = scene.suggestedDirection {
						Text("Suggested direction: \(direction.label)")
							.font(.headline)
					}
				}
				.padding()
			} else {
				Text("No scan data yet")
					.foregroundStyle(.secondary)
			}
			Spacer()
			Button(appState.isScanning ? "Stop Scan" : "Start Scan") {
				toggleScan()
			}
			.buttonStyle(.borderedProminent)
			.accessibilityHint("Starts or stops LiDAR scanning")

			Button("Read Surroundings") {
				readSurroundings()
			}
			.buttonStyle(.bordered)
			.accessibilityHint("Speaks the current surroundings summary")
			Spacer()
		}
		.padding()
		.navigationTitle("Awareness")
	}

	private func toggleScan() {
		if appState.isScanning {
			appState.captureManager.pause()
			appState.stopExtensions()
			appState.isScanning = false
			appState.statusMessage = "Paused"
			appState.speechService.speak("Scanning paused")
		} else {
			appState.statusMessage = "Scanning"
			appState.isScanning = true
			appState.captureManager.onFrame = { snapshot in
				let result = appState.sceneAnalyzer.analyze(snapshot: snapshot)
				let merged = result.model
				DispatchQueue.main.async {
					appState.latestSceneModel = merged
					let events = appState.feedbackEngine.evaluate(scene: merged)
					for event in events {
						if !event.message.isEmpty {
							appState.speechService.speak(event.message, urgent: event.isUrgent)
						}
						if let haptic = event.haptic, appState.settings.hapticsEnabled {
							appState.hapticService.play(haptic)
						}
					}
					if let hazard = result.hazards.min(by: { $0.predictedDistanceMeters < $1.predictedDistanceMeters }), hazard.predictedDistanceMeters < 2.0 {
						appState.speechService.speak("\(hazard.label.capitalized) approaching, \(String(format: "%.1f", hazard.predictedDistanceMeters)) meters")
					}
				}
			}
			appState.captureManager.start()
			appState.hapticService.start()
			appState.startExtensions()
			appState.speechService.speak("Scanning started. Point phone ahead.")
		}
	}

	private func readSurroundings() {
		guard let scene = appState.latestSceneModel else {
			appState.speechService.speak("No scan data yet")
			return
		}
		appState.speechService.speak(appState.feedbackEngine.summary(for: scene))
	}
}
