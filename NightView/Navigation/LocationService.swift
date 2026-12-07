import Foundation
import CoreLocation

final class LocationService: NSObject, CLLocationManagerDelegate {
	private let manager = CLLocationManager()
	var onLocation: ((CLLocation) -> Void)?
	var onHeading: ((CLHeading) -> Void)?
	var onError: ((Error) -> Void)?

	override init() {
		super.init()
		manager.delegate = self
		manager.desiredAccuracy = kCLLocationAccuracyBest
	}

	func requestAuthorization() {
		manager.requestWhenInUseAuthorization()
	}

	func start() {
		manager.startUpdatingLocation()
		manager.startUpdatingHeading()
	}

	func stop() {
		manager.stopUpdatingLocation()
		manager.stopUpdatingHeading()
	}

	func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
		guard let location = locations.last else { return }
		onLocation?(location)
	}

	func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
		onHeading?(newHeading)
	}

	func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
		onError?(error)
	}
}
