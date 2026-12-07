import Foundation
import Observation

@Observable
final class AppState {
	let settings: UserSettings
	let captureManager = ARSessionManager()
	let speechService = SpeechService()
	let hapticService = HapticService()
	let toneService = ToneService()
	let feedbackEngine = FeedbackPolicyEngine()
	let obstacleAnalyzer = ObstacleAnalyzer()
	let walkableEstimator = WalkableSpaceEstimator()
	let sceneAnalyzer = SceneAnalyzer()
	let placeStore = PlaceMapStore()
	let relocalizationService = RelocalizationService()
	let locationService = LocationService()
	let routeEngine = RouteGuidanceEngine()

	var selectedRoute: AppRoute = .awareness
	var isScanning = false
	var latestSceneModel: SceneModel?
	var statusMessage: String = "Ready"
	var cameraAuthorized = false
	var lidarSupported = false
	var showsSafetyDisclaimer = true

	init(settings: UserSettings = UserSettings()) {
		self.settings = settings
		self.selectedRoute = AppRoute(rawValue: settings.mode) ?? .awareness
	}
}