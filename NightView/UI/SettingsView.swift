import SwiftUI

struct SettingsView: View {
	@Environment(AppState.self) private var appState

	var body: some View {
		@Bindable var settings = appState.settings
		NavigationStack {
			ZStack {
				NV.bg.ignoresSafeArea()
				Form {
					Section { 
						Toggle("Speech", isOn: $settings.speechEnabled)
						Toggle("Haptics", isOn: $settings.hapticsEnabled)
						Toggle("Tones", isOn: $settings.tonesEnabled)
					} header: { Text("Feedback") } footer: { Text("Non-visual cues for awareness mode.") }

					Section {
						VStack(alignment: .leading) {
							Text("Alert distance: \(String(format: "%.1f m", settings.alertDistanceMeters))").foregroundStyle(NV.text)
							Slider(value: $settings.alertDistanceMeters, in: 0.5...3.0, step: 0.1)
						}
						VStack(alignment: .leading) {
							Text("Urgent distance: \(String(format: "%.1f m", settings.urgentDistanceMeters))").foregroundStyle(NV.text)
							Slider(value: $settings.urgentDistanceMeters, in: 0.3...1.5, step: 0.1)
						}
					} header: { Text("Thresholds") }

					Section("Display") {
						Picker("Depth style", selection: $settings.depthStyle) {
							ForEach(DepthStyle.allCases, id: \.self) { style in
								Text(style.rawValue.capitalized).tag(style)
							}
						}
						Toggle("Show confidence", isOn: $settings.showConfidence)
					}

					Section {
						Picker("Backend", selection: $settings.computeBackend) {
							ForEach(ComputeBackend.allCases, id: \.self) { backend in
								Text(backend.rawValue.capitalized).tag(backend)
							}
						}
					} header: { Text("Compute") } footer: { Text("Metal is used when available; Accelerate is the safe fallback.") }

					Section {
						Toggle("Acoustic hazard detection", isOn: $settings.acousticsEnabled)
						Toggle("Barometer/vertical motion", isOn: $settings.barometerEnabled)
						Toggle("Watch/headphone motion", isOn: $settings.watchEnabled)
						Toggle("TrueDepth near-field", isOn: $settings.trueDepthEnabled)
						Toggle("NFC/UWB/BLE anchors", isOn: $settings.anchorsEnabled)
					} header: { Text("Extensions") } footer: { Text("Experimental and hardware-dependent. They fail safe when unavailable.") }

					Section {
						Label("NightView is advisory only. It may miss stairs, drop-offs, glass, mirrors, thin objects, curbs, and vehicles.", systemImage: "exclamationmark.triangle.fill")
							.font(.footnote)
							.foregroundStyle(NV.warn)
					} header: { Text("Safety") }
				}
				.scrollContentBackground(.hidden)
			}
			.navigationTitle("Settings")
			.toolbarColorScheme(.dark, for: .navigationBar)
		}
		.tint(NV.accent)
	}
}
