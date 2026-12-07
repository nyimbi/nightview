import SwiftUI

struct VisualModeView: View {
	@Environment(AppState.self) private var appState
	@State private var renderedImage: UIImage?
	@State private var centerDistance: Float?

	var body: some View {
		ZStack {
			NV.bg.ignoresSafeArea()
			VStack(spacing: 0) {
				ZStack {
					if let renderedImage {
						Image(uiImage: renderedImage)
							.resizable()
							.scaledToFit()
							.clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
							.overlay(alignment: .center) {
								ZStack {
									Circle().stroke(.white.opacity(0.9), lineWidth: 2).frame(width: 28, height: 28)
									Circle().fill(NV.accent).frame(width: 5, height: 5)
								}
							}
							.overlay { WalkableOverlayView(scene: appState.latestSceneModel) }
					} else {
						RoundedRectangle(cornerRadius: 24, style: .continuous)
							.fill(NV.surface)
							.overlay {
								VStack(spacing: 12) {
									Image(systemName: "eye.circle")
										.font(.system(size: 52))
										.foregroundStyle(NV.accent)
									Text("Visual depth view")
										.font(.title3.weight(.semibold)).foregroundStyle(NV.text)
									Text("Start scan to render LiDAR depth without a flashlight.")
										.font(.subheadline).foregroundStyle(NV.muted).multilineTextAlignment(.center)
								}
								.padding(24)
							}
					}
				}
				.padding(16)

				VStack(spacing: 14) {
					HStack {
						StatusBanner(text: appState.statusMessage)
					}
					HStack(spacing: 12) {
						DistanceBadge(distanceMeters: centerDistance)
						Spacer()
						Button(action: measureCenter) {
							Label("Measure", systemImage: "ruler")
						}
						.buttonStyle(.bordered).tint(NV.accent)
					}
					Button(action: toggleScan) {
						Label(appState.isScanning ? "Stop Scan" : "Start Scan", systemImage: appState.isScanning ? "stop.fill" : "play.fill")
							.font(.headline)
							.frame(maxWidth: .infinity)
							.padding(.vertical, 14)
					}
					.buttonStyle(.borderedProminent).tint(NV.accent).foregroundStyle(.black)
				}
				.padding(20)
				.background(NV.bg)
			}
		}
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
