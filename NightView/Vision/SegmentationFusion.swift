import Foundation

struct TraversabilityLabel {
	let label: String
	let traversable: Bool
}

enum SegmentationFusion {
	static func label(for className: String) -> TraversabilityLabel {
		switch className {
		case "sidewalk", "path", "floor":
			return TraversabilityLabel(label: className, traversable: true)
		case "road", "water", "grass", "stairs", "curb":
			return TraversabilityLabel(label: className, traversable: false)
		default:
			return TraversabilityLabel(label: className, traversable: false)
		}
	}
}
