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
