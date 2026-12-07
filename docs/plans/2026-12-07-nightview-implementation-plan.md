# NightView Implementation Plan

## 1. Document Control

| Field | Value |
|---|---|
| Document | Full implementation plan |
| Version | 1.0 |
| Date | 2026-12-07 |
| Status | Ready for implementation |
| Target app | NightView (iOS, LiDAR-capable iPhone Pro) |
| Inputs | `docs/software-specification.md`, `docs/1.md` |
| Audience | Junior iOS engineer implementing without making architecture/algorithm decisions |

## 2. Execution Rules (Non-Negotiable)

1. Follow this plan in order. Do not substitute frameworks, algorithms, or module boundaries without updating this document.
2. Use **Swift 5.10+**, **SwiftUI**, **ARKit**, **RealityKit (optional for debug mesh only)**, **AVFoundation/AVFAudio**, **CoreHaptics**, **MapKit/CoreLocation/CoreMotion** (outdoor only), **Vision/CoreML** (outdoor only).
3. Primary runtime for depth-aware modes is **ARKit** (`ARWorldTrackingConfiguration` with scene depth). Do not build a second independent AVFoundation-only depth pipeline except the already-documented capture spike in `docs/1.md`.
4. All core perception runs on-device. No network calls for indoor modes. Outdoor routing uses MapKit directions and requires network; if unavailable, fall back to perception-only mode.
5. No raw camera frames, depth maps, GPS tracks, or saved-map payloads leave device unless the user explicitly exports.
6. Safety language is conservative. Never emit "safe to walk", "safe to cross", or "clear" when confidence is below threshold.
7. Every milestone ends with passing tests and a runnable demo on a physical LiDAR iPhone Pro.
8. Configure `AVAudioSession` as `.playback` with `.mixWithOthers` and `.duckOthers` before speech/tones; deactivate when session ends.

## 3. Research Summary and SOTA Decisions

### 3.1 Sources (web research, 2026-12-07)

| Source | What it informed | Decision |
|---|---|---|
| Apple ARKit docs: Saving and loading world data (`developer.apple.com/documentation/arkit/saving-and-loading-world-data`) | ARWorldMap save/load and relocalization flow | Use `ARWorldMap` for place-map persistence and relocalization. |
| Apple ARKit ARWorldMap docs (`developer.apple.com/documentation/arkit/arworldmap`) | World map object semantics | Store `ARWorldMap` via `NSKeyedArchiver`/`NSKeyedUnarchiver` with metadata. |
| Apple ARKit plane tracking docs (`developer.apple.com/documentation/arkit/tracking-and-visualizing-planes`) | Plane detection and AR anchors | Use ARKit plane anchors as optional validation, but not the primary walkable-surface estimator. |
| Cognizant/EMRLD blog "Enhancing Indoor Localization using ARKit and RANSAC" (`cogniz.org`, 2024-12-25) | LiDAR range (~5m), RANSAC plane matching for floor/wall localization | Use RANSAC plane fitting on depth point cloud for floor/ground estimation. |
| EMRLD Labs "Building a LiDAR Scanning App with ARKit and RealityKit" (2026-04-03) | ARKit scene reconstruction/mesh export patterns | Use ARKit mesh anchors for optional map visualization/debug only; not required for MVP. |
| arXiv 2611.00040 "Real-Time Obstacle Detection and Distance Estimation on Smartphones..." (2024/2026 listing) | On-device real-time obstacle detection for blind pedestrians | Use lightweight on-device detector (YOLOv8n CoreML, or Apple Vision fallback) + depth fusion for outdoor micro hazards. |
| ScienceDirect SGBM_YOLO (2026) / YOLOv8n blind navigation paper (2025) | Depth/distance-aware obstacle detection for navigation aids | Fuse detector bounding boxes with LiDAR depth median; do not trust RGB-only distance. |

### 3.2 Fixed SOTA/Engineering Choices

| Area | Choice | Rationale |
|---|---|---|
| Depth runtime | ARKit `ARWorldTrackingConfiguration`, `frameSemantics = [.sceneDepth, .smoothedSceneDepth]` | Gives smoothed LiDAR depth, confidence map, camera intrinsics, camera transform, world tracking. |
| Depth confidence | Use `ARConfidenceLevel` (0/1/2) from `sceneDepth.confidenceMap`; treat level 0 as invalid for hazard/wayfinding decisions | Prevents low-confidence holes from becoming false "clear". |
| Intrinsics scaling | Scale `frame.camera.intrinsics` from image resolution to depth resolution before backprojection (`fx*=dw/iw`, `fy*=dh/ih`, `cx*=dw/iw`, `cy*=dh/ih`) | ARKit intrinsics are calibrated to RGB image size, not depth map size. |
| Indoor walkable space | Geometric depth pipeline: backproject -> world points -> RANSAC floor plane -> height map -> occupancy/traversability grid -> direction scoring | Works in total darkness (no RGB). Deterministic, explainable, testable. |
| Floor plane estimation | RANSAC, 200 iterations, inlier threshold 0.03 m, min plane normal.y > 0.85 (world up) | Standard robust plane fit; handles furniture outliers. |
| Traversability grid | Ego-centric polar grid: 7 angular sectors (-45..+45 deg) x 10 range bins (0.5..4.0 m, 0.5 m) | Simple, stable, maps directly to speech/haptics. |
| Direction selection | Score = weighted clearance (0.6) + confidence (0.3) + continuity with previous direction (0.1); hysteresis 0.15 score margin | Prevents oscillation; conservative. |
| Obstacle detection indoor | Geometric: point height above floor > 0.18 m and < 1.8 m in corridor volume | No ML needed; works in darkness. |
| Drop-off/negative obstacle | Missing floor support ratio > 35% in near sector OR floor depth discontinuity > 0.20 m | Conservative; marks uncertain/unsafe. |
| Outdoor object detection | YOLOv8n CoreML (Ultralytics export), 640 input, confidence 0.45, NMS 0.5, classes filtered to pedestrian-relevant set; fallback to Apple Vision person/animal/rect detection when model unavailable | Real-time on iPhone Neural Engine; small model. |
| Outdoor distance fusion | Use LiDAR `sceneDepth` median over detection box center 20% region | More reliable than monocular depth. |
| Step/curb cue | Depth/height discontinuity detector: local slope > 25 deg or step height 0.08-0.25 m at ground plane boundary | Advisory only; confidence-gated. |
| Relocalization | ARWorldMap save/load + `ARWorldTrackingConfiguration.initialWorldMap` | Apple-native, on-device, supported. |
| Place recognition | User-selected place first; optional scan-all-candidates by trying maps sequentially (max 3) | Deterministic; avoids hidden heavy matching. |
| Speech | `AVSpeechSynthesizer` with interruptible utterances for urgent alerts | Built-in VoiceOver-adjacent UX, low latency. |
| Haptics | `CoreHaptics` patterned events; fallback `UIImpactFeedbackGenerator` | Precise proximity patterns. |
| Tones | `AVAudioEngine` + stereo panner; duck during speech | Spatial direction cue. |
| UI | SwiftUI + `UIViewRepresentable` for Metal/AR rendering | Small app, fast iteration. |
| Persistence | Local JSON metadata + `.arworldmap` file in Application Support | Simple CRUD, versioned. |
| Frame fusion | Process one ARFrame bundle atomically (`capturedImage` + `sceneDepth` + `camera` + timestamp); no cross-frame mixing | Prevents RGB/depth spatial misregistration. |
| Compute | Build both paths: Accelerate/vDSP reference path and Metal compute path. Default to Metal compute on device for depth normalization/stats/zone reduction/overlay; keep Accelerate path as verified fallback and test oracle. No Swift per-pixel loops in release path. | Guarantees headroom and fallback. |
| Thermal policy | Observe `ProcessInfo.thermalStateDidChangeNotification` and apply explicit degradation tiers | Sustained scan without thermal shutdown. |
| Ground plane | Hybrid: use ARKit horizontal `ARPlaneAnchor` when reliable; fall back to RANSAC floor fit from depth points | ARKit plane is robust when available; RANSAC works frame-by-frame in darkness. |
| Negative obstacles | Confidence-map holes + missing-floor-support + depth gradient (Sobel/Laplacian on downscaled depth) | LiDAR drop-offs appear as discontinuities/no-return, not void geometry. |
| Specular/multipath | Temporal variance mask over 5 frames for unstable depth pixels | Reduces glass/mirror phantom geometry. |
| Outdoor NIR saturation | If RGB luminance high and LiDAR confidence collapses, down-weight LiDAR and rely on conservative vision+zone cues | Handles sunlight 940nm saturation. |
| Spatial audio | Implement stereo panning baseline and PHASE/HRTF spatial-audio engine; runtime-select PHASE when supported/headphones available, else stereo panning. | Best available cue with fallback. |

## 4. Target Platform and Project Setup

### 4.1 Platform

- iOS 17.0 minimum.
- iPhone Pro with LiDAR required for LiDAR modes (12 Pro and later). Outdoor route-only mode may run without LiDAR but must label reduced capability.
- Xcode 16+.
- Swift Package Manager only (no CocoaPods).

### 4.2 Create Project

Create a new Xcode iOS App project:

```text
Product Name: NightView
Team: <local>
Organization Identifier: com.nightview
Interface: SwiftUI
Language: Swift
Storage: None
```

Add capabilities/keys in `Info.plist`:

- `NSCameraUsageDescription` = "NightView uses the camera and LiDAR to detect nearby obstacles and walkable space."
- `NSLocationWhenInUseUsageDescription` = "NightView uses your location for outdoor route guidance." (Outdoor mode only)
- `NSMotionUsageDescription` = "NightView uses motion sensors to improve route guidance." (Outdoor mode only)
- `UIRequiredDeviceCapabilities` includes `arkit` (or check at runtime; prefer runtime check to allow install but show unsupported screen).

### 4.3 Repository Layout

```text
NightView/
  NightView.xcodeproj
  NightView/
    App/
      NightViewApp.swift
      AppState.swift
      AppRoute.swift
    Capture/
      ARSessionManager.swift
      FrameSnapshot.swift
      CameraAuthorization.swift
    Analysis/
      DepthSampler.swift
      PointCloudBuilder.swift
      RANSACPlaneEstimator.swift
      WalkableSpaceEstimator.swift
      ObstacleAnalyzer.swift
      SceneAnalyzer.swift
      SceneModel.swift
    Navigation/
      LocationService.swift
      RouteGuidanceEngine.swift
      RouteModel.swift
    Mapping/
      PlaceMap.swift
      PlaceMapStore.swift
      RelocalizationService.swift
    Vision/
      VisionObjectDetector.swift
      DetectionModel.swift
      DetectionFusion.swift
    Feedback/
      FeedbackPolicyEngine.swift
      SpeechService.swift
      HapticService.swift
      ToneService.swift
    Rendering/
      DepthRenderer.swift
      DepthColorMap.swift
      WalkableOverlayRenderer.swift
    UI/
      RootView.swift
      AwarenessModeView.swift
      VisualModeView.swift
      OutdoorGuidanceView.swift
      PlacesView.swift
      SettingsView.swift
      Components/
        StatusBanner.swift
        DistanceBadge.swift
    Settings/
      UserSettings.swift
      Defaults.swift
    Resources/
      Assets.xcassets
      Localizable.strings
  NightViewTests/
    DepthSamplerTests.swift
    RANSACPlaneEstimatorTests.swift
    WalkableSpaceEstimatorTests.swift
    ObstacleAnalyzerTests.swift
    FeedbackPolicyEngineTests.swift
    PlaceMapStoreTests.swift
    RouteGuidanceEngineTests.swift
  NightViewUITests/
    AccessibilityUITests.swift
```

Do not create additional top-level modules until v0.4.

## 5. Data Models (Implement Exactly)

### 5.1 `FrameSnapshot.swift`

```swift
import simd
import ARKit

struct FrameSnapshot {
	let timestamp: TimeInterval
	let depthMap: CVPixelBuffer // Float32 depth
	let confidenceMap: CVPixelBuffer? // ARConfidenceLevel UInt8
	let cameraIntrinsics: simd_float3x3
	let cameraTransform: simd_float4x4 // camera to world
	let imageResolution: CGSize
	let depthResolution: CGSize
	let smoothed: Bool
}
```

### 5.2 `SceneModel.swift`

```swift
import Foundation

enum ZoneID: String, CaseIterable, Codable {
	case left
	case center
	case right
}

enum Traversability: String, Codable {
	case walkable
	case blocked
	case uncertain
	case unknown
}

enum SceneWarning: String, Codable {
	case lowConfidence
	case tooClose
	case noClearPath
	case possibleDropOff
	case invalidDepth
}

struct ZoneDistance: Codable {
	let zone: ZoneID
	let nearestMeters: Float?
	let confidence: Float
	let traversability: Traversability
}

struct DirectionSuggestion: Codable {
	let bearingDegrees: Float // negative left, 0 forward, positive right
	let clearanceMeters: Float
	let confidence: Float
	let label: String // "forward", "slight left", "left", "slight right", "right"
}

struct SceneModel: Codable {
	let timestamp: TimeInterval
	let overallNearestMeters: Float?
	let centerNearestMeters: Float?
	let zones: [ZoneDistance]
	let suggestedDirection: DirectionSuggestion?
	let walkableConfidence: Float
	let isReliable: Bool
	let warning: SceneWarning?
}
```

### 5.3 `PlaceMap.swift`

```swift
import Foundation
import simd

struct PlaceMapMetadata: Codable, Identifiable, Equatable {
	let id: UUID
	var name: String
	let createdAt: Date
	var updatedAt: Date
	var coverageScore: Float
	var notes: String?
	var worldMapFilename: String
	var version: Int
}

enum LocalizationState: String, Codable {
	case scanning
	case localized
	case uncertain
	case failed
}

struct LocalizationResult: Codable {
	let placeID: UUID
	let state: LocalizationState
	let poseConfidence: Float
	let positionMeters: SIMD3<Float>?
	let yawDegrees: Float?
	let message: String
}
```

### 5.4 `RouteModel.swift`

```swift
import Foundation
import CoreLocation

struct RouteStepCue: Codable, Identifiable {
	let id: UUID
	let instruction: String
	let distanceMeters: Double
	let isTurn: Bool
}

struct RouteState: Codable {
	let destinationName: String
	let nextCue: RouteStepCue?
	let remainingMeters: Double
	let locationAccuracyMeters: Double
	let isLocationReliable: Bool
}
```

## 6. Milestone Plan

| Milestone | Scope | Demo | Exit criteria |
|---|---|---|---|
| M0 | Project bootstrap, settings, permissions, unsupported-device screen | App launches and shows capability status | Builds on device; tests run |
| M1 | ARKit depth capture + depth heatmap + center distance | Dark room depth view works without flashlight | Stable 10+ FPS processed frames |
| M2 | Zone obstacle analysis + Awareness mode speech/haptics | Blind-mode summary and proximity alerts | VoiceOver usable; no crash 10 min |
| M3 | Walkable-space estimator + direction cues + visual overlay | "Path clear/veer left" in total darkness | Stable direction suggestions in tests |
| M4 | Place map CRUD + relocalization | Save room map and relocalize later | CRUD and relocalization pass on device |
| M5 | Outdoor route guidance + vision hazard cues | Route prompts + obstacle alerts on lighted street | Conservative cues; location uncertainty handled |

Do not start M5 before M1-M3 are stable.

## 7. M0 - Bootstrap

### 7.1 Tasks

1. Create Xcode project and layout per Section 4.
2. Implement `Defaults.swift` with fixed defaults:

```swift
enum Defaults {
	static let alertDistanceMeters: Float = 1.5
	static let urgentDistanceMeters: Float = 0.6
	static let minValidDistanceMeters: Float = 0.2
	static let maxValidDistanceMeters: Float = 5.0
	static let confidenceThreshold: Float = 0.5
	static let speechCooldownSeconds: TimeInterval = 2.0
	static let hapticNearHz: Double = 2.0
	static let hapticUrgentHz: Double = 6.0
	static let walkableMinConfidence: Float = 0.6
	static let directionHysteresis: Float = 0.15
}
```

3. Implement `UserSettings` as `@Observable` class persisted to `UserDefaults`.
4. Implement `CameraAuthorization`:
   - check `AVCaptureDevice.authorizationStatus(for: .video)`
   - request access if not determined
   - publish `.authorized`, `.denied`, `.restricted`.
5. Implement `RootView` with tabs/mode picker: Awareness, Visual, Places, Outdoor (Outdoor marked "Beta/Extension" until M5).
6. Implement unsupported-device screen when `ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth)` is false.

### 7.2 Tests

- `UserSettingsTests`: defaults load, persistence round-trip.
- Manual: launch on non-LiDAR simulator/device shows unsupported message.

## 8. M1 - ARKit Depth Capture and Visual Mode

### 8.1 `ARSessionManager.swift` (exact behavior)

Implement:

```swift
final class ARSessionManager: NSObject, ARSessionDelegate {
	let session = ARSession()
	var onFrame: ((FrameSnapshot) -> Void)?
	var onError: ((Error) -> Void)?
	var onInterrupted: ((String) -> Void)?
	var onInterruptionEnded: (() -> Void)?
	private let processingQueue = DispatchQueue(label: "nightview.ar.processing", qos: .userInitiated)
	private var isRunning = false
}
```

Methods:

- `start()`:
  - guard `ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth)` else { publish unsupported error; return }
  - create `ARWorldTrackingConfiguration()`
  - `config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]`
  - `config.planeDetection = [.horizontal]`
  - `config.environmentTexturing = .none` (save power)
  - `session.delegate = self`
  - `session.delegateQueue = processingQueue`
  - `session.run(config, options: [.resetTracking, .removeExistingAnchors])`
  - `isRunning = true`
- `pause()`: `session.pause(); isRunning = false`
- `resume()` when interrupted: rerun with same config, options `[]` (do not reset tracking unless map is intentionally reset).
- `session(_:, didUpdate:)`:
  - guard `isRunning` else { return }
  - let depthData = frame.smoothedSceneDepth ?? frame.sceneDepth; guard let depthData else { return }
  - build `FrameSnapshot`:
    - `depthMap = depthData.depthMap`
    - `confidenceMap = depthData.confidenceMap`
    - `cameraIntrinsics = frame.camera.intrinsics`
    - `cameraTransform = frame.camera.transform`
    - `imageResolution = frame.camera.imageResolution`
    - `depthResolution = CGSize(width: CVPixelBufferGetWidth(depthData.depthMap), height: CVPixelBufferGetHeight(depthData.depthMap))`
    - `smoothed = frame.smoothedSceneDepth != nil`
  - call `onFrame(snapshot)` on processing queue
- `sessionWasInterrupted(_:)`: set paused state and call `onInterrupted`.
- `sessionInterruptionEnded(_:)`: call `onInterruptionEnded`; caller decides resume.
- `session(_:, didFailWithError:)`: call `onError`.

Rules:
- Do not retain `ARFrame` beyond callback.
- Process one ARFrame bundle atomically: depth/confidence/camera transform and (when needed) `capturedImage` must come from the same frame timestamp. Do not pair a detection result with a newer/older depth frame.
- All UI updates from `onFrame` consumers must dispatch to `DispatchQueue.main`.
- Use `.portrait` app orientation for MVP to avoid depth/image rotation complexity. Lock orientation to portrait in target settings.
- Thermal tiers (observe `ProcessInfo.thermalState`):
  - `nominal/fair`: full pipeline (depth 15-30 FPS, vision every 3rd frame outdoors).
  - `serious`: temporal decimation to every 2nd frame, suspend vision model, keep full spatial resolution for processed frames.
  - `critical`: temporal decimation to every 3rd frame, suspend RGB/vision/segmentation, keep full spatial resolution for processed frames, show "Device hot - reduced scanning".
  - Never apply spatial subsampling below the fixed analysis grid (4px obstacle / 6px walkable) for geometric decisions; spatial decimation breaks RANSAC and occupancy ratios.

### 8.2 `DepthSampler.swift`

Implement pixel-buffer sampling with row stride:

```swift
struct DepthSampler {
	static func depthAtNormalizedPoint(_ pixelBuffer: CVPixelBuffer, x: Float, y: Float) -> Float?
	static func depthAtPixel(_ pixelBuffer: CVPixelBuffer, x: Int, y: Int) -> Float?
	static func confidenceAtPixel(_ confidenceMap: CVPixelBuffer, x: Int, y: Int) -> Int
	static func minMaxDepth(_ pixelBuffer: CVPixelBuffer, minValid: Float, maxValid: Float) -> (min: Float, max: Float, validRatio: Float)
}

struct IntrinsicsScaler {
	static func scaled(_ intrinsics: simd_float3x3, imageSize: CGSize, depthSize: CGSize) -> simd_float3x3
}
```

Rules:
- Lock buffer with `.readOnly`; unlock in `defer`.
- Use `CVPixelBufferGetBaseAddress` and `CVPixelBufferGetBytesPerRow`.
- Depth: read `Float32` values. Ignore `!isFinite`, `< minValid`, `> maxValid`.
- Apply depth fade-out mask: treat values > 4.5m as `unknown` (not hard obstacle, not reliable distance) to avoid noisy far-range readings.
- Confidence: read `UInt8` (`ARConfidenceLevel` raw value 0..2). Treat 0 as invalid for hazard/wayfinding decisions.
- Temporal variance mask (specular/glass): keep a rolling buffer of last 5 downscaled depth frames; if per-pixel stddev > 0.15m while mean is valid, mark pixel `uncertain` (likely reflective/transparent).
- Static occlusion mask: if a region has near-zero depth (<0.15m) and confidence 0 for >30 consecutive frames at session start, mark as camera-occluded and exclude from obstacle claims; show "Camera may be covered".
- Dynamic occlusion detection: during runtime, if a connected region suddenly becomes near-zero depth/confidence-0 with high spatial gradient at boundary and persists for >= 5 consecutive frames, classify as `sensorOccluded` (not physical obstacle), announce "Camera partially covered", and suppress obstacle claims in that region until cleared.
- Intrinsics scaling (required):

```swift
let sx = Float(depthSize.width / imageSize.width)
let sy = Float(depthSize.height / imageSize.height)
return simd_float3x3(columns: (
	SIMD3<Float>(intrinsics.columns.0.x * sx, 0, 0),
	SIMD3<Float>(0, intrinsics.columns.1.y * sy, 0),
	SIMD3<Float>(intrinsics.columns.2.x * sx, intrinsics.columns.2.y * sy, 1)
))
```

### 8.3 `DepthRenderer.swift` and `DepthStats.swift`

Use CoreImage for M1 baseline; implement Metal renderer in M6 and keep both selectable (`UserSettings.computeBackend`).

**M1-M5 compute rule (mandatory):** all depth normalization, min/max/valid-ratio reduction, and zone binning must use Accelerate/vDSP (`vDSP_vfltu8`/`vDSP_vsmul`/`vDSP_minmax`/`vDSP_vclip` or equivalent) or Metal. Swift per-pixel loops are allowed only in debug tests/oracles, never in the release frame path.

- Input: `CVPixelBuffer` Float32 depth.
- Convert to grayscale/heatmap `CGImage`.
- Map `minValid...maxValid` to 0...1.
- Invalid pixels -> transparent/black.
- Render in SwiftUI `Image`.

Color map (heatmap):
- near (0.3m) -> red/orange
- mid (1.5m) -> yellow/green
- far (4m+) -> blue/purple
- implement as linear interpolation over 5 stops.

### 8.4 VisualModeView

UI:
- full-screen depth image
- center crosshair
- distance badge: `String(format: "%.2f m", distance)` or `No depth`
- style picker: Heatmap / Grayscale
- Start/Stop button

Acceptance:
- In total darkness, depth image shows room structure.
- Center distance updates at least 10 times/sec.

## 9. M2 - Obstacle Awareness (Blind/Low-Vision)

### 9.1 `ObstacleAnalyzer.swift`

Input: `FrameSnapshot`.
Output: nearest distance per zone and confidence.

Algorithm:

1. Sample depth at a downscaled grid for performance: every 4th pixel in depth map.
2. Convert normalized x into zones:
   - left: x < 0.33
   - center: 0.33..0.66
   - right: > 0.66
3. For each sample, read depth and confidence. Keep samples where depth is finite, in `minValid...maxValid`, and confidence > 0 (when confidence map exists).
4. For each zone, compute:
   - `validRatio = validCount / totalSamples`
   - `nearestMeters = percentile(validDepths, 0.05)` (robust min; if < 20 samples, use min)
   - `meanConfidence = mean(confidenceValues) / 2.0` (normalize ARConfidenceLevel 0-2 to 0-1)
   - `confidence = clamp(validRatio * (0.5 + 0.5 * meanConfidence), 0, 1)`
5. Overall nearest = min zone nearest.
6. Reliability: `isReliable = overallValidRatio >= 0.15 && confidence >= Defaults.confidenceThreshold`.

Do not use plain minimum pixel; single-pixel noise causes false alarms.

### 9.2 `FeedbackPolicyEngine.swift`

This is the only component allowed to emit user-facing alerts.

State:
- last spoken message
- last spoken time
- last haptic time
- last warning

Rules (strict priority queue, preemptive):
- Priority values: urgent hazard=100, possible drop-off=90, moving hazard=80, obstacle=70, route turn=40, scene summary=20, clear=10.
- If `!isReliable`: emit "Depth unclear" at most once every 5 seconds; no obstacle/direction claims.
- If nearest < urgent threshold and confidence passes: emit urgent haptic immediately (max 6 Hz) and speech "Very close, {zone}" (cooldown 1.5s). This preempts any lower-priority speech (`stopSpeaking(at: .immediate)`).
- Else if nearest < alert threshold: emit light haptic (2 Hz) and speech "{Zone} {distance} meters" (cooldown 2s).
- Else emit "Path clear" only on demand or when state changes from blocked->clear (cooldown 4s).
- Speech suppression: identical message suppressed within cooldown window.
- Audio ducking: when speech starts, reduce tone volume to 20%; restore 200ms after speech ends.
- Route cues (outdoor) are suppressed while urgent/obstacle/drop-off cue is active and for 1s after.

### 9.3 `SpeechService.swift`

Use `AVSpeechSynthesizer`.

- Configure audio session before first use:
  ```swift
  let session = AVAudioSession.sharedInstance()
  try session.setCategory(.playback, options: [.mixWithOthers, .duckOthers])
  try session.setActive(true)
  ```
- Voice: system default (`AVSpeechSynthesisVoice(language: nil)` uses system locale).
- Rate: `AVSpeechUtteranceDefaultSpeechRate * 1.05`.
- Urgent messages: `stopSpeaking(at: .immediate)` then `speak(utterance)`.
- Non-urgent: enqueue only if not currently speaking urgent message.
- Post `UIAccessibility.post(notification: .announcement, argument:)` for key state changes when VoiceOver is running.

### 9.4 `HapticService.swift`

Use `CoreHaptics`.

- Check `CHHapticEngine.capabilitiesForHardware().supportsHaptics`.
- Prepare `CHHapticEngine` on mode start; stop on mode stop.
- Handle `engine.resetHandler` (recreate engine) and `engine.stoppedHandler`.
- Implement both discrete and continuous patterns:
  - near transient: intensity 0.4 sharpness 0.4
  - urgent transient: intensity 1.0 sharpness 0.9
  - continuous boundary texture: `CHHapticContinuous` event (duration until cleared) with intensity/frequency modulated by traversability clearance gradient (closer/narrower => higher intensity/sharpness). Update parameters via `CHHapticDynamicParameter` every analysis frame (or at 10 Hz max).
- Play with rate limiting by timestamps. Catch engine errors and fall back to `UIImpactFeedbackGenerator`.

### 9.5 AwarenessModeView

- Large "Start Scan" / "Stop Scan".
- Large "Read Surroundings" button.
- Status text: Scanning / Paused / Depth unclear.
- Toggles: Speech/Haptics/Tones.
- Slider: alert distance.
- VoiceOver labels on every control.

VoiceOver summary format:

```text
Center clear. Left object 1.2 meters. Right object 2.4 meters.
```

If no reliable depth:

```text
Depth unclear. Move phone slowly.
```

## 10. M3 - Total-Darkness Walkable-Space Wayfinding

### 10.1 Algorithm (Fixed)

Implement `WalkableSpaceEstimator.swift`.

**Coordinate frame notes (must follow):**
- ARKit world space: meters, Y up, gravity-aligned after tracking initializes.
- ARKit camera space: +X right, +Y up, +Z toward viewer; camera looks along -Z.
- Depth pixel coordinates: origin top-left, `u` right, `v` down.
- All walkability decisions use world-space points so device pitch is handled naturally.
- If tracking state is not `.normal`, mark frame unreliable and skip direction updates.

#### Step A: Build point cloud sample

For each sampled depth pixel (every 6th pixel in row/col):

1. Read depth `d` meters and confidence `c`.
2. Skip if invalid (`!isFinite`, out of range, or confidence == 0).
3. Use scaled intrinsics for depth resolution (`fx, fy, cx, cy`).
4. Backproject depth pixel `(u, v)` (origin top-left, u right, v down) to ARKit camera space (+x right, +y up, +z toward viewer; camera looks along -z):

```text
Xc = (u - cx) * d / fx
Yc = -(v - cy) * d / fy
Zc = -d
```

5. Transform to world space:

```text
Pw = cameraTransform * SIMD4<Float>(Xc, Yc, Zc, 1)
```

6. Keep points within 0.2..5.0m from camera.
7. Build a camera-local horizontal frame for sectoring:
   - camera forward in world = `-cameraTransform.columns.2.xyz` (ARKit camera forward is -Z)
   - project forward onto XZ plane and normalize => `F`
   - right on XZ plane = `normalize(cross(F, SIMD3<Float>(0,1,0)))`
   - local point = `PcamLocal.x = dot(Pw.xyz - camPos, right)`, `PcamLocal.z = dot(Pw.xyz - camPos, F)` (forward positive)
   - bearingDegrees = `atan2(PcamLocal.x, PcamLocal.z) * 180 / .pi`
   - rangeMeters = `hypot(PcamLocal.x, PcamLocal.z)`

#### Step B: Estimate floor plane (hybrid)

1. **Preferred (ARKit plane):** if an `ARPlaneAnchor` with `alignment == .horizontal` exists near camera (within 2m XZ) and classification is `.floor`/`.ground` or unknown-but-horizontal, use its transform to define floor plane (normal = anchor transform Y axis in world, point = anchor transform position).
2. **Fallback (RANSAC on depth points):** if no suitable ARKit plane:
   - Candidate points: points where `Pw.y` is in lower 40% of y-values for the frame (likely floor/lower surfaces).
   - Pre-filter candidates using gravity-aligned world normals: estimate local normal from neighboring backprojected points (`n = normalize(cross(pRight-p, pDown-p))`, force upward). Keep candidate only if `n.y >= 0.80` (surface roughly orthogonal to gravity). This removes vertical wall outliers before RANSAC.
   - RANSAC: 200 iterations, sample 3 non-collinear points, normal = `normalize(cross(p2-p1, p3-p1))`, skip if normal length < 1e-5.
   - Force upward normal (`if normal.y < 0 { normal = -normal }`).
   - Plane: `dot(normal, p) + dPlane = 0`, `dPlane = -dot(normal, p1)`.
   - Inlier if `abs(dot(normal, p) + dPlane) < 0.03m`.
   - Accept if inlierRatio >= 0.20 and `normal.y >= 0.85`.
3. If neither available: return `isReliable=false`, warning `.lowConfidence`.
4. Helper: `signedDistanceToPlane(point, plane) = dot(plane.normal, point) + plane.dPlane` (meters; positive above floor).

#### Step C: Build traversability bins

Define ego-centric sectors by camera-forward azimuth (bearingDegrees from Step A):

- sectors: `[-45,-30), [-30,-15), [-15,-5), [-5,5], (5,15], (15,30], (30,45]` degrees
- range bins: 0.5m steps from 0.5m to 4.0m (`[0.5,1.0), [1.0,1.5), ... [3.5,4.0]`)

For each point:
- use `bearingDegrees` and `rangeMeters` from Step A
- `heightAboveFloor = signedDistanceToPlane(point: Pw.xyz, plane: floorPlane)` (positive above floor)
- assign to sector/bin by bearing and range; ignore points outside sector/range limits

For each sector/bin:
- `obstacleScore = ratio(points with heightAboveFloor in 0.18..1.8m)`
- `floorSupport = ratio(points with heightAboveFloor in -0.05..0.12m)`
- `unknown = sampled coverage too low`
- classify:
  - `blocked` if obstacleScore >= 0.08
  - `uncertain` if floorSupport < 0.20 or unknown
  - `walkable` if floorSupport >= 0.20 and obstacleScore < 0.08

#### Step D: Detect possible drop-off / negative obstacle

For near bins (0.5-1.5m) in center sectors:
- if floorSupport < 0.10 and no obstacle points -> mark `uncertain` and warning `possibleDropOff`.
- if floor plane signed distance becomes strongly negative (< -0.20m) across adjacent bins -> warning `possibleDropOff`.
- if depth confidence in lower-center ROI collapses (mean confidence < 0.5 normalized) over 3 consecutive frames -> mark `uncertain`.
- apply 3x3 Sobel gradient on downscaled depth map; if gradient magnitude exceeds threshold at floor boundary and support is missing, mark `uncertain`.

Never label drop-off regions as walkable. Do not claim "step down"; emit "Possible drop-off ahead, use caution" only when confidence-gated.

#### Step E: Score directions

For each sector:
- find nearest blocked bin distance (`clearanceMeters`); if none blocked use 4.0m.
- `clearanceScore = clamp(clearanceMeters / 3.0, 0, 1)`
- `confidenceScore = sectorConfidence`
- `continuityScore = 1 - abs(sectorBearing - previousBearing)/45`
- `score = 0.6*clearanceScore + 0.3*confidenceScore + 0.1*continuityScore`

Pick best sector. Apply hysteresis:
- keep previous direction unless new score > previous score + 0.15.

Map to labels:
- [-7.5,7.5] forward
- (-22.5,-7.5) slight left
- <= -22.5 left
- (7.5,22.5) slight right
- >= 22.5 right

#### Step F: Output

- `suggestedDirection = nil` if best confidence < 0.6 or clearance < 0.8m.
- warning `.noClearPath` when all forward sectors blocked.
- produce `SceneModel`.

### 10.2 Visual Overlay

In Visual mode, render a semi-transparent 2D HUD overlay (screen-space, not world-locked) for MVP:
- green = walkable
- amber = uncertain
- red = blocked
- gray = unknown
- white arrow = suggested direction

Draw sectors as wedges/rectangles in lower half of screen aligned to center. Overlay is projected from sector/bin map, not pixel-perfect semantics. World-locked AR overlay is post-MVP.

### 10.3 Awareness Cues

Examples:
- "Path clear ahead."
- "Veer slight left."
- "Right blocked. Left clear."
- "No clear path ahead."
- "Floor unclear. Scan slowly."

## 11. M4 - Saved Place Maps and Relocalization

### 11.1 Map Capture

Use ARKit world map.

`PlaceMapStore.swift` responsibilities:
- CRUD metadata JSON (`places.json`) in Application Support/NightView/Maps/
- save map payload as `<id>.arworldmap`
- delete both payload and metadata

Create flow:
1. Start ARSession with world tracking + scene depth.
2. Show coverage instruction: "Slowly scan the room from left to right."
3. Every 2 seconds, call `session.getCurrentWorldMap { worldMap, error in ... }` on background queue.
4. On success, compute coverage score:
   - `featureCount = worldMap.rawFeaturePoints.points.count`
   - `anchorCount = worldMap.anchors.count`
   - `coverageScore = clamp(featureCount / 5000.0, 0, 1)`
5. Enable Save when coverageScore >= 0.6 and mapping status is `.mapped` or `.extending`.
6. Save:
   - archive world map with `try NSKeyedArchiver.archivedData(withRootObject: worldMap, requiringSecureCoding: true)`
   - write metadata JSON atomically.
7. Rescan/update flow: load existing metadata, run new mapping session, overwrite payload and `updatedAt`.

### 11.2 Relocalization

`RelocalizationService.swift`:

1. Load selected `PlaceMapMetadata`.
2. Read and unarchive world map.
3. Run session with:
   - `config.initialWorldMap = worldMap`
   - `config.frameSemantics = [.sceneDepth, .smoothedSceneDepth]`
4. Observe `session.currentFrame?.worldMappingStatus` and `frame.camera.trackingState`.
5. State mapping:
   - tracking `.normal` and mapping `.mapped` or `.extending` => localized
   - tracking `.limited(relocalizing)` for > 15s => uncertain
   - still not localized after 30s => failed
6. Pose output:
   - position = `cameraTransform.columns.3` (x,y,z)
   - yaw from camera forward vector projected on XZ plane (`atan2(forward.x, -forward.z)` in degrees)
   - confidence: mapped=0.9, extending=0.7, limited=0.4
7. Unarchive with `try NSKeyedUnarchiver.unarchivedObject(ofClass: ARWorldMap.self, from: data)`; handle failure by showing "Map file corrupted" and offering delete.

### 11.3 Places UI

- List of maps (name, updatedAt, coverageScore).
- Buttons: Create, Rename, Rescan, Delete.
- Relocalize screen: status + "You are near..." text.
- VoiceOver accessible.

### 11.4 Safety/Fallback

If relocalization fails or uncertain:
- say "Place not recognized yet. Using live awareness."
- continue live obstacle/walkable analysis.

## 12. M5 - Outdoor Street Guidance (Lighted)

### 12.1 Navigation

`LocationService.swift`:
- `CLLocationManager`
- request When In Use
- desiredAccuracy = `kCLLocationAccuracyBest`
- publish location, heading, horizontalAccuracy

`RouteGuidanceEngine.swift`:
- Use `MKDirections.Request` with `.walking`.
- Store steps as `RouteStepCue`.
- Trigger cue when distance to next maneuver < 25m, then < 10m, then at maneuver.
- If horizontalAccuracy > 20m: set `isLocationReliable=false` and speak "Location uncertain."

### 12.2 Outdoor Perception

`VisionObjectDetector.swift`:
- Primary detector: **YOLOv8n CoreML** (small, fast). Use YOLOv8n instead of YOLO11n to avoid Ultralytics AGPL licensing ambiguity in app distribution; YOLOv8n is also Ultralytics but the export artifact/license must be reviewed. If license is unacceptable, use Apple's `VNDetectHumanRectanglesRequest` + `VNRecognizeAnimalsRequest` + `VNDetectCommonObjectsRequest` (if available) as fallback, or train/export a YOLO model you own.
- Model preparation (one-time, developer machine):
  ```bash
  pip install ultralytics
  yolo export model=yolov8n.pt format=coreml imgsz=640 nms=true
  ```
  Place resulting `yolov8n.mlpackage` in `NightView/Resources/Models/` and add to Xcode target.
- Load model:
  ```swift
  let config = MLModelConfiguration()
  config.computeUnits = .all
  let model = try VNCoreMLModel(for: yolov8n(configuration: config).model)
  ```
- Run `VNCoreMLRequest` on RGB pixel buffer (`frame.capturedImage`) with `.scaleFill`.
- Filter labels to pedestrian-relevant set: `person, bicycle, car, motorcycle, bus, truck, traffic light, stop sign, bench, fire hydrant, dog`. Ignore others.
- Confidence threshold 0.45, IoU NMS 0.5 (NMS in model export preferred).
- Run detection every 3rd frame to limit CPU/GPU load. Reuse last detections for intermediate frames.
- Fallback when model missing: disable object labels and keep LiDAR depth-zone obstacle alerts active.

`DetectionFusion.swift`:
- For each detection bbox:
  - take center 20% rectangle
  - sample LiDAR depth median
  - if valid depth exists, estimate distance
  - map bbox center x to left/center/right zone
- Output hazard cues sorted by nearest distance.

### 12.3 Step/Curb Advisory

Advisory only.

Algorithm:
- use center-lower depth region
- estimate local ground plane in lower third
- compute height residuals ahead (1-2m)
- if upward step 0.08-0.25m over <0.30m horizontal span => "Possible step up ahead"
- if downward drop >0.10m with missing support => "Possible drop or curb ahead, use caution"
- require confidence >= 0.7 and 3 consecutive frames before speaking

Never emit if confidence low.

### 12.3a Outdoor NIR/Sunlight Handling

- Compute mean RGB luminance from downsampled `capturedImage`.
- Degrade LiDAR immediately (do not wait for ratio threshold) when: high ambient luminance AND sudden uniform confidence collapse in lower FOV (ground-plane solar saturation signature) over 2 consecutive frames.
- Also degrade when luminance is high and overall LiDAR validRatio < 0.20.
- In degraded mode: do not claim LiDAR distances; rely on vision detections + conservative "object detected" cues without precise range unless confidence is high.
- Re-enable LiDAR ranging when validRatio recovers and lower-FOV confidence normalizes for 10 consecutive frames.

### 12.4 Outdoor Feedback Policy

Priority:
1. urgent nearby obstacle
2. possible drop/curb (advisory)
3. moving vehicle/bicycle hazard
4. turn instruction
5. scene summary

Rate limits:
- hazard speech 2s
- turn speech 10s unless maneuver distance threshold crossed
- location uncertain 15s

## 13. UI/Accessibility Details

### 13.1 VoiceOver and Motor Accessibility

- Every button has `accessibilityLabel` and `accessibilityHint`.
- Mode picker uses segmented control with labels.
- Status changes use `UIAccessibility.post(notification: .announcement, argument:)`.
- "Read surroundings" is always visible in Awareness mode.
- All controls must be operable via VoiceOver, Switch Control, and Full Keyboard Access.
- Do not require custom gestures for core actions; provide equivalent on-screen buttons.
- Support Dynamic Type and Bold Text.

### 13.2 Haptics/Audio

- Respect silent mode for tones; haptics still allowed when enabled.
- Provide mute toggles.
- Do not play tones when VoiceOver is speaking.

### 13.3 Visual

- Default dark theme.
- High-contrast option.
- Text minimum 17pt dynamic type.

## 14. Testing Plan

### 14.1 Unit Tests (XCTest)

`RANSACPlaneEstimatorTests`:
- synthetic plane + outliers => correct normal and inlier ratio.
- no plane => nil.

`WalkableSpaceEstimatorTests`:
- flat floor => center walkable.
- obstacle in center => center blocked, side walkable.
- missing floor support => uncertain/drop-off warning.
- direction hysteresis prevents flip-flop.

`ObstacleAnalyzerTests`:
- nearest zone selection.
- invalid depth ignored.
- percentile robustness.

`FeedbackPolicyEngineTests`:
- urgent priority.
- cooldown suppression.
- no "clear" when unreliable.

`PlaceMapStoreTests`:
- CRUD metadata and file lifecycle.
- delete removes payload.

`RouteGuidanceEngineTests`:
- cue distances.
- location uncertain behavior.

### 14.2 Manual Device Matrix

| Scenario | Expected |
|---|---|
| Dark room, no lights | Depth view shows structure; no flashlight used |
| Chair in center | Awareness says center obstacle with distance |
| Clear hallway | Path clear forward / center clear |
| Narrow passage | Narrow/veer cue, not oscillating |
| Glass door | Uncertain/obstacle caution; no false clear |
| Saved map rescan | Relocalizes and reports pose |
| Changed furniture | Relocalization uncertain or map update suggested |
| Outdoor route | Turn cues at 25m/10m; location uncertain when GPS poor |

### 14.3 Performance

Use Instruments:
- Time Profiler: frame callback < 16ms average processing budget.
- Allocations: no steady growth over 20 min.
- Energy Log: 10 min indoor scan without thermal warning.

## 15. Risks and Mitigations

| Risk | Mitigation |
|---|---|
| Drop-off false negative | Mark unknown floor as uncertain; never claim clear; require floor support. |
| Direction oscillation | Hysteresis + temporal smoothing over 5 frames. |
| ARSession interruptions | Handle `sessionWasInterrupted`/`interruptionEnded`; pause/resume feedback. |
| Model too slow outdoors | Use YOLOv8n 640 with every-3rd-frame inference (or 320 input); fuse with latest depth. |
| ARWorldMap fails to relocalize | User-selected map, scan guidance, fallback to live awareness. |
| Battery drain | Disable environment texturing; reduce processing rate; pause when backgrounded. |

## 16. Implementation Sequence (Day-by-Day for Junior Engineer)

1. **Day 1-2:** M0 bootstrap, settings, permissions, unsupported screen.
2. **Day 3-5:** M1 ARSessionManager, DepthSampler, DepthRenderer, VisualModeView.
3. **Day 6-8:** M2 ObstacleAnalyzer, FeedbackPolicyEngine, Speech/Haptics, AwarenessModeView.
4. **Day 9-12:** M3 PointCloudBuilder, RANSACPlaneEstimator, WalkableSpaceEstimator, overlay, cues.
5. **Day 13-15:** M4 PlaceMapStore, RelocalizationService, Places UI, device tests.
6. **Day 16-20:** M5 LocationService, RouteGuidanceEngine, VisionObjectDetector, DetectionFusion, outdoor UI/tests.
7. **Day 21-23:** M6 MetalDepthProcessor + compute shaders + backend parity tests.
8. **Day 24-26:** M7 PHASE/HRTF spatial audio + motion-linked listener + stereo fallback.
9. **Day 27-30:** M8 semantic segmentation model integration + RGB-D traversability fusion.
10. **Day 31-33:** M9 topological map graph + indoor route planner + relocalization-gated guidance.
11. **Day 34-36:** M10 hazard tracking + constant-velocity prediction + optional EKF + device tuning.

## 17. M6 - Metal Compute and GPU Rendering (Build, Keep as Selectable Path)

### 17.1 Files

```text
NightView/Rendering/Metal/
  MetalDepthProcessor.swift
  DepthCompute.metal
  OverlayComposer.metal
```

### 17.2 `DepthCompute.metal`

Implement kernels:
- `normalizeDepth`: input Float32 depth + UInt8 confidence -> normalized float + validity mask.
- `zoneReduce`: parallel reduction over zone regions to compute min/valid count/confidence sum (atomic per zone or threadgroup reduction).
- `temporalVariance`: update rolling 5-frame mean/M2 and output variance mask.
- `sobelGradient`: 3x3 Sobel on downscaled depth for discontinuity map.

### 17.3 `MetalDepthProcessor.swift`

- Create `MTLDevice`, command queue, compute pipelines at startup.
- Shared/managed buffers for depth, confidence, zone outputs, variance history.
- Per frame: dispatch `normalizeDepth` + `zoneReduce` + `sobelGradient`; read back only small zone-result buffer (not full image) to CPU.
- Runtime switch: `UserSettings.computeBackend = .metal | .accelerate`.
- Verification: in debug, run both backends on same frame and assert zone nearest distances within 0.05m.

## 18. M7 - PHASE/HRTF Spatial Audio

### 18.1 Files

```text
NightView/Feedback/
  SpatialAudioService.swift
  PhaseAudioEngine.swift
```

### 18.2 Implementation

- Baseline: existing `ToneService` stereo panning.
- PHASE path (iOS 15+; use when available):
  - Create `PHASEEngine`, `PHASEEnvironment`, `PHASEListener`.
  - Create sound sources for left/center/right hazard cues and route cue.
  - Bind source positions to 3D coordinates from `SceneModel` (x from bearing, y 0, z negative forward distance).
  - Update listener orientation from `CMDeviceMotion.attitude` (CoreMotion) so audio stays head/world-relative.
  - Use HRTF spatialization profile.
- Fallback: if PHASE unavailable or no headphones/motion permission denied, use stereo panning.
- Ducking: lower hazard ambient layer during speech; urgent cues preempt.

## 19. M8 - Semantic Segmentation (Outdoor RGB-D)

### 19.1 Files

```text
NightView/Vision/
  SemanticSegmentationService.swift
  SegmentationFusion.swift
Resources/Models/
  TraversabilitySegmentation.mlpackage (quantized INT8, MobileNetV3/DeepLabV3-Mobile class)
```

### 19.2 Implementation

- Use Apple-native segmentation first where applicable:
  - `VNGeneratePersonSegmentationRequest` for person separation (quality level balanced, run every 3-5 frames).
  - Add person mask as non-traversable dynamic obstacle class.
- For general traversability, use a lightweight quantized CoreML model (INT8, MobileNetV3 or DeepLabV3-Mobile profile; avoid full DeepLabV3):
  - classes mapped to traversable/non-traversable: sidewalk/path, road, grass, water, stairs/curb, obstacle/vehicle.
  - run every 5th frame (or every 10th in serious thermal state; suspended in critical).
- Fuse segmentation mask with LiDAR depth:
  - for each sampled mask pixel, map to depth sample and compute world height above floor.
  - classify traversable only if class is sidewalk/path/floor-like and no obstacle height.
  - mark road/water/grass as non-preferred/blocked depending on class policy.
- Output feeds `SceneModel` as semantic traversability overlay/cue.
- Fallback: if model unavailable or thermal serious/critical, use geometric LiDAR-only traversability.

## 20. M9 - Topological Indoor Navigation (Saved Maps)

### 20.1 Files

```text
NightView/Mapping/
  TopologicalMap.swift
  WaypointGraph.swift
  IndoorRoutePlanner.swift
```

### 20.2 Implementation

- Extend place map with optional `TopologicalMap`:
  - nodes: waypoint id, name ("entrance", "kitchen door"), position in map coordinates, radius, accessibility tags.
  - edges: from/to node ids, traversable, clearance score, `traversabilityClass` (`smooth`, `carpet`, `gravel`, `incline`, `threshold`, `unknown`), last verified date.
- Create flow (accessible, non-visual): after relocalization, user can drop waypoint at current pose via VoiceOver action / rotor action / sustained two-finger hold gesture (3s) with speech confirmation. No sighted-only UI required.
- Edge annotation: derive `traversabilityClass` from M8 segmentation when available; otherwise default `unknown` and allow manual tag.
- Planner: Dijkstra/A* over waypoint graph (small graph, <100 nodes), cost = distance * class weight * (1/clearance score).
- Guidance: "Walk toward kitchen door, 3 meters ahead-left" using current relocalized pose + next waypoint bearing/distance.
- Safety: if relocalization confidence drops below threshold, suspend turn-by-turn and fall back to live walkable-space cues.

## 21. M10 - Predictive Dynamic Hazard Tracking

### 21.1 Files

```text
NightView/Analysis/
  HazardTracker.swift
  MotionPredictor.swift
```

### 21.2 Implementation

- Track detected outdoor hazards across frames by nearest-centroid + class match (IoU when available).
- Maintain per-track state: position (bearing, distance), velocity, lastSeen, confidence, class.
- Prediction:
  - baseline: constant-velocity extrapolation.
  - class-aware horizon: pedestrian 0.5s, bicycle/scooter 1.0s, vehicle 1.2s (max 1.2s). Horizon compensates processing latency and object speed.
  - optional EKF (Accelerate matrix math): state `[x,z,vx,vz]`, measurement `[x,z]` from depth-fused detection, process noise tuned per class.
- Use predicted position for urgency escalation ("Bicycle approaching left").
- Never predict beyond class horizon; drop stale tracks after 1.0s unseen.
- Use `CMDeviceMotion` user acceleration/attitude to compensate device motion.
- Announce only when predicted path intersects user corridor within horizon and confidence >= threshold.

## 22. Updated Milestone Sequence

| Milestone | Scope |
|---|---|
| M0 | Bootstrap, settings, permissions, unsupported-device screen |
| M1 | ARKit depth capture + depth heatmap + center distance |
| M2 | Zone obstacle analysis + Awareness mode speech/haptics |
| M3 | Walkable-space estimator + direction cues + visual overlay |
| M4 | Place map CRUD + relocalization |
| M5 | Outdoor route guidance + vision hazard cues |
| M6 | Metal compute + GPU rendering selectable path |
| M7 | PHASE/HRTF spatial audio with stereo fallback |
| M8 | RGB-D semantic segmentation with geometric fallback |
| M9 | Topological indoor navigation over saved maps |
| M10 | Predictive dynamic hazard tracking (constant-velocity + optional EKF) |

## 23. Definition of Done

The project is done when:
- M0-M10 are implemented and behind feature flags where appropriate.
- M0-M4 pass acceptance on a LiDAR iPhone Pro.
- M5 passes outdoor safety/uncertainty acceptance on lighted streets.
- M6 Metal backend passes parity tests against Accelerate backend.
- M7 PHASE path works with fallback to stereo panning.
- M8 segmentation path works with fallback to geometric LiDAR-only traversability.
- M9 topological guidance suspends on low relocalization confidence.
- M10 prediction uses class-aware horizon (pedestrian 0.5s, bicycle/scooter 1.0s, vehicle 1.2s; max 1.2s) and drops stale tracks after 1.0s unseen.
- All unit tests pass.
- Manual device matrix completed with recorded results in `docs/plans/test-results.md`.
- No P0/P1 crashes, no privacy violations, no unsafe "clear/safe/cross" announcements on low confidence.
