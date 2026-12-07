import Foundation
#if canImport(CoreBluetooth)
import CoreBluetooth
#endif

final class BLEBeaconService: NSObject {
	func isAvailable() -> Bool {
		#if canImport(CoreBluetooth)
		return true
		#else
		return false
		#endif
	}
}
