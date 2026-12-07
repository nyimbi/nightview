# NightView Extension Specification: Multimodal Sensor & Wearable Expansion

## 1. Document Control

| Field | Value |
|---|---|
| Document | Extension software specification |
| Version | 0.1 (draft) |
| Date | 2026-12-07 |
| Status | Proposed |
| Inputs | `docs/2.md` (raw extension ideas), `docs/software-specification.md`, `docs/plans/2026-12-07-nightview-implementation-plan.md` |
| Product | NightView iOS app |

## 2. Summary

This extension expands NightView beyond rear LiDAR/RGB/IMU/GPS into a multimodal sensing system. The goal is to close blind spots that pure camera+LiDAR cannot solve well: rear/occluded dynamic hazards, vertical displacement (stairs/elevators/drop-offs), hands-busy interaction, indoor localization in textureless spaces, and near-field object interaction.

The extension is additive. Existing M0-M10 behavior remains the baseline. New sensors feed a shared `SceneModel`/`FeedbackPolicyEngine` through normalized evidence events with confidence, timestamp, and source provenance.

## 3. Goals

- Detect rear/occluded approaching hazards using on-device passive acoustic sensing.
- Improve stair/drop-off/elevator detection using barometric altimeter + motion fusion.
- Stabilize egomotion and heading using Apple Watch IMU / PDR when available.
- Add near-field interaction mode using front TrueDepth camera.
- Add deterministic indoor anchors via NFC and optional BLE/UWB/Wi-Fi RTT.
- Add wearable haptics and hands-free gestures (Apple Watch, AirPods).
- Preserve on-device privacy, conservative safety language, and low cognitive load.

## 4. Non-Goals

- No cloud audio/video upload.
- No active sonar emission.
- No medical diagnosis (heart-rate/stress signals are context hints only).
- No requirement for external anchors; anchors are optional enhancements.
- No claim of guaranteed hazard detection.

## 5. Consolidated Capability Map (from docs/2.md)

| Capability | Sensor/API | Primary value | Priority |
|---|---|---|---|
| Passive acoustic event detection (PAED) | Microphone + SoundAnalysis/CoreML | Rear/occluded dynamic hazards (vehicles, bikes, sirens, voices) | P1 |
| Vertical displacement fusion | CMAltimeter + CoreMotion | Stairs/elevators/drop-off confidence | P1 |
| Wearable egomotion/PDR | Apple Watch IMU via WatchConnectivity | Stable heading/step dead reckoning, phone-handling independence | P2 |
| TrueDepth near-field mode | Front TrueDepth AVFoundation depth | <0.5m interaction, keypad/object/table guidance | P2 |
| UWB ranging | NearbyInteraction/CoreLocation UWB | Last-meter anchor/companion ranging | P3 |
| NFC anchor localization | CoreNFC | Deterministic tap-to-localize anchors | P3 |
| BLE beacon localization | CoreBluetooth/CoreLocation iBeacon | Micro-localization in mapped venues | P3 |
| Wi-Fi RTT positioning | CoreLocation/802.11mc (where available) | Indoor positioning without beacons | P3 |
| Magnetic fingerprinting | CoreMotion magnetometer | Textureless-corridor localization fallback | P3 |
| Ambient light sensor | UIScreen/Environment/ALS where available; camera-luma fallback | Dark-adaptation UI and LiDAR confidence weighting | P3 |
| Watch haptics | WatchKit haptics | Hands-free left/right steering cues | P2 |
| AirPods spatial/head tracking/gestures | PHASE + CMHeadphoneMotionManager | Head-locked audio, nod/shake controls | P3 |

## 6. Functional Requirements

### 6.1 Shared Extension Framework

| ID | Requirement | Priority |
|---|---|---|
| FR-X1 | App shall represent sensor evidence as normalized events (`source`, `timestamp`, `confidence`, `payload`, `validity`). | Must |
| FR-X2 | FeedbackPolicyEngine shall arbitrate LiDAR, vision, acoustic, vertical-motion, and wearable events by priority/cooldown. | Must |
| FR-X3 | Every new sensor shall be permission-gated with clear purpose text and graceful fallback when unavailable/denied. | Must |
| FR-X4 | All processing shall be on-device by default. | Must |
| FR-X5 | App shall expose per-sensor enable/disable controls. | Should |

### 6.2 PAED (P1)

| ID | Requirement | Priority |
|---|---|---|
| FR-AU1 | App shall classify ambient audio on-device for hazard classes: siren, vehicle, bicycle/bell, horn, shouting, dog bark (configurable). | Must |
| FR-AU2 | App shall emit hazard evidence with confidence and coarse bearing (`rear/left/right/front/unknown`). | Must |
| FR-AU3 | Acoustic hazards shall preempt non-urgent route narration but not suppress urgent collision haptics. | Must |
| FR-AU4 | No raw audio shall be stored or transmitted. | Must |
| FR-AU5 | Microphone capture shall run only while mode is active and user has granted permission. | Must |

### 6.3 Barometer/Vertical Motion (P1)

| ID | Requirement | Priority |
|---|---|---|
| FR-V1 | App shall read relative altitude/pressure changes via CMAltimeter when available. | Must |
| FR-V2 | App shall fuse altitude delta, vertical acceleration, and attitude to classify `level`, `stairs_up`, `stairs_down`, `elevator`, `possible_dropoff`. | Must |
| FR-V3 | Vertical-motion evidence shall raise confidence of drop-off/stair cues but never assert certainty without geometric corroboration. | Must |
| FR-V4 | Barometer baseline shall reset on session start and be recalibrated opportunistically. | Should |

### 6.4 Wearable IMU / PDR (P2)

| ID | Requirement | Priority |
|---|---|---|
| FR-W1 | App shall ingest Apple Watch motion samples via WatchConnectivity when paired/watch app installed. | Should |
| FR-W2 | App shall compute PDR step/heading estimates and expose "phone heading" vs "body heading" when available. | Should |
| FR-W3 | Hazard direction cues shall prefer body heading when confidence is higher. | Should |
| FR-W4 | Timestamp sync shall align watch samples to phone timeline within 100 ms target. | Should |

### 6.5 TrueDepth Near-Field (P2)

| ID | Requirement | Priority |
|---|---|---|
| FR-TD1 | App shall provide a Near-Field mode using front TrueDepth depth on supported devices. | Should |
| FR-TD2 | Near-field mode shall show distance/readout for objects within 0.05-1.0 m. | Should |
| FR-TD3 | Near-field mode shall reuse DepthAnalyzer/renderer with TrueDepth-specific calibration. | Should |

### 6.6 Anchors / Indoor Positioning (P3)

| ID | Requirement | Priority |
|---|---|---|
| FR-AN1 | App shall read NFC tags and resolve mapped anchor IDs to saved places/waypoints. | Should |
| FR-AN2 | App shall support UWB ranging to known anchors/companions when hardware available. | Could |
| FR-AN3 | App shall support BLE beacon observation for coarse venue localization. | Could |
| FR-AN4 | App shall use Wi-Fi RTT where available as optional position input. | Could |
| FR-AN5 | Anchor observations shall be fused as confidence-weighted localization evidence, not sole truth. | Must |

### 6.7 Wearable Output / Gestures (P2/P3)

| ID | Requirement | Priority |
|---|---|---|
| FR-G1 | App shall send left/right steering haptic cues to Apple Watch when available. | Should |
| FR-G2 | App shall support AirPods head nod/shake gestures for confirm/cancel actions. | Could |
| FR-G3 | Head-tracked spatial audio shall keep source world-locked when motion data is available; fallback to stereo panning. | Should |

## 7. Architecture Additions

```mermaid
flowchart TD
    A[Existing LiDAR/RGB/IMU/GPS Pipeline] --> F[Sensor Fusion Bus]
    AU[Microphone PAED] --> F
    B[Barometer/Altimeter] --> F
    W[Watch IMU/PDR] --> F
    TD[TrueDepth Near-Field] --> F
    N[NFC/UWB/BLE/Wi-Fi RTT/Magnetometer] --> F
    F --> SM[SceneModel + LocalizationModel]
    SM --> P[FeedbackPolicyEngine]
    P --> SP[Speech]
    P --> H[Phone Haptics]
    P --> WH[Watch Haptics]
    P --> SA[Spatial Audio / PHASE]
    G[Head Gestures / Watch Input] --> P
```

### 7.1 New Modules

```text
NightView/
  Audio/
    AcousticEventDetector.swift
    AudioCaptureService.swift
  Motion/
    BarometerService.swift
    VerticalMotionEstimator.swift
  Wearables/
    WatchConnectivityService.swift
    WatchHapticsService.swift
    HeadphoneMotionService.swift
  NearField/
    TrueDepthCaptureService.swift
  Anchors/
    NFCLocalizationService.swift
    UWB ranging service (runtime-gated; scaffolded as UWBRangingService.swift)
    BLEBeaconService.swift
  Fusion/
    SensorEvidence.swift
    SensorFusionBus.swift
```

## 8. Safety, Privacy, Permissions

- New permissions: Microphone, NFC, Nearby Interaction, Bluetooth, Motion/Fitness (watch), Health only if heart-rate feature is explicitly enabled later.
- Raw audio never stored. Only event labels/confidence/timestamps kept in-memory.
- Stress/heart-rate signals, if added, are advisory context only; no medical claims.
- Anchor/ranging failures must fall back to existing LiDAR/vision behavior.

## 9. Milestones

| Milestone | Scope |
|---|---|
| X0 | Extension framework (`SensorEvidence`, fusion bus, settings/permissions) |
| X1 | PAED on-device acoustic hazard detection + feedback integration |
| X2 | Barometer + vertical motion fusion into stair/drop-off cues |
| X3 | Watch connectivity, PDR heading, watch haptics |
| X4 | TrueDepth near-field mode |
| X5 | NFC/UWB/BLE/Wi-Fi RTT anchor localization |
| X6 | AirPods head-tracking/gesture controls + final tests |

## 10. Acceptance Criteria

- App builds/tests with extension modules enabled.
- PAED emits on-device hazard events and no raw audio is persisted.
- Vertical-motion fusion produces stair/drop-off/elevator evidence states.
- Watch/anchor/TrueDepth features degrade gracefully when unavailable.
- FeedbackPolicyEngine prioritizes urgent collision > acoustic rear hazard > route narration.
- Test results documented with simulator evidence and explicit on-device blockers.

## 11. Risks / Open Questions

- Microphone false positives in noisy streets.
- Barometer drift/weather sensitivity.
- Watch connectivity latency and timestamp alignment.
- UWB/Wi-Fi RTT availability is device/infrastructure dependent.
- App Store/privacy review for microphone/NFC/bluetooth/nearby-interaction permissions.

## 12. Critique and Revision Notes

### Critique
- **Scope risk:** docs/2.md mixes production-ready sensors with research-grade/limited-availability APIs (Wi-Fi RTT, magnetic fingerprinting, stress inference). Implementing all equally would dilute safety.
- **Audio risk:** PAED false positives/negatives are common; must be confidence-gated and never override immediate LiDAR collision warnings.
- **Session conflict:** TrueDepth front camera cannot run as the same ARKit rear world-tracking session; requires explicit mode switch and shared analyzer contract.
- **Watch complexity:** a real Watch app adds a watchOS target and pairing UX. For this repo, implement phone-side WatchConnectivity + haptics protocol and a compile-safe scaffold; physical watch validation is blocked without hardware.
- **UWB/RTT availability:** NearbyInteraction/Wi-Fi RTT are hardware/infrastructure dependent and partially entitlement-gated. Implement feature-detected scaffolds and fallback behavior.
- **Health/stress:** excluded from implementation due to HealthKit/privacy/medical-classification risk.

### Revisions applied
- Prioritize P1 (PAED, barometer/vertical fusion) and P2 (watch connectivity scaffold, TrueDepth mode) for code-complete implementation.
- Mark Wi-Fi RTT and magnetic fingerprinting as experimental scaffolds behind feature flags; no hard dependency.
- Exclude heart-rate/stress modulation from v1 extension implementation.
- Require explicit session handoff for TrueDepth near-field mode.
- Require all new events to carry `source`, `confidence`, `timestamp`, and `isActionable`.
