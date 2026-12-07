import SwiftUI

struct VisualModeView: View {
	@Environment(AppState.self) private var appState
	@State private var renderedImage: UIImage?
	@State private var centerDistance: Float?

	var body: some View {
		ZStack {
			Color.black.ignoresSafeArea()
			if let renderedImage {
				Image(uiImage: renderedImage)
					.resizable()
					.scaledToFit()
					.overlay(alignment: .center) {
						Circle().stroke(.white, lineWidth: 2).frame(width: 24, height: 24)
					}
					.overlay {
						WalkableOverlayView(scene: appState.latestSceneModel)
					}
			} else {
				Text("Start scan to view depth")
					.foregroundStyle(.white)
			}

			VStack {
				StatusBanner(text: appState.statusMessage)
				HStack {
					DistanceBadge(distanceMeters: centerDistance)
					Spacer()
				}
				.padding()
				Spacer()
				HStack {
					Button(appState.isScanning ? "Stop" : "Start") { toggleScan() }
						.buttonStyle(.borderedProminent)
					Button("Measure Center") { measureCenter() }
						.buttonStyle(.bordered)
				}
				.padding()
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
