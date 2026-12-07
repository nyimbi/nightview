import Foundation
import CoreMotion

final class BarometerService {
	private let altimeter = CMAltimeter()
	private(set) var latestRelativeAltitudeMeters: Double?

	func start(onUpdate: @escaping (Double) -> Void) {
		guard CMAltimeter.isRelativeAltitudeAvailable() else { return }
		altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
			guard let value = data?.relativeAltitude.doubleValue else { return }
			self?.latestRelativeAltitudeMeters = value
			onUpdate(value)
		}
	}

	func stop() {
		altimeter.stopRelativeAltitudeUpdates()
	}
}
