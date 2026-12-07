import SwiftUI

struct PlacesView: View {
	@Environment(AppState.self) private var appState
	@State private var places: [PlaceMapMetadata] = []
	@State private var newName: String = ""
	@State private var status: String = ""

	var body: some View {
		NavigationStack {
			ZStack {
				NV.bg.ignoresSafeArea()
				List {
					Section {
						if places.isEmpty {
							VStack(alignment: .leading, spacing: 8) {
								Text("No saved places yet").font(.headline).foregroundStyle(NV.text)
								Text("Scan a room, then save it as a named place for relocalization.").font(.subheadline).foregroundStyle(NV.muted)
							}
							.listRowBackground(NV.surface)
						} else {
							ForEach(places) { place in
								HStack(spacing: 12) {
									Image(systemName: "mappin.circle.fill").foregroundStyle(NV.accent).font(.title3)
									VStack(alignment: .leading, spacing: 4) {
										Text(place.name).font(.headline).foregroundStyle(NV.text)
										Text("Coverage \(Int(place.coverageScore * 100))% · \(place.updatedAt.formatted(date: .abbreviated, time: .shortened))")
											.font(.caption).foregroundStyle(NV.muted)
									}
								}
								.padding(.vertical, 4)
								.listRowBackground(NV.surface)
							}
							.onDelete(perform: delete)
						}
					} header: { Text("Saved Places").foregroundStyle(NV.muted) }

					Section {
						TextField("Place name (e.g. My Bedroom)", text: $newName)
							.foregroundStyle(NV.text)
							.listRowBackground(NV.surface)
						Button(action: saveCurrent) {
							Label("Save Current Map", systemImage: "square.and.arrow.down")
						}
						.tint(NV.accent)
						.listRowBackground(NV.surface)
						if !status.isEmpty {
							Text(status).font(.caption).foregroundStyle(NV.muted).listRowBackground(NV.surface)
						}
					} header: { Text("Create / Manage").foregroundStyle(NV.muted) }
				}
				.scrollContentBackground(.hidden)
			}
			.navigationTitle("Places")
			.toolbarColorScheme(.dark, for: .navigationBar)
			.onAppear { places = appState.placeStore.list() }
		}
	}

	private func saveCurrent() {
		guard !newName.trimmingCharacters(in: .whitespaces).isEmpty else { status = "Enter a name."; return }
		appState.captureManager.session.getCurrentWorldMap { worldMap, error in
			DispatchQueue.main.async {
				if let error { status = "Save failed: \(error.localizedDescription)"; return }
				guard let worldMap else { status = "No world map available yet. Scan the room first."; return }
				do {
					_ = try appState.placeStore.save(worldMap: worldMap, name: newName, notes: nil)
					places = appState.placeStore.list()
					status = "Saved \(newName)."
					newName = ""
				} catch { status = "Save failed: \(error.localizedDescription)" }
			}
		}
	}

	private func delete(at offsets: IndexSet) {
		for index in offsets { try? appState.placeStore.delete(id: places[index].id) }
		places = appState.placeStore.list()
	}
}
