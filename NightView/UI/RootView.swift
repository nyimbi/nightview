import SwiftUI

struct RootView: View {
	@Environment(AppState.self) private var appState

	var body: some View {
		@Bindable var appState = appState
		TabView(selection: $appState.selectedRoute) {
			AwarenessModeView()
				.tabItem { Label("Awareness", systemImage: "dot.radiowaves.left.and.right") }
				.tag(AppRoute.awareness)
			VisualModeView()
				.tabItem { Label("Visual", systemImage: "eye") }
				.tag(AppRoute.visual)
			PlacesView()
				.tabItem { Label("Places", systemImage: "map") }
				.tag(AppRoute.places)
			OutdoorGuidanceView()
				.tabItem { Label("Outdoor", systemImage: "location") }
				.tag(AppRoute.outdoor)
			SettingsView()
				.tabItem { Label("Settings", systemImage: "gear") }
				.tag(AppRoute.settings)
		}
		.onChange(of: appState.selectedRoute) { _, newValue in
			appState.settings.mode = newValue.rawValue
		}
		.alert("Safety Notice", isPresented: $appState.showsSafetyDisclaimer) {
			Button("I Understand", role: .cancel) {}
		} message: {
			Text("NightView provides advisory environment awareness. It may miss hazards including stairs, drop-offs, glass, mirrors, thin objects, curbs, and vehicles. Do not use it as a replacement for a white cane, guide dog, orientation and mobility training, or your own judgment.")
		}
	}
}
