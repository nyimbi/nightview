import SwiftUI
import MapKit

struct OutdoorGuidanceView: View {
	@Environment(AppState.self) private var appState
	@State private var destination: String = ""
	@State private var status: String = "Outdoor guidance (beta). Requires location permission."
	@State private var cues: [RouteStepCue] = []

	var body: some View {
		NavigationStack {
			VStack(alignment: .leading, spacing: 16) {
				Text(status).font(.subheadline)
				TextField("Destination", text: $destination)
					.textFieldStyle(.roundedBorder)
				Button("Plan Walking Route") { planRoute() }
					.buttonStyle(.borderedProminent)
				List(cues) { cue in
					VStack(alignment: .leading) {
						Text(cue.instruction)
						Text(String(format: "%.0f m", cue.distanceMeters)).font(.caption).foregroundStyle(.secondary)
					}
				}
				Spacer()
			}
			.padding()
			.navigationTitle("Outdoor")
		}
	}

	private func planRoute() {
		let request = MKLocalSearch.Request()
		request.naturalLanguageQuery = destination
		let search = MKLocalSearch(request: request)
		search.start { response, error in
			if let error {
				status = "Search failed: \(error.localizedDescription)"
				return
			}
			guard let item = response?.mapItems.first else {
				status = "No destination found."
				return
			}
			Task {
				do {
					let steps = try await appState.routeEngine.planRoute(to: item)
					await MainActor.run {
						cues = steps
						status = "Route planned. \(steps.count) steps."
						if let first = steps.first {
							appState.speechService.speak(first.instruction)
						}
					}
				} catch {
					await MainActor.run { status = "Route failed: \(error.localizedDescription)" }
				}
			}
		}
	}
}
