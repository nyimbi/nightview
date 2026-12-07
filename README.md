# NightView

NightView turns an iPhone Pro's LiDAR into a quiet, flashlight-free way to sense nearby space.

Point the phone ahead and NightView reads depth instead of visible light. It can speak distances, pulse haptics when something is close, suggest a walkable direction in darkness, or show a live depth heatmap for sighted users moving through a dark room.

## Why this exists

A dark room is a different problem depending on who you are.

- **For blind and low-vision people**, the useful question is not "what does the camera see?" but "what is around me right now?" NightView aims to answer that with short, confidence-gated cues: *center clear*, *obstacle left, 0.9 meters*, *veer right*, *camera may be covered*.
- **For sighted people**, the need is simpler but common: you want to cross a bedroom, check on a child, find a doorway, or move through a hallway without blasting a flashlight and waking everyone up.
- **For both**, LiDAR is interesting because it measures geometry with invisible infrared light. In total darkness, a normal camera fails; depth can still describe walls, furniture, openings, and nearby obstacles.

NightView is a prototype for that idea: a small iPhone app that makes spatial awareness available when light is low, absent, or inaccessible.

## Screenshots

| Awareness | Visual | Places |
|---|---|---|
| ![Awareness](docs/screenshots/01-awareness-after.png) | ![Visual](docs/screenshots/02-visual-after.png) | ![Places](docs/screenshots/03-places-after.png) |

| Outdoor | Settings |
|---|---|
| ![Outdoor](docs/screenshots/04-outdoor-after.png) | ![Settings](docs/screenshots/05-settings-after.png) |

## What you can do with it

- **Scan a dark room without a flashlight.** Hold the phone forward and get a live depth view of the space in front of you.
- **Hear what's nearby.** Use Awareness mode for spoken distance summaries like left/center/right obstacle cues and path direction.
- **Feel proximity.** Haptics intensify as obstacles get closer, so you can keep audio quiet when needed.
- **Find a walkable direction.** In total darkness, NightView estimates floor/walkable space and suggests a direction when confidence is high enough.
- **Measure distance to what's ahead.** Use the center crosshair/distance readout to understand how far a wall, chair, or doorway is.
- **Save a place map and relocalize.** Capture a room map (ARWorldMap) and later scan to estimate where you are in that saved place.
- **Plan outdoor guidance (extension).** Combine route cues with on-device perception hooks for lighted-street situational awareness.

## Motivations

- **Night navigation at home:** move through familiar spaces after lights-out without disturbing others.
- **Accessibility-first sensing:** give blind/low-vision users a fast "what's near me" layer that complements cane/dog/O&M skills.
- **Caregiving moments:** check a room quietly at night without turning on lights.
- **Low-light confidence:** understand the shape of an unfamiliar dark room before stepping in.
- **Spatial computing for good:** use LiDAR for practical human assistance, not just demos.

NightView is built as an on-device, privacy-minded prototype: depth is processed locally, and no raw camera/depth/GPS frames/maps are stored by default.

The project also includes planned/implemented extensions from the spec: total-darkness walkable-path guidance, saved place maps with relocalization, and outdoor lighted-street guidance (GPS/map + camera/LiDAR perception).

> **Safety notice:** NightView is an advisory assistive prototype. It may miss hazards including stairs, drop-offs, glass, mirrors, thin objects, curbs, vehicles, and moving obstacles. It is **not** a replacement for a white cane, guide dog, orientation and mobility training, or personal judgment. Never treat output as "safe to walk/cross".

## Status

- XcodeGen project builds for iOS Simulator.
- Unit tests pass (12 tests).
- Physical LiDAR-device runtime validation is required for real ARKit/LiDAR behavior.

See:
- `docs/software-specification.md` (product spec)
- `docs/plans/2026-12-07-nightview-implementation-plan.md` (implementation plan)
- `docs/plans/test-results.md` (automated test results / manual matrix status)
- `docs/1.md` (LiDAR/AVFoundation notes)

## Features (implemented in code)

### Indoor (LiDAR)
- ARKit session capture (`sceneDepth`/`smoothedSceneDepth`, confidence, camera intrinsics/transform).
- Depth sampling with row-stride-safe buffer access.
- Zone obstacle analysis (left/center/right) with confidence gating.
- Walkable-space estimator (hybrid ARKit plane anchor + RANSAC floor fit fallback, direction/clearance scoring).
- Feedback policy engine (priority/cooldown/preemption).
- Speech (AVSpeechSynthesizer) and haptics (CoreHaptics fallback to UIKit haptics).
- Tone/spatial-audio baseline (AVAudioEngine panning) and PHASE-capable scaffold.
- Visual depth rendering (heatmap/grayscale/contour mode setting) with center distance and walkable overlay.

### Mapping / relocalization
- Place map CRUD metadata store (`PlaceMapStore`).
- ARWorldMap save/load flow.
- Relocalization service state/confidence reporting.

### Outdoor (extension)
- CoreLocation/MapKit walking route planning.
- Vision object detection + LiDAR depth fusion scaffolding.
- Hazard tracking + class-aware motion prediction (horizon-capped).

### M6-M10 scaffolding/integration
- Metal compute processor + `DepthCompute.metal` kernels (selectable backend path).
- Semantic segmentation service/fusion hooks.
- Topological map graph + indoor route planner (A*).
- Test suite for core pure logic.

## Requirements

- macOS with Xcode 16+ (project generated with XcodeGen)
- iOS 17+ target
- **LiDAR iPhone Pro** for real depth features (iPhone 12 Pro or newer Pro models)
- Camera permission (required)
- Location/Motion permissions (Outdoor mode)

> iPhone XS Max / non-LiDAR devices: app may install, but LiDAR sceneDepth features are unsupported.

## Project layout

```text
NightView/
  App/          App entry/state/routing
  Capture/      ARKit session + frame snapshot + authorization
  Analysis/     Depth sampling, obstacle/walkable analysis, prediction
  Navigation/   Location/route guidance
  Mapping/      Place maps, relocalization, topological graph/planner
  Vision/       Object detection, segmentation, fusion
  Feedback/     Speech/haptics/tones/spatial audio/feedback policy
  Rendering/    Depth renderer, overlays, Metal processor/shaders
  UI/           SwiftUI screens
  Settings/     Defaults and persisted settings
NightViewTests/ Unit tests
docs/           Spec, plan, test results
```

## Build

Generate project (if needed):

```bash
xcodegen generate
```

Build (simulator):

```bash
xcodebuild -project NightView.xcodeproj -scheme NightView \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/nightview-dd build CODE_SIGNING_ALLOWED=NO
```

## Test

```bash
xcodebuild -project NightView.xcodeproj -scheme NightView \
  -destination 'platform=iOS Simulator,id=<SIMULATOR_ID>' \
  -derivedDataPath /tmp/nightview-dd test CODE_SIGNING_ALLOWED=NO
```

Latest local result: **TEST SUCCEEDED** (12 tests, 0 failures). See `docs/plans/test-results.md`.

## Install on a physical iPhone

1. Connect/pair an iPhone (Developer Mode enabled).
2. Select the device destination in Xcode or use `xcodebuild` with device id.
3. Ensure signing/team settings are valid.
4. Run.

Example (device build):

```bash
xcodebuild -project NightView.xcodeproj -scheme NightView \
  -destination 'platform=iOS,id=<DEVICE_UDID>' \
  -derivedDataPath /tmp/nightview-device \
  -allowProvisioningUpdates build CODE_SIGNING_ALLOWED=YES
```

If Xcode reports `Developer Mode disabled`, enable it on the iPhone: Settings -> Privacy & Security -> Developer Mode.

## Privacy

- Core depth processing is intended to run on-device.
- No raw camera/depth/GPS frames/maps should be stored by default.
- Saved place maps are local and user-managed.

## Known limitations

- LiDAR range is limited (roughly up to ~5m) and field-of-view dependent.
- Glass/mirrors/shiny/dark/thin surfaces may produce unreliable depth.
- Drop-offs/stairs/curbs are difficult and must be treated conservatively.
- Outdoor GPS is coarse for foot-level guidance; route cues are macro-level.
- Object/segmentation models are not bundled by default in this repo; detection paths fall back safely.
- This repo has simulator build/test evidence, not full LiDAR on-device validation.

## Development notes

- Main implementation plan: `docs/plans/2026-12-07-nightview-implementation-plan.md`
- Spec: `docs/software-specification.md`
- If you change source files and regenerate with XcodeGen, re-run build/tests.

## License

GPL-3.0. See `LICENSE`.
