import XCTest
@testable import NightView

final class PlaceMapStoreTests: XCTestCase {
	func testListEmptyWhenNoFile() throws {
		let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
		let store = PlaceMapStore(baseDirectory: dir)
		XCTAssertTrue(store.list().isEmpty)
	}

	func testRenameAndDeleteMetadata() throws {
		let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
		let store = PlaceMapStore(baseDirectory: dir)
		let now = Date()
		let meta = PlaceMapMetadata(id: UUID(), name: "Room", createdAt: now, updatedAt: now, coverageScore: 0.8, notes: nil, worldMapFilename: "x.arworldmap", version: 1)
		try store.saveMetadata([meta])
		try store.rename(id: meta.id, name: "Kitchen")
		XCTAssertEqual(store.list().first?.name, "Kitchen")
		try store.delete(id: meta.id)
		XCTAssertTrue(store.list().isEmpty)
	}
}
