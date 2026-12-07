import SwiftUI
import ARKit

@main
struct NightViewApp: App {
	@State private var appState = AppState()

	var body: some Scene {
		WindowGroup {
			RootView()
				.environment(appState)
				.task {
					appState.lidarSupported = ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth)
					appState.cameraAuthorized = await CameraAuthorization.request()
				}
		}
	}
}
