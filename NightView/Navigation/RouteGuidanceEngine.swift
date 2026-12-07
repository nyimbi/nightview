import Foundation
import MapKit

final class RouteGuidanceEngine {
	private(set) var steps: [RouteStepCue] = []
	private(set) var currentStepIndex: Int = 0

	func planRoute(to destination: MKMapItem, from source: MKMapItem = .forCurrentLocation()) async throws -> [RouteStepCue] {
		let request = MKDirections.Request()
		request.source = source
		request.destination = destination
		request.transportType = .walking
		let directions = MKDirections(request: request)
		let response = try await directions.calculate()
		guard let route = response.routes.first else { return [] }
		steps = route.steps.filter { !$0.instructions.isEmpty }.map {
			RouteStepCue(id: UUID(), instruction: $0.instructions, distanceMeters: $0.distance, isTurn: true)
		}
		currentStepIndex = 0
		return steps
	}

	func nextCue(locationAccuracyMeters: Double) -> RouteState {
		let cue = steps.indices.contains(currentStepIndex) ? steps[currentStepIndex] : nil
		let remaining = steps.dropFirst(currentStepIndex).reduce(0.0) { $0 + $1.distanceMeters }
		return RouteState(
			destinationName: "Destination",
			nextCue: cue,
			remainingMeters: remaining,
			locationAccuracyMeters: locationAccuracyMeters,
			isLocationReliable: locationAccuracyMeters <= 20
		)
	}

	func advanceIfNeeded(distanceToNextMeters: Double) {
		guard distanceToNextMeters < 10, currentStepIndex < steps.count else { return }
		currentStepIndex += 1
	}
}
