import SwiftUI

struct VisualModeView: View {
	@Environment(AppState.self) private var appState
	@State private var renderedImage: UIImage?
	@State private var centerDistance: Float?

	var body: some View {
		ZStack {
			NV.bg.ignoresSafeArea()
			ScrollView(showsIndicators: false) {
				VStack(alignment: .leading, spacing: 16) {
					header
					ZStack {
						if let renderedImage {
							Image(uiImage: renderedImage)
								.resizable()
								.scaledToFit()
								.clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
								.overlay(alignment: .center) {
									ZStack {
										Circle().stroke(.white.opacity(0.9), lineWidth: 1.5).frame(width: 30, height: 30)
										Circle().fill(NV.accent).frame(width: 5, height: 5)
									}
								}
								.overlay { WalkableOverlayView(scene: appState.latestSceneModel) }
								.overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.white.opacity(0.12)))
						} else {
							RoundedRectangle(cornerRadius: 28, style: .continuous)
								.fill(LinearGradient(colors: [Color.white.opacity(0.08), Color.white.opacity(0.03)], startPoint: .topLeading, endPoint: .bottomTrailing))
								.frame(height: 360)
								.overlay {
									VStack(spacing: 12) {
										Image(systemName: "eye.circle")
											.font(.system(size: 56, weight: .light))
											.foregroundStyle(NV.accent)
										Text("Depth view").font(.title3.weight(.semibold)).foregroundStyle(NV.text)
										Text("Start scan to render LiDAR depth without a flashlight.")
											.font(.subheadline).foregroundStyle(NV.muted).multilineTextAlignment(.center).padding(.horizontal, 24)
									}
								}
								.overlay(RoundedRectangle(cornerRadius: 28).stroke(NV.stroke))
						}
					}
					HStack(spacing: 12) {
						DistanceBadge(distanceMeters: centerDistance)
						Spacer()
						Button(action: measureCenter) {
							Label("Measure", systemImage: "ruler")
								.font(.subheadline.weight(.semibold))
						}
						.buttonStyle(.bordered).tint(NV.accent)
					}
					StatusBanner(text: appState.statusMessage)
					Button(action: toggleScan) {
						Label(appState.isScanning ? "Stop Scan" : "Start Scan", systemImage: appState.isScanning ? "stop.fill" : "play.fill")
							.font(.headline.weight(.semibold))
							.frame(maxWidth: .infinity)
							.padding(.vertical, 16)
							.background(appState.isScanning ? Color.white.opacity(0.12) : NV.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
							.foregroundStyle(appState.isScanning ? NV.text : .black)
					}
					.buttonStyle(.plain)
				}
				.padding(20)
			}
		}
		.toolbar(.hidden, for: .navigationBar)
	}

	private var header: some View {
		VStack(alignment: .leading, spacing: 6) {
			Text("VISUAL")
				.font(.caption.weight(.bold)).tracking(2.4).foregroundStyle(NV.accent)
			Text("Depth view")
				.font(.system(size: 36, weight: .bold, design: .rounded)).foregroundStyle(NV.text)
			Text("See room geometry in low light.")
				.font(.subheadline).foregroundStyle(NV.muted)
		}
		.padding(.top, 8)
	}

	private func toggleScan() {
		if appState.isScanning {
			appState.captureManager.pause()
			appState.isScanning = false
			appState.statusMessage = "Paused"
		} else {
			appState.statusMessage = "Scanning"
			appState.isScanning = true
			let renderer = DepthRenderer()
			appState.captureManager.onFrame = { snapshot in
				let image = renderer.render(depthMap: snapshot.depthMap, style: appState.settings.depthStyle)
				let center = DepthSampler.depthAtNormalizedPoint(snapshot.depthMap, x: 0.5, y: 0.5)
				let result = appState.sceneAnalyzer.analyze(snapshot: snapshot)
				let merged = result.model
				DispatchQueue.main.async {
					renderedImage = image
					centerDistance = center
					appState.latestSceneModel = merged
				}
			}
			appState.captureManager.start()
		}
	}

	private func measureCenter() {
		guard let centerDistance else { return }
		appState.statusMessage = String(format: "Center distance: %.2f m", centerDistance)
	}
}
