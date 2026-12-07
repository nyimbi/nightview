import SwiftUI

struct PlacesView: View {
	@Environment(AppState.self) private var appState
	@State private var places: [PlaceMapMetadata] = []
	@State private var newName: String = ""
	@State private var status: String = ""

	var body: some View {
		NavigationStack {
			List {
				Section("Saved Places") {
					ForEach(places) { place in
						VStack(alignment: .leading) {
							Text(place.name).font(.headline)
							Text("Coverage: \(Int(place.coverageScore * 100))%")
								.font(.caption)
								.foregroundStyle(.secondary)
						}
					}
					.onDelete(perform: delete)
				}
				Section("Create / Manage") {
					TextField("Place name", text: $newName)
					Button("Save Current Map") { saveCurrent() }
					Text(status).font(.caption).foregroundStyle(.secondary)
				}
			}
			.navigationTitle("Places")
			.onAppear { places = appState.placeStore.list() }
		}
	}

	private func saveCurrent() {
		guard !newName.trimmingCharacters(in: .whitespaces).isEmpty else {
			status = "Enter a name."
			return
		}
		appState.captureManager.session.getCurrentWorldMap { worldMap, error in
			DispatchQueue.main.async {
				if let error {
					status = "Save failed: \(error.localizedDescription)"
					return
				}
				guard let worldMap else {
					status = "No world map available yet. Scan the room first."
					return
				}
				do {
					_ = try appState.placeStore.save(worldMap: worldMap, name: newName, notes: nil)
					places = appState.placeStore.list()
					status = "Saved \(newName)."
					newName = ""
				} catch {
					status = "Save failed: \(error.localizedDescription)"
				}
			}
		}
	}

	private func delete(at offsets: IndexSet) {
		for index in offsets {
			let place = places[index]
			try? appState.placeStore.delete(id: place.id)
		}
		places = appState.placeStore.list()
	}
}
