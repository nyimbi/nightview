import Foundation
import CoreVideo

final class SceneAnalyzer {
	private let obstacleAnalyzer = ObstacleAnalyzer()
	private let walkableEstimator = WalkableSpaceEstimator()
	private let detector = VisionObjectDetector()
	private let fusion = DetectionFusion()
	private let segmentation = SemanticSegmentationService()
	private let hazardTracker = HazardTracker()
	private let motionPredictor = MotionPredictor()
	private var frameIndex = 0
	let sensorFusion = SensorFusionBus()

	func analyze(snapshot: FrameSnapshot, rgbPixelBuffer: CVPixelBuffer? = nil) -> (model: SceneModel, hazards: [PredictedHazard]) {
		let obstacle = obstacleAnalyzer.analyze(snapshot: snapshot)
		let walkable = walkableEstimator.analyze(snapshot: snapshot)
		frameIndex += 1

		var hazards: [PredictedHazard] = []
		var meanLuma: Float = 0
		if let rgbPixelBuffer {
			meanLuma = LuminanceAnalyzer.meanLuma(from: rgbPixelBuffer)
			if frameIndex % 3 == 0 {
				let detections = fusion.fuse(detections: detector.detect(pixelBuffer: rgbPixelBuffer), depthMap: snapshot.depthMap)
				let tracked = hazardTracker.update(detections: detections, timestamp: snapshot.timestamp)
				hazards = tracked.map { motionPredictor.predict(track: $0) }
				_ = segmentation.personMask(pixelBuffer: rgbPixelBuffer) // person mask computed for fusion path; overlay integration is UI-layer.
			}
		}

		let acoustic = sensorFusion.actionableHazards().first(where: { $0.source == .acoustic })
		let vertical = sensorFusion.verticalMotion()
		let hazardLabels = hazards.prefix(2).map { "\($0.label.capitalized) \(String(format: "%.1f", $0.predictedDistanceMeters))m" }
		let lidarDegraded = (obstacle.warning == .lowConfidence && obstacle.walkableConfidence < 0.2) || (meanLuma > 0.85 && obstacle.walkableConfidence < 0.35)
		let warning = obstacle.warning ?? walkable.warning
		let model = SceneModel(
			timestamp: obstacle.timestamp,
			overallNearestMeters: obstacle.overallNearestMeters,
			centerNearestMeters: obstacle.centerNearestMeters,
			zones: obstacle.zones,
			suggestedDirection: walkable.suggestedDirection,
			walkableConfidence: walkable.walkableConfidence,
			isReliable: obstacle.isReliable,
			warning: warning,
			predictedHazards: hazardLabels,
			lidarDegraded: lidarDegraded,
			verticalState: vertical?.label,
			acousticHazard: acoustic?.label,
			isMetricDepth: snapshot.depthIsMetric
		)
		return (model, hazards)
	}
}
