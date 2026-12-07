import Foundation
import simd

final class IndoorRoutePlanner {
	func shortestPath(from start: UUID, to goal: UUID, map: TopologicalMap) -> [UUID] {
		var distances: [UUID: Float] = [start: 0]
		var previous: [UUID: UUID] = [:]
		var queue: Set<UUID> = Set(map.nodes.map(\.id))

		while !queue.isEmpty {
			guard let current = queue.min(by: { (distances[$0] ?? .infinity) < (distances[$1] ?? .infinity) }) else { break }
			queue.remove(current)
			if current == goal { break }
			for edge in map.edges where edge.traversable && (edge.from == current || edge.to == current) {
				let neighbor = edge.from == current ? edge.to : edge.from
				guard queue.contains(neighbor),
					  let currentNode = map.nodes.first(where: { $0.id == current }),
					  let neighborNode = map.nodes.first(where: { $0.id == neighbor }) else { continue }
				let dx = currentNode.x - neighborNode.x
				let dy = currentNode.y - neighborNode.y
				let dz = currentNode.z - neighborNode.z
				let distance = sqrt(dx*dx + dy*dy + dz*dz)
				let classWeight: Float = edge.traversabilityClass == .smooth ? 1.0 : 1.3
				let cost = distance * classWeight * (1.0 / max(edge.clearanceScore, 0.1))
				let alt = (distances[current] ?? .infinity) + cost
				if alt < (distances[neighbor] ?? .infinity) {
					distances[neighbor] = alt
					previous[neighbor] = current
				}
			}
		}

		var path: [UUID] = []
		var current: UUID? = goal
		while let c = current {
			path.insert(c, at: 0)
			current = previous[c]
			if c == start { break }
		}
		return path.first == start ? path : []
	}
}
