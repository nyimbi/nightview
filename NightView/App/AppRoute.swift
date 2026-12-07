import Foundation

enum AppRoute: String, CaseIterable, Identifiable {
	case awareness
	case visual
	case places
	case outdoor
	case settings

	var id: String { rawValue }

	var title: String {
		switch self {
		case .awareness: return "Awareness"
		case .visual: return "Visual"
		case .places: return "Places"
		case .outdoor: return "Outdoor"
		case .settings: return "Settings"
		}
	}
}
