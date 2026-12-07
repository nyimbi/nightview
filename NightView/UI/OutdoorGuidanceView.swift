import SwiftUI
import MapKit

struct OutdoorGuidanceView: View {
	@Environment(AppState.self) private var appState
	@State private var destination: String = ""
	@State private var status: String = "Outdoor guidance (beta). Requires location permission."
	@State private var cues: [RouteStepCue] = []

	var body: some View {
		NavigationStack {
			ZStack {
				NV.bg.ignoresSafeArea()
				ScrollView {
					VStack(alignment: .leading, spacing: 16) {
						VStack(alignment: .leading, spacing: 6) {
							Text("OUTDOOR")
								.font(.caption.weight(.bold)).tracking(2).foregroundStyle(NV.accent)
							Text("Street guidance")
								.font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(NV.text)
							Text(status).font(.subheadline).foregroundStyle(NV.muted)
						}
						.padding(.top, 8)

						HStack(spacing: 10) {
							Image(systemName: "magnifyingglass").foregroundStyle(NV.muted)
							TextField("Destination", text: $destination)
								.textInputAutocapitalization(.words)
						}
						.padding(14)
						.background(NV.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
						.overlay(RoundedRectangle(cornerRadius: 14).stroke(NV.stroke))

						Button(action: planRoute) {
							Label("Plan Walking Route", systemImage: "figure.walk")
								.font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
						}
						.buttonStyle(.borderedProminent).tint(NV.accent).foregroundStyle(.black)

						if cues.isEmpty {
							VStack(spacing: 10) {
								Image(systemName: "location.north.line").font(.system(size: 40)).foregroundStyle(NV.accent.opacity(0.8))
								Text("No route planned").font(.headline).foregroundStyle(NV.text)
								Text("Enter a destination for walking directions and spoken cues.").font(.subheadline).foregroundStyle(NV.muted).multilineTextAlignment(.center)
							}
							.frame(maxWidth: .infinity).padding(.vertical, 30)
							.background(NV.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
							.overlay(RoundedRectangle(cornerRadius: 20).stroke(NV.stroke))
						} else {
							VStack(spacing: 10) {
								ForEach(Array(cues.enumerated()), id: \.element.id) { idx, cue in
									HStack(alignment: .top, spacing: 12) {
										Text("\(idx + 1)")
											.font(.caption.weight(.bold)).foregroundStyle(.black)
											.frame(width: 24, height: 24).background(NV.accent, in: Circle())
										VStack(alignment: .leading, spacing: 4) {
											Text(cue.instruction).foregroundStyle(NV.text).font(.subheadline.weight(.medium))
											Text(String(format: "%.0f m", cue.distanceMeters)).font(.caption).foregroundStyle(NV.muted)
										}
										Spacer()
									}
									.padding(14)
									.background(NV.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
									.overlay(RoundedRectangle(cornerRadius: 14).stroke(NV.stroke))
								}
							}
						}
					}
					.padding(20)
				}
			}
			.navigationTitle("Outdoor")
			.toolbarColorScheme(.dark, for: .navigationBar)
		}
	}

	private func planRoute() {
		let request = MKLocalSearch.Request()
		request.naturalLanguageQuery = destination
		let search = MKLocalSearch(request: request)
		search.start { response, error in
			if let error { status = "Search failed: \(error.localizedDescription)"; return }
			guard let item = response?.mapItems.first else { status = "No destination found."; return }
			Task {
				do {
					let steps = try await appState.routeEngine.planRoute(to: item)
					await MainActor.run {
						cues = steps
						status = "Route planned. \(steps.count) steps."
						if let first = steps.first { appState.speechService.speak(first.instruction) }
					}
				} catch {
					await MainActor.run { status = "Route failed: \(error.localizedDescription)" }
				}
			}
		}
	}
}
