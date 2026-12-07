import SwiftUI

struct AwarenessModeView: View {
	@Environment(AppState.self) private var appState

	var body: some View {
		ZStack {
			background
			ScrollView(showsIndicators: false) {
				VStack(alignment: .leading, spacing: 18) {
					header
					hero
					if let scene = appState.latestSceneModel {
						zoneCards(scene: scene)
						directionCard(scene: scene)
					} else {
						emptyState
					}
					controls
				}
				.padding(.horizontal, 20)
				.padding(.top, 10)
				.padding(.bottom, 28)
			}
		}
		.toolbar(.hidden, for: .navigationBar)
	}

	private var background: some View {
		ZStack {
			NV.bg.ignoresSafeArea()
			Circle()
				.fill(NV.accent.opacity(0.18))
				.frame(width: 320, height: 320)
				.blur(radius: 90)
				.offset(x: 120, y: -220)
			Circle()
				.fill(NV.accent2.opacity(0.12))
				.frame(width: 260, height: 260)
				.blur(radius: 80)
				.offset(x: -140, y: 260)
		}
	}

	private var header: some View {
		HStack(alignment: .top) {
			VStack(alignment: .leading, spacing: 6) {
				Text("NIGHTVIEW")
					.font(.caption.weight(.bold))
					.tracking(2.4)
					.foregroundStyle(NV.accent)
				Text("Awareness")
					.font(.system(size: 36, weight: .bold, design: .rounded))
					.foregroundStyle(NV.text)
			}
			Spacer()
			HStack(spacing: 8) {
				Circle().fill(appState.isScanning ? NV.accent : Color.white.opacity(0.25)).frame(width: 8, height: 8)
					.shadow(color: appState.isScanning ? NV.accent : .clear, radius: 8)
				Text(appState.isScanning ? "Live" : "Ready")
					.font(.caption.weight(.semibold))
					.foregroundStyle(NV.muted)
			}
			.padding(.horizontal, 12).padding(.vertical, 8)
			.background(NV.surface, in: Capsule())
			.overlay(Capsule().stroke(NV.stroke))
		}
		.padding(.top, 8)
	}

	private var hero: some View {
		VStack(alignment: .leading, spacing: 16) {
			HStack(alignment: .center, spacing: 16) {
				ZStack {
					Circle().stroke(NV.stroke, lineWidth: 1).frame(width: 84, height: 84)
					Circle().stroke(NV.accent.opacity(0.35), lineWidth: 8).frame(width: 84, height: 84)
					Image(systemName: appState.isScanning ? "dot.radiowaves.left.and.right" : "viewfinder")
						.font(.system(size: 28, weight: .semibold))
						.foregroundStyle(NV.accent)
				}
				VStack(alignment: .leading, spacing: 6) {
					Text(appState.isScanning ? "Scanning surroundings" : "Point ahead and scan")
						.font(.title3.weight(.semibold))
						.foregroundStyle(NV.text)
					Text(appState.statusMessage)
						.font(.subheadline)
						.foregroundStyle(NV.muted)
						.lineLimit(2)
				}
				Spacer()
			}
			Text("Advisory only. Not a replacement for a cane, guide dog, or your judgment.")
				.font(.caption)
				.foregroundStyle(NV.muted)
		}
		.padding(20)
		.background(
			LinearGradient(colors: [Color.white.opacity(0.10), Color.white.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing),
			in: RoundedRectangle(cornerRadius: 28, style: .continuous)
		)
		.overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(NV.stroke))
	}

	private var emptyState: some View {
		VStack(spacing: 10) {
			Text("No scan data yet")
				.font(.headline).foregroundStyle(NV.text)
			Text("Start a scan to get left/center/right distance cues and a suggested direction.")
				.font(.subheadline).foregroundStyle(NV.muted).multilineTextAlignment(.center)
		}
		.frame(maxWidth: .infinity)
		.padding(24)
		.background(NV.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: 24).stroke(NV.stroke))
	}

	private func zoneCards(scene: SceneModel) -> some View {
		VStack(alignment: .leading, spacing: 12) {
			Text("DISTANCE")
				.font(.caption2.weight(.bold)).tracking(1.6).foregroundStyle(NV.muted)
			HStack(spacing: 12) {
				ForEach(scene.zones, id: \.zone) { zone in
					VStack(alignment: .leading, spacing: 8) {
						Text(zone.zone.rawValue.uppercased())
							.font(.caption2.weight(.bold)).tracking(1.1).foregroundStyle(NV.muted)
						Text(zone.nearestMeters.map { String(format: "%.1f", $0) } ?? "—")
							.font(.system(size: 30, weight: .bold, design: .rounded))
							.foregroundStyle(color(for: zone))
						Text(zone.nearestMeters == nil ? "Clear" : "meters")
							.font(.caption).foregroundStyle(NV.muted)
					}
					.frame(maxWidth: .infinity, alignment: .leading)
					.padding(16)
					.background(NV.surfaceSolid, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
					.overlay(
						RoundedRectangle(cornerRadius: 20, style: .continuous)
							.stroke(color(for: zone).opacity(0.28), lineWidth: 1)
					)
				}
			}
		}
	}

	private func directionCard(scene: SceneModel) -> some View {
		HStack(spacing: 14) {
			ZStack {
				RoundedRectangle(cornerRadius: 14, style: .continuous).fill(NV.accent.opacity(0.14)).frame(width: 48, height: 48)
				Image(systemName: icon(for: scene.suggestedDirection?.label))
					.font(.title3.weight(.semibold)).foregroundStyle(NV.accent)
			}
			VStack(alignment: .leading, spacing: 4) {
				Text("Suggested direction").font(.caption).foregroundStyle(NV.muted)
				Text(scene.suggestedDirection?.label.capitalized ?? "Hold / scan")
					.font(.title3.weight(.semibold)).foregroundStyle(NV.text)
			}
			Spacer()
			if scene.lidarDegraded {
				Label("Degraded", systemImage: "exclamationmark.triangle.fill")
					.font(.caption.weight(.semibold)).foregroundStyle(NV.warn)
			}
		}
		.padding(18)
		.background(NV.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: 22).stroke(NV.stroke))
	}

	private var controls: some View {
		VStack(spacing: 12) {
			Button(action: toggleScan) {
				HStack(spacing: 10) {
					Image(systemName: appState.isScanning ? "stop.fill" : "play.fill")
					Text(appState.isScanning ? "Stop Scan" : "Start Scan")
				}
				.font(.headline.weight(.semibold))
				.frame(maxWidth: .infinity)
				.padding(.vertical, 16)
				.background(appState.isScanning ? Color.white.opacity(0.12) : NV.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
				.foregroundStyle(appState.isScanning ? NV.text : Color.black)
			}
			.buttonStyle(.plain)
			.accessibilityHint("Starts or stops LiDAR scanning")

			Button(action: readSurroundings) {
				Label("Read Surroundings", systemImage: "speaker.wave.2.fill")
					.font(.headline)
					.frame(maxWidth: .infinity)
					.padding(.vertical, 15)
					.background(NV.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
					.overlay(RoundedRectangle(cornerRadius: 18).stroke(NV.stroke))
					.foregroundStyle(NV.text)
			}
			.buttonStyle(.plain)
			.accessibilityHint("Speaks the current surroundings summary")
		}
		.padding(.top, 4)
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
