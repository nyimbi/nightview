import SwiftUI

struct AwarenessModeView: View {
	@Environment(AppState.self) private var appState

	var body: some View {
		ZStack {
			NV.bg.ignoresSafeArea()
			ScrollView {
				VStack(alignment: .leading, spacing: 20) {
					header
					StatusBanner(text: appState.statusMessage)

					if let scene = appState.latestSceneModel {
						zoneCards(scene: scene)
						directionCard(scene: scene)
					} else {
						emptyState
					}

					controls
				}
				.padding(20)
				.padding(.bottom, 20)
			}
		}
		.navigationTitle("Awareness")
		.toolbarColorScheme(.dark, for: .navigationBar)
	}

	private var header: some View {
		VStack(alignment: .leading, spacing: 6) {
			Text("NIGHTVIEW")
				.font(.caption.weight(.bold))
				.tracking(2.2)
				.foregroundStyle(NV.accent)
			Text("Sense what's ahead.")
				.font(.system(size: 34, weight: .bold, design: .rounded))
				.foregroundStyle(NV.text)
			Text("LiDAR-powered awareness for dark spaces. Advisory only.")
				.font(.subheadline)
				.foregroundStyle(NV.muted)
		}
		.padding(.top, 8)
	}

	private var emptyState: some View {
		VStack(spacing: 14) {
			Image(systemName: "viewfinder.circle")
				.font(.system(size: 54))
				.foregroundStyle(NV.accent)
				.shadow(color: NV.accent.opacity(0.35), radius: 18)
			Text("No scan data yet")
				.font(.title3.weight(.semibold))
				.foregroundStyle(NV.text)
			Text("Point your iPhone ahead and start scanning to hear and feel what’s nearby.")
				.font(.subheadline)
				.foregroundStyle(NV.muted)
				.multilineTextAlignment(.center)
		}
		.frame(maxWidth: .infinity)
		.padding(.vertical, 36)
		.padding(.horizontal, 20)
		.background(NV.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: 24).stroke(NV.stroke))
	}

	private func zoneCards(scene: SceneModel) -> some View {
		HStack(spacing: 12) {
			ForEach(scene.zones, id: \.zone) { zone in
				VStack(alignment: .leading, spacing: 10) {
					Text(zone.zone.rawValue.uppercased())
						.font(.caption2.weight(.bold))
						.tracking(1.2)
						.foregroundStyle(NV.muted)
					Text(zone.nearestMeters.map { String(format: "%.1f m", $0) } ?? "Clear")
						.font(.system(size: 28, weight: .bold, design: .rounded))
						.foregroundStyle(color(for: zone))
						.minimumScaleFactor(0.7)
					Text(zone.traversability.rawValue.capitalized)
						.font(.caption)
						.foregroundStyle(NV.muted)
				}
				.frame(maxWidth: .infinity, alignment: .leading)
				.padding(14)
				.background(NV.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
				.overlay(RoundedRectangle(cornerRadius: 18).stroke(color(for: zone).opacity(0.25)))
			}
		}
	}

	private func directionCard(scene: SceneModel) -> some View {
		HStack(spacing: 14) {
			Image(systemName: icon(for: scene.suggestedDirection?.label))
				.font(.title2.weight(.semibold))
				.foregroundStyle(NV.accent)
				.frame(width: 44, height: 44)
				.background(NV.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
			VStack(alignment: .leading, spacing: 4) {
				Text("Suggested direction")
					.font(.caption)
					.foregroundStyle(NV.muted)
				Text(scene.suggestedDirection?.label.capitalized ?? "Hold / scan")
					.font(.title3.weight(.semibold))
					.foregroundStyle(NV.text)
			}
			Spacer()
			if scene.lidarDegraded {
				Label("Degraded", systemImage: "exclamationmark.triangle.fill")
					.font(.caption.weight(.semibold))
					.foregroundStyle(NV.warn)
			}
		}
		.padding(16)
		.background(NV.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: 18).stroke(NV.stroke))
	}

	private var controls: some View {
		VStack(spacing: 12) {
			Button(action: toggleScan) {
				Label(appState.isScanning ? "Stop Scan" : "Start Scan", systemImage: appState.isScanning ? "stop.fill" : "play.fill")
					.font(.headline)
					.frame(maxWidth: .infinity)
					.padding(.vertical, 16)
			}
			.buttonStyle(.borderedProminent)
			.tint(NV.accent)
			.foregroundStyle(.black)
			.accessibilityHint("Starts or stops LiDAR scanning")

			Button(action: readSurroundings) {
				Label("Read Surroundings", systemImage: "speaker.wave.2.fill")
					.font(.headline)
					.frame(maxWidth: .infinity)
					.padding(.vertical, 14)
			}
			.buttonStyle(.bordered)
			.tint(NV.accent)
			.accessibilityHint("Speaks the current surroundings summary")
		}
	}

	private func color(for zone: ZoneDistance) -> Color {
		guard let meters = zone.nearestMeters else { return NV.accent }
		if meters < 0.8 { return NV.danger }
		if meters < 1.5 { return NV.warn }
		return NV.accent
	}

	private func icon(for label: String?) -> String {
		switch label {
		case "left": return "arrow.turn.up.left"
		case "right": return "arrow.turn.up.right"
		default: return "arrow.up"
		}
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
