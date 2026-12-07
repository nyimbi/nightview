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
	let audioCaptureService = AudioCaptureService()
	let barometerService = BarometerService()
	let verticalMotionEstimator = VerticalMotionEstimator()
	let watchHapticsService = WatchHapticsService()
	let headphoneMotionService = HeadphoneMotionService()
	let trueDepthService = TrueDepthCaptureService()
	let nfcService = NFCLocalizationService()
	let uwbService = UWBRangingService()
	let bleService = BLEBeaconService()

	var selectedRoute: AppRoute = .awareness
	var isScanning = false
	var latestSceneModel: SceneModel?
	var statusMessage: String = "Ready"
	var cameraAuthorized = false
	var lidarSupported = false
	var showsSafetyDisclaimer = true
	var nearFieldDistanceMeters: Float?
	var depthSourceKind: DepthSourceKind { lidarSupported ? .lidar : .monocular }

	init(settings: UserSettings = UserSettings()) {
		self.settings = settings
		self.selectedRoute = AppRoute(rawValue: settings.mode) ?? .awareness
	}

	func startExtensions() {
		if settings.acousticsEnabled {
			try? audioCaptureService.start()
			audioCaptureService.onEvidence = { [weak self] evidence in
				self?.sceneAnalyzer.sensorFusion.publish(evidence)
			}
		}
		if settings.barometerEnabled {
			barometerService.start { [weak self] altitude in
				guard let self else { return }
				let evidence = self.verticalMotionEstimator.ingest(relativeAltitudeMeters: altitude)
				self.sceneAnalyzer.sensorFusion.publish(evidence)
			}
		}
		if settings.watchEnabled {
			watchHapticsService.start()
			headphoneMotionService.start()
		}
		if settings.trueDepthEnabled {
			trueDepthService.onDistance = { [weak self] d in DispatchQueue.main.async { self?.nearFieldDistanceMeters = d } }
			trueDepthService.start()
		}
	}

	func stopExtensions() {
		audioCaptureService.stop()
		barometerService.stop()
		headphoneMotionService.stop()
		trueDepthService.stop()
	}
}