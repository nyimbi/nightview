import Foundation
import ARKit

final class PlaceMapStore {
	private let fileManager = FileManager.default
	private let directory: URL
	private let metadataURL: URL

	init(baseDirectory: URL? = nil) {
		let base = baseDirectory ?? fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
		directory = base.appendingPathComponent("NightView/Maps", isDirectory: true)
		metadataURL = directory.appendingPathComponent("places.json")
		try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
	}

	func list() -> [PlaceMapMetadata] {
		guard let data = try? Data(contentsOf: metadataURL) else { return [] }
		return (try? JSONDecoder().decode([PlaceMapMetadata].self, from: data)) ?? []
	}

	func saveMetadata(_ items: [PlaceMapMetadata]) throws {
		let data = try JSONEncoder().encode(items)
		try data.write(to: metadataURL, options: .atomic)
	}

	func save(worldMap: ARWorldMap, name: String, notes: String?) throws -> PlaceMapMetadata {
		let id = UUID()
		let filename = "\(id.uuidString).arworldmap"
		let url = directory.appendingPathComponent(filename)
		let data = try NSKeyedArchiver.archivedData(withRootObject: worldMap, requiringSecureCoding: true)
		try data.write(to: url, options: .atomic)
		let now = Date()
		let meta = PlaceMapMetadata(id: id, name: name, createdAt: now, updatedAt: now, coverageScore: min(Float(worldMap.rawFeaturePoints.points.count) / 5000.0, 1), notes: notes, worldMapFilename: filename, version: 1)
		var items = list()
		items.append(meta)
		try saveMetadata(items)
		return meta
	}

	func loadWorldMap(for meta: PlaceMapMetadata) throws -> ARWorldMap {
		let url = directory.appendingPathComponent(meta.worldMapFilename)
		let data = try Data(contentsOf: url)
		guard let map = try NSKeyedUnarchiver.unarchivedObject(ofClass: ARWorldMap.self, from: data) else {
			throw NSError(domain: "NightView", code: 2, userInfo: [NSLocalizedDescriptionKey: "Map file corrupted"])
		}
		return map
	}

	func rename(id: UUID, name: String) throws {
		var items = list()
		guard let index = items.firstIndex(where: { $0.id == id }) else { return }
		items[index].name = name
		items[index].updatedAt = Date()
		try saveMetadata(items)
	}

	func delete(id: UUID) throws {
		var items = list()
		guard let index = items.firstIndex(where: { $0.id == id }) else { return }
		let meta = items[index]
		let url = directory.appendingPathComponent(meta.worldMapFilename)
		try? fileManager.removeItem(at: url)
		items.remove(at: index)
		try saveMetadata(items)
	}
}
