import Foundation

final class WaypointGraph {
	func neighbors(of nodeID: UUID, in map: TopologicalMap) -> [WaypointEdge] {
		map.edges.filter { $0.traversable && ($0.from == nodeID || $0.to == nodeID) }
	}
}
