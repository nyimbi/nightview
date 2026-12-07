import SwiftUI

struct SettingsView: View {
	@Environment(AppState.self) private var appState

	var body: some View {
		@Bindable var settings = appState.settings
		Form {
			Section("Feedback") {
				Toggle("Speech", isOn: $settings.speechEnabled)
				Toggle("Haptics", isOn: $settings.hapticsEnabled)
				Toggle("Tones", isOn: $settings.tonesEnabled)
			}
			Section("Thresholds") {
				Slider(value: $settings.alertDistanceMeters, in: 0.5...3.0, step: 0.1) {
					Text("Alert distance")
				}
				Text(String(format: "Alert: %.1f m", settings.alertDistanceMeters))
				Slider(value: $settings.urgentDistanceMeters, in: 0.3...1.5, step: 0.1) {
					Text("Urgent distance")
				}
				Text(String(format: "Urgent: %.1f m", settings.urgentDistanceMeters))
			}
			Section("Display") {
				Picker("Depth style", selection: $settings.depthStyle) {
					ForEach(DepthStyle.allCases, id: \.self) { style in
						Text(style.rawValue.capitalized).tag(style)
					}
				}
				Toggle("Show confidence", isOn: $settings.showConfidence)
			}
			Section("Compute") {
				Picker("Backend", selection: $settings.computeBackend) {
					ForEach(ComputeBackend.allCases, id: \.self) { backend in
						Text(backend.rawValue.capitalized).tag(backend)
					}
				}
			}
			Section("Extensions") {
				Toggle("Acoustic hazard detection", isOn: $settings.acousticsEnabled)
				Toggle("Barometer/vertical motion", isOn: $settings.barometerEnabled)
				Toggle("Watch/headphone motion", isOn: $settings.watchEnabled)
				Toggle("TrueDepth near-field", isOn: $settings.trueDepthEnabled)
				Toggle("NFC/UWB/BLE anchors", isOn: $settings.anchorsEnabled)
				Text("Extensions are experimental and hardware-dependent. They fail safe when unavailable.")
					.font(.footnote)
			}
			Section("Safety") {
				Text("NightView is advisory only. It may miss hazards including stairs, drop-offs, glass, mirrors, thin objects, curbs, and vehicles. Do not use it as a replacement for a white cane, guide dog, orientation and mobility training, or your own judgment.")
					.font(.footnote)
			}
		}
		.navigationTitle("Settings")
	}
}
