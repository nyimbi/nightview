import Foundation
#if canImport(NearbyInteraction)
import NearbyInteraction
#endif

final class UWBRangingService: NSObject {
	var onDistance: ((Float) -> Void)?

	func isAvailable() -> Bool {
		#if canImport(NearbyInteraction)
		if #available(iOS 14.0, *) { return NISession.isSupported }
		#endif
		return false
	}
}
