# NightView Camera-Only Fallback Spec (M1b)

## 1. Summary
Add a camera-only low-light fallback for non-LiDAR iPhones. This is **not** a total-darkness replacement for LiDAR. RGB-only sensing requires ambient photons; in 0-lux darkness it cannot produce reliable geometry.

## 2. Goals
- Support low-light (not total-darkness) obstacle awareness on non-LiDAR devices.
- Abstract depth source behind `DepthProvider`.
- Provide relative proximity cues ("immediate/near/far") when metric depth is unavailable.
- Keep safety posture conservative: no absolute distance claims, no "clear path"/"safe" claims.

## 3. Non-Goals
- No total-darkness navigation on camera-only devices.
- No metric drop-off/stair guarantees without LiDAR.
- No bundled proprietary model weights required for build.

## 4. Requirements
- FR-C1: App detects LiDAR capability and selects `LiDARDepthProvider` or `MDEDepthProvider`.
- FR-C2: MDE provider runs only when ambient luminance/confidence is sufficient; otherwise emits `lowConfidence`.
- FR-C3: MDE path uses CoreML model when bundled (`DepthAnythingV2Small.mlmodelc`/configurable name); if absent, falls back to unavailable state (no fake depth).
- FR-C4: Feedback uses relative zones when depth is relative/unscaled.
- FR-C5: UI hides LiDAR-only total-darkness claims and shows "Requires ambient light" on camera-only devices.
- FR-C6: MDE inference is throttled (<=10 FPS target) and runs on ANE when model present.
- FR-C7: 3D RANSAC/drop-off metric assertions disabled for MDE mode.

## 5. Critique / Pushback (applied)
- Accepted: total darkness is physically impossible for passive RGB; absolute distance claims unsafe for unscaled MDE; RANSAC on MDE point clouds unreliable; negative-obstacle detection disabled for MDE.
- Applied: strict mode bifurcation, relative-zone feedback, no fake metric output, model-optional safe fallback.
- Pushback/limit: shipping a full quantized MDE model binary is not done here (licensing/size); pipeline is implemented with CoreML loader + safe fallback and tests. Real MDE quality requires bundling a vetted model and on-device tuning.

## Model (downloaded locally)
- Downloaded: `apple/coreml-depth-anything-v2-small` (Apache-2.0) `DepthAnythingV2SmallF16.mlpackage` via `hf download`.
- Compiled locally to `models/compiled/DepthAnythingV2SmallF16.mlmodelc` and copied to `NightView/Resources/Models/` (gitignored; not committed).
- `MDEDepthProvider` now defaults to `DepthAnythingV2SmallF16` with fallback to `DepthAnythingV2Small`.
