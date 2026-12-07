# NightView Test Results

## Automated verification (2026-12-07)

### Build
- Command: `xcodebuild -project NightView.xcodeproj -scheme NightView -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/nightview-dd build CODE_SIGNING_ALLOWED=NO`
- Result: **BUILD SUCCEEDED**

### Unit tests
- Command: `xcodebuild -project NightView.xcodeproj -scheme NightView -destination 'platform=iOS Simulator,id=1E9BF466-966C-4DB5-830D-693D15A4529A' -derivedDataPath /tmp/nightview-dd test CODE_SIGNING_ALLOWED=NO`
- Result: **TEST SUCCEEDED**
- Summary: `Executed 12 tests, with 0 failures (0 unexpected)`

Test suites executed:
- `FeedbackPolicyEngineTests` (2)
- `PlaceMapStoreTests` (2)
- `IndoorRoutePlannerTests` (2)
- `RouteGuidanceEngineTests` (2)
- `RANSACPlaneEstimatorTests` (2)
- `DepthSamplerTests` (1)
- `HazardTrackingTests` (1)

## Physical device status
- Paired physical device detected: `Nyimbi’s iPhone` (iPhone XS Max, iPhone11,6, no LiDAR). LiDAR-dependent modes cannot be fully validated on this device.
- Real LiDAR/ARKit walkability, relocalization, thermal behavior, PHASE head-locked audio, and outdoor street validation require a LiDAR iPhone Pro on-device manual run (see spec/manual matrix).

## Manual matrix (pending on LiDAR iPhone Pro)
- Dark room depth view without flashlight
- Chair/obstacle center/left/right alerts
- Walkable-path direction stability
- Glass/drop-off uncertainty behavior
- Place map create/relocalize/update/delete
- Outdoor route cues + location uncertainty + hazard cues

## Follow-up verification (after wiring pass)

- Rebuilt after wiring `TemporalVarianceMask` + occlusion/degradation hooks into `ObstacleAnalyzer` and hazard/segmentation fusion into `SceneAnalyzer`/feedback.
- `xcodebuild ... build CODE_SIGNING_ALLOWED=NO` => **BUILD SUCCEEDED**
- `xcodebuild ... test CODE_SIGNING_ALLOWED=NO` => **TEST SUCCEEDED** (12 tests, 0 failures)

Remaining blocker (environment/user action): on-device LiDAR runtime validation and XS Max install require physical LiDAR iPhone Pro and Developer Mode enabled on target device.

## Follow-up verification (parity/occlusion test pass)

- Added `MetalDepthProcessor.parityCheck()` (Accelerate vs Metal validRatio within 0.05 when Metal available).
- Added tests: `TemporalVarianceMaskTests`, `FeedbackOcclusionTests`.
- `xcodebuild ... build CODE_SIGNING_ALLOWED=NO` => **BUILD SUCCEEDED**
- `xcodebuild ... test CODE_SIGNING_ALLOWED=NO` => **TEST SUCCEEDED** (14 tests, 0 failures)

## Blocker (requires user/device)
- Manual LiDAR-device matrix remains pending because no LiDAR iPhone Pro is available in this environment.
- Paired physical device: `Nyimbi’s iPhone` (iPhone XS Max, iPhone11,6, no LiDAR). Install attempt failed: `Developer Mode disabled`.
- To complete on-device validation: provide/enable a LiDAR iPhone Pro with Developer Mode on, then run install + manual matrix (dark walkability, occlusion, drop-off uncertainty, relocalization, outdoor route/perception, PHASE audio).

## Extension (docs/2.md) verification (2026-12-07)

### Added
- `docs/extension-sensors-spec.md` (spec + critique/pushback)
- `docs/plans/2026-12-07-extension-sensors-plan.md`
- Fusion: `SensorEvidence`, `SensorFusionBus` (timestamped history + age/confidence filtering)
- Audio: `AudioCaptureService` (AVAudioSession `.playAndRecord`), `AcousticEventDetector` (SoundAnalysis mapping)
- Motion: `BarometerService` (CMAltimeter), `VerticalMotionEstimator` (sustained delta + hysteresis)
- Wearables: `WatchConnectivityService`/`WatchHapticsService`, `HeadphoneMotionService`
- Near-field/anchors scaffolds: `TrueDepthCaptureService`, `NFCLocalizationService`, `UWBRangingService`, `BLEBeaconService`
- Settings toggles and AppState wiring; FeedbackPolicyEngine handles acoustic/vertical evidence.

### Tests
- Added: `SensorFusionBusTests`, `VerticalMotionEstimatorTests`, `AcousticEventDetectorTests`
- `xcodebuild ... build CODE_SIGNING_ALLOWED=NO` => **BUILD SUCCEEDED**
- `xcodebuild ... test ...` => **TEST SUCCEEDED** (17 tests, 0 failures)

### Critique pushback (applied pragmatically)
- Applied: audio session category/route-safe setup, temporal age filtering in fusion bus, sustained-delta/hysteresis vertical classifier, elevated acoustic hazard priority above route/drop-off but below immediate collision, feature-detected anchor/wearable scaffolds.
- Deferred (needs hardware/large scope): full EKF/pose-graph fusion, custom CoreML urban-hazard audio model training, device-specific TrueDepth extrinsics calibration, production watchOS companion app, Wi-Fi RTT/magnetic-fingerprint production pipelines. These are documented as experimental/blocked.

### Hardware blockers
- No LiDAR iPhone Pro available for on-device LiDAR/ARKit/TrueDepth/PHASE validation.
- Paired `Nyimbi’s iPhone` (XS Max, no LiDAR) install blocked: Developer Mode disabled.
- Watch/UWB/NFC/BLE anchor validation requires corresponding hardware/entitlements.

## Camera-only fallback (M1b) verification (2026-12-07)

### Added
- `docs/camera-only-fallback-spec.md` (spec + critique/pushback)
- `NightView/Capture/DepthProvider/{DepthProvider,LiDARDepthProvider,MDEDepthProvider}.swift`
- `SceneModel.isMetricDepth` + `FrameSnapshot.depthIsMetric` + relative-language feedback when non-metric.
- RootView non-LiDAR ambient-light warning; AppState depth source kind.

### Tests
- Added: `FeedbackRelativeModeTests` (non-metric relative language, no absolute meters).
- `xcodebuild ... build CODE_SIGNING_ALLOWED=NO` => **BUILD SUCCEEDED**
- `xcodebuild ... test ...` => **TEST SUCCEEDED** (18 tests, 0 failures)

### Pushback / limits
- Accepted: total darkness impossible for passive RGB; no metric/"clear path" claims for unscaled MDE; RANSAC/drop-off metric assertions disabled for MDE; ANE-only preference when model present.
- Implemented pragmatically: DepthProvider abstraction + CoreML MDE loader (safe when model absent), relative-zone feedback, capability gating/UI warning.
- Not claimed: real MDE quality/perf on non-LiDAR hardware (no model bundled, no non-LiDAR device test); no 2D semantic traversability model bundled; no on-device thermal validation.
