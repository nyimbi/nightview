# NightView Extension Implementation Plan (Sensors/Wearables)

## 1. Inputs
- `docs/2.md` (raw idea)
- `docs/extension-sensors-spec.md` (spec + critique)
- Existing codebase in `NightView/`

## 2. Decisions (fixed)
- Use **SoundAnalysis** `SNAudioStreamAnalyzer` + `SNClassifySoundRequest` for PAED on-device classification.
- Use **CMAltimeter** + **CMDeviceMotion** for vertical-motion fusion; no custom EKF library.
- Use **WatchConnectivity** phone-side service and a haptic cue protocol; no watchOS target required for compile.
- Use **AVCaptureDevice.DeviceType.builtInTrueDepthCamera** for near-field depth session (separate mode/session from ARKit world tracking).
- Use **CoreNFC** NDEF scan scaffold and **NearbyInteraction**/BLE scaffolds with runtime feature detection.
- Exclude health/stress inference and magnetic-fingerprint production logic (experimental only).
- All new features behind `UserSettings` toggles and unavailable-device fallbacks.

## 3. File Plan

```text
NightView/Fusion/
  SensorEvidence.swift
  SensorFusionBus.swift
NightView/Audio/
  AudioCaptureService.swift
  AcousticEventDetector.swift
NightView/Motion/
  BarometerService.swift
  VerticalMotionEstimator.swift
NightView/Wearables/
  WatchConnectivityService.swift
  WatchHapticsService.swift
  HeadphoneMotionService.swift
NightView/NearField/
  TrueDepthCaptureService.swift
NightView/Anchors/
  NFCLocalizationService.swift
  UWBRangingService.swift
  BLEBeaconService.swift
NightViewTests/
  SensorFusionBusTests.swift
  VerticalMotionEstimatorTests.swift
  AcousticEventDetectorTests.swift
```

## 4. Milestones

### X0 Framework
- Add `SensorEvidence` (source, kind, confidence, timestamp, label, bearing, isActionable).
- Add `SensorFusionBus` to keep latest evidence and produce feedback-priority events.
- Add settings toggles: `acousticsEnabled`, `barometerEnabled`, `watchEnabled`, `trueDepthEnabled`, `anchorsEnabled`.

### X1 PAED
- `AudioCaptureService`: install tap on `AVAudioEngine` input, convert to analyzer format.
- `AcousticEventDetector`: SoundAnalysis request; map labels to hazard classes (`siren`, `vehicle_horn`, `bicycle`, `dog_bark`, `unknown`); emit evidence.
- Integrate into `SceneAnalyzer`/`AppState`; FeedbackPolicyEngine preempts route narration for high-confidence acoustic hazards.

### X2 Barometer/vertical
- `BarometerService`: start CMAltimeter relative altitude updates.
- `VerticalMotionEstimator`: classify level/stairs_up/stairs_down/elevator/possible_dropoff from altitude delta + vertical acceleration window.
- Fuse into SceneModel warning/confidence.

### X3 Wearables
- `WatchConnectivityService`: WCSession activate/sendMessage for haptic cues.
- `WatchHapticsService`: left/right/urgent cue protocol.
- `HeadphoneMotionService`: CMHeadphoneMotionManager start/stop; yaw for head-relative audio.

### X4 TrueDepth near-field
- `TrueDepthCaptureService`: AVCaptureSession with `.builtInTrueDepthCamera` + depth output; publish nearest center distance.
- Add Near-Field mode in UI and settings.

### X5 Anchors
- `NFCLocalizationService`: NFCNDEFReaderSession scan and anchor ID parse.
- `UWBRangingService`: NearbyInteraction session scaffold (feature-detected).
- `BLEBeaconService`: beacon scan scaffold.

### X6 Verify
- Add unit tests for fusion, vertical estimator, acoustic mapping.
- Run xcodebuild build/test.
- Update `docs/plans/test-results.md` with concrete simulator evidence and hardware blockers.

## 5. Feedback Priority (fixed)
1. urgent collision (LiDAR/walkable)
2. possible drop-off/stairs (LiDAR+vertical fusion)
3. acoustic rear/occluded hazard (high confidence)
4. route turn
5. informational summary

## 6. Acceptance
- Build succeeds.
- Existing + new tests pass.
- New modules compile and are wired through AppState/SceneAnalyzer/FeedbackPolicyEngine.
- Unavailable hardware paths fail safe (no crash, no false “safe”).
