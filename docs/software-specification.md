# NightView Software Specification

## 1. Document Control

| Field | Value |
|---|---|
| Product name | NightView |
| Document | Software specification |
| Version | 0.1 (draft) |
| Date | 2026-12-07 |
| Status | Proposed |
| Related document | `docs/1.md` (iPhone LiDAR/TrueDepth capture notes and AVFoundation examples) |

## 2. Summary

NightView is a small iPhone application that uses the rear LiDAR scanner on supported iPhone Pro models to capture and interpret scene depth in real time. The app presents environment information without requiring a visible flashlight.

NightView serves four primary use cases with shared perception and feedback foundations:

1. **Blind and low-vision environment awareness (home-focused):** convert LiDAR depth into non-visual feedback (speech, spatial audio, haptics) so a user can understand nearby obstacles, open space, and relative distances.
2. **Sighted low-light environment understanding:** render depth as a visual depth map, point cloud, or distance overlay so a user can understand room structure and object proximity in darkness without turning on a flashlight.
3. **Blind and low-vision outdoor street guidance (lighted environments, post-MVP capability):** combine GPS, compass, map data, camera video, and LiDAR depth to provide macro route guidance and micro obstacle/situational-awareness cues (obstacles, people, vehicles, crosswalks, possible curbs/steps) while walking outdoors.
4. **Total-darkness LiDAR wayfinding (indoor, post-MVP capability):** identify walkable space and suggested directions from LiDAR geometry so users can move through dark rooms without a flashlight.
5. **Saved place maps and relocalization (post-MVP capability):** create, store, update, and delete LiDAR/AR maps of places, then recognize the place and estimate user position/orientation when scanning again.

The app is an assistive awareness tool. It is not a medical device, not an autonomous navigation system, and not a replacement for a white cane, guide dog, orientation and mobility training, or normal safety judgment.

## 3. Problem Statement

People need to understand their immediate surroundings when visibility is limited or when visual information is inaccessible.

- Blind and low-vision users may need real-time information about obstacles, clear paths, and distances at home, where lighting may vary and furniture may move.
- Sighted users may want to inspect or move through a dark room without using a flashlight, either to avoid disturbing others, preserve night vision, or because a light is inconvenient.
- Blind and low-vision users walking outdoors in lighted street environments may need both **macro guidance** (where they are, where to turn, route progress) and **micro awareness** (nearby obstacles, pedestrians, vehicles, crosswalk cues, possible steps/curbs) to maintain situational awareness.

- In total darkness, users may need more than obstacle distance: they need **wayfinding cues** that identify walkable floor space and suggest safe-feeling directions (forward, slight left/right) without visible light.

iPhone Pro devices already contain a LiDAR scanner that measures depth using infrared light. For outdoor use, iPhones also provide camera video, GPS, compass, motion sensors, and on-device ML frameworks. Existing camera apps do not expose these capabilities as a simple, safety-conscious environment-awareness tool. NightView makes depth and scene signals understandable through accessible, low-latency feedback modes.

## 4. Converged Use-Case Design

All three use cases share the same core question: "What is around me right now, and how should I interpret it safely?" The product uses a shared perception pipeline and diverges by environment, sensor mix, and presentation.

| Dimension | UC-1: Blind/Low-Vision Home Awareness | UC-2: Sighted Low-Light Understanding | UC-3: Blind/Low-Vision Outdoor Street Guidance | Shared Core |
|---|---|---|---|---|
| Primary goal | Safe nearby-environment awareness indoors | Visual understanding of dark space | Safe route progress + situational awareness outdoors | Real-time environment understanding |
| Main output | Speech, haptics, spatial audio, VoiceOver | Heatmap/contour/point cloud, distance overlay | Speech/haptics for route + obstacle/scene cues | Scene model (distance, direction, confidence) |
| Input | Rear LiDAR depth | Rear LiDAR depth + optional RGB fusion | GPS + compass + map + camera video + LiDAR + IMU | On-device sensor capture and analysis |
| Key interaction | Scan, hear summary, receive alerts | Look, pan, tap-to-measure | Follow route cues, receive hazard/scene alerts | Start/stop, mode switch, settings |
| Critical constraint | Must work without looking at screen | Must work in near-total darkness | GPS is coarse; outdoor hazards are dynamic | Low latency, conservative confidence, privacy |
| Safety posture | Conservative hazard cues, no false "clear" | Clear invalid-depth marking, no over-interpretation | Advisory guidance only; no "safe to cross/walk" guarantees | Confidence gating, explicit limitations |
| Typical range | Indoor, up to ~5 m | Indoor, up to ~5 m | Macro route + near-field obstacle awareness | Near-field geometry prioritized |

UC-4 (total-darkness wayfinding) extends UC-1/UC-2: it uses the same LiDAR depth stream to classify walkable floor vs obstacles and emit direction suggestions, with visual overlay for sighted users and speech/haptics for blind/low-vision users.

UC-5 (saved maps and relocalization) adds an optional place-memory layer: users can save a map of a known place, then relocalize by scanning to situate themselves within that map.

Design convergence rule: **one capture/analyzer core, multiple presenters**. Indoor modes use the LiDAR depth analyzer as the primary signal. Outdoor mode adds a navigation layer (GPS/map/compass) and a vision/LiDAR perception layer (object/scene cues), but all modes emit structured events through the same feedback policy (priority, cooldown, confidence gating, accessibility).

## 5. Goals

- Provide real-time LiDAR-based environment awareness on supported iPhones.
- Work without visible flashlight illumination for indoor dark-environment use.
- Support blind and low-vision users with non-visual, VoiceOver-accessible feedback.
- Support sighted users with clear visual depth representations in dark environments.
- Provide an extensible architecture for outdoor street guidance using GPS, map data, camera video, and LiDAR.
- Extend indoor LiDAR analysis to identify walkable spaces and suggested directions in total darkness.
- Support optional saved LiDAR/AR place maps with CRUD and relocalization ("where am I in this saved place?").
- Prioritize on-device processing, low latency, privacy, and safety.
- Deliver a small indoor MVP that is testable in real home environments, with a clearly scoped outdoor extension path.

## 6. Non-Goals

- No cloud processing requirement for core indoor depth awareness.
- No thermal imaging (LiDAR is NIR time-of-flight depth, not LWIR heat sensing; see `docs/1.md`).
- No full indoor turn-by-turn navigation in MVP.
- No claim of detecting every hazard (drop-offs, glass, thin objects, holes, stairs/curb edges, fast vehicles may be missed).
- No replacement for mobility aids or emergency/safety systems.
- No autonomous "safe to cross street" or "safe to walk" decision.
- No Android support in MVP.
- No Face ID TrueDepth front-camera mode in MVP (rear LiDAR is the primary sensor).
- No outdoor street-guidance MVP in v0.1; outdoor guidance is specified as a post-MVP capability with safety constraints.

## 7. Target Users and Personas

### 7.1 Persona A: Blind home user

- **Profile:** Blind adult, familiar with home layout, uses cane and/or guide dog.
- **Context:** Walking through apartment at night, checking whether a passage is clear, locating distance to furniture/walls.
- **Needs:** Fast, non-visual cues; minimal cognitive load; reliable "what is near me now" information.
- **Constraints:** Cannot rely on visual UI; must be able to operate by VoiceOver and simple gestures.

### 7.2 Persona B: Low-vision home user

- **Profile:** Low vision, may use large text/high contrast and VoiceOver selectively.
- **Context:** Navigating dim hallway, avoiding moved chair, finding open space.
- **Needs:** High-contrast visuals plus optional spoken distance/haptic alerts.
- **Constraints:** Small text and low-contrast heatmaps may be unusable.

### 7.3 Persona C: Sighted user in dark environment

- **Profile:** Sighted adult.
- **Context:** Entering a dark room without turning on lights, checking where furniture is, moving around sleeping household members.
- **Needs:** Immediate visual understanding of geometry and distance without flashlight.
- **Constraints:** RGB camera image is noisy or black in low light; user needs interpretable depth view.

### 7.4 Persona D: Sighted technical/home user

- **Profile:** Homeowner/renter, curious user, or caregiver.
- **Context:** Scanning room layout, measuring approximate distances, checking object placement in low light.
- **Needs:** Tap-to-measure, point cloud/3D view, snapshot capture.

### 7.5 Persona E: Blind/low-vision outdoor pedestrian

- **Profile:** Blind or low-vision adult, uses cane and/or guide dog, comfortable with VoiceOver.
- **Context:** Walking on lighted streets/sidewalks, approaching intersections, avoiding pedestrians/poles/temporary obstacles, maintaining route awareness.
- **Needs:** Macro route guidance (where to turn, distance to next decision point) and micro situational cues (obstacle ahead, possible curb/step, crosswalk detected).
- **Constraints:** Must keep hands/attention available for mobility aid; GPS can be inaccurate; outdoor hazards are dynamic and safety-critical.

## 8. Use Cases

### 8.1 UC-1: Blind/Low-Vision Environment Awareness (Home)

**Primary actor:** Persona A or B.

**Goal:** Understand nearby environment geometry and obstacle proximity without sight.

**Preconditions:**
- Supported LiDAR iPhone Pro.
- Camera permission granted.
- App launched; VoiceOver available if used.
- User holds phone pointing forward (chest/waist height recommended).

**Main flow:**
1. User opens NightView and selects "Awareness" mode (default if previously selected).
2. App starts LiDAR depth capture.
3. App divides depth frame into spatial zones (left, center, right; optional upper/lower).
4. App computes nearest reliable distance per zone and overall confidence.
5. App emits feedback:
   - speech: "Clear ahead" or "Obstacle center, 0.9 meters";
   - haptics: intensity/rate increases as nearest obstacle gets closer;
   - spatial audio: panning/tone indicates direction and distance.
6. User scans environment by panning phone slowly.
7. User taps screen (or uses VoiceOver action) to hear current scene summary.
8. User stops session.

**Alternate flows:**
- A1: Low confidence / invalid depth: app says "Depth unclear, move phone slowly" and suppresses false alarms.
- A2: Very close obstacle (< configured threshold): app emits urgent haptic and short warning "Very close".
- A3: No LiDAR device: app shows/speaks unsupported-device message and exits capture mode.
- A4: User switches to Visual mode: app keeps capture pipeline, changes presentation.

**Postconditions:**
- User receives continuous or on-demand environment cues.
- No images/depth data are stored unless user explicitly saves a debug snapshot.

**Success criteria:**
- User can identify whether center path is blocked or clear.
- User can estimate nearest obstacle direction (left/center/right).
- User receives warnings with low perceived latency.

### 8.2 UC-2: Sighted Low-Light Environment Understanding (No Flashlight)

**Primary actor:** Persona C or D.

**Goal:** See environment structure and distances in darkness without visible flashlight.

**Preconditions:**
- Supported LiDAR iPhone Pro.
- Camera permission granted.
- User opens Visual mode.

**Main flow:**
1. User opens NightView and selects "Visual" mode.
2. App starts LiDAR depth capture (and optional RGB stream for fusion when light exists).
3. App renders a real-time depth visualization (heatmap by default).
4. App overlays center crosshair and distance readout in meters.
5. User points phone around room to understand geometry.
6. User optionally taps a point to measure distance.
7. User optionally switches to Point Cloud or Contour view.
8. User optionally saves a snapshot.

**Alternate flows:**
- B1: Dark room, RGB unusable: app automatically uses depth-only visualization.
- B2: Ambient light available: user enables RGB+Depth blend.
- B3: Depth invalid in region: UI shows "No depth" for that region.
- B4: User enables "Guidance" overlay for simple near/far color and warning banner.

**Postconditions:**
- User can see spatial structure and approximate distances without flashlight.
- Optional snapshot saved locally if requested.

**Success criteria:**
- User can identify major objects/furniture silhouettes and open areas.
- User can read distance to a selected point.
- Visualization remains understandable in total darkness.

### 8.3 UC-3: Blind/Low-Vision Outdoor Street Guidance (Lighted, Post-MVP)

**Primary actor:** Persona E.

**Goal:** Receive macro route guidance and micro situational awareness cues while walking on lighted streets.

**Preconditions:**
- Supported iPhone (LiDAR preferred; camera required).
- Camera, location (When In Use), and motion permissions granted as needed.
- Network/maps available for route planning (cached route may be used when available).
- User has selected destination or route.

**Main flow:**
1. User opens Outdoor mode and enters/selects a destination.
2. App computes a pedestrian route using map data and starts location tracking.
3. App announces route summary ("Route: 0.4 km, about 6 minutes").
4. During walking, navigation layer provides macro cues: "Continue 30 meters", "Approaching intersection", "Turn right onto Oak Street".
5. Perception layer runs camera video + LiDAR depth analysis and emits micro cues: "Person ahead, 2 meters", "Bicycle passing left", "Possible curb ahead".
6. App prioritizes safety-critical nearby cues over non-urgent route narration.
7. User can request a situational summary: "Sidewalk clear ahead. Two people nearby. Next turn in 25 meters."
8. User reaches destination or stops session.

**Alternate flows:**
- C1: GPS accuracy poor: app says "Location uncertain" and reduces turn-confidence language.
- C2: Camera/LiDAR confidence low (glare/occlusion): app says "Vision unclear" and suppresses object claims.
- C3: Possible step/curb detected with low confidence: app says "Possible step ahead, use caution" (never asserts certainty without confidence).
- C4: Route unavailable/offline: app falls back to perception-only situational awareness mode.
- C5: User deviates from route: app recalculates and announces updated instruction.

**Postconditions:**
- User receives advisory route and situational cues.
- No raw video/GPS track is stored unless user explicitly enables diagnostics.

**Success criteria:**
- User receives timely turn prompts at route decision points.
- User receives nearby obstacle/scene alerts with low latency.
- System clearly communicates uncertainty and never presents advisory output as guaranteed safety.

### 8.4 UC-4: Total-Darkness LiDAR Wayfinding (Walkable Space)

**Primary actors:** Persona A/B (non-visual guidance) and Persona C/D (visual guidance).

**Goal:** In total darkness, identify walkable floor space and suggest safe-feeling directions of travel without a flashlight.

**Preconditions:**
- Supported LiDAR iPhone Pro.
- Camera permission granted.
- User holds phone pointing forward and slightly downward (recommended).

**Main flow:**
1. User starts Awareness or Visual mode in a dark room.
2. App captures LiDAR depth frames and estimates ground plane / traversable surface.
3. App segments the scene into walkable, blocked, uncertain, and unknown regions.
4. App computes candidate travel directions (forward, slight left, slight right) with clearance and confidence scores.
5. App presents guidance:
   - Awareness mode: "Path clear ahead", "Veer left, right side blocked", "No clear path detected".
   - Visual mode: overlays walkable area (green), blocked (red/amber), unknown (gray) on depth view.
6. User moves slowly while app updates direction/clearance cues.
7. User requests summary: "Clear ahead 2 meters. Left narrow. Right blocked."

**Alternate flows:**
- D1: Ground plane not reliably detected: app says "Floor unclear, scan slowly" and suppresses direction advice.
- D2: Possible drop-off/negative obstacle pattern: app issues caution warning and marks region unknown/unsafe.
- D3: Narrow passage: app reports "Narrow passage ahead" with estimated clearance.
- D4: All directions blocked within threshold: app reports "No clear path ahead".

**Postconditions:**
- User receives directional walkability guidance with confidence labeling.
- No claim of guaranteed safe passage.

**Success criteria:**
- User can distinguish open vs blocked directions in controlled indoor tests.
- Suggested direction updates are stable (no rapid left/right oscillation) and low-latency.
- Uncertain floor/drop-off regions are marked uncertain, not walkable.

### 8.5 UC-5: Saved Place Maps and Relocalization

**Primary actors:** Persona A/B/D/E (with caregiver/setup assistance as needed).

**Goal:** Save a LiDAR/AR map of a place, manage it over time, and later determine the user's location/orientation within that saved place by scanning again.

**Preconditions:**
- Supported LiDAR iPhone Pro.
- Camera permission granted; local storage available.
- User is in the place to be mapped.

**Main flow (Create):**
1. User selects "Places" > "Create map".
2. App starts ARKit/LiDAR mapping session and instructs user to scan the space slowly.
3. App shows/speaks scan coverage and quality status.
4. User names the place (e.g., "Home living room") and saves it.
5. App stores map metadata and map payload locally.

**Main flow (Relocalize):**
1. User selects a saved place or "Recognize place".
2. App loads candidate map(s) and starts scan.
3. User pans camera; app attempts relocalization.
4. On success, app announces/shows position and orientation ("You are near living room entrance, facing kitchen").
5. App can provide map-relative cues ("Sofa is 2 m ahead, hallway on your right").

**CRUD flows:**
- **Read/List:** view saved places, last updated time, size, coverage notes.
- **Update:** rescan to refresh map or rename/edit notes.
- **Delete:** remove map and associated data after confirmation.

**Alternate flows:**
- E1: Insufficient scan coverage: app asks user to continue scanning.
- E2: Relocalization fails: app reports "Place not recognized yet, keep scanning" and falls back to live depth awareness.
- E3: Environment changed significantly: app suggests updating the saved map.
- E4: Storage/permission error: app reports failure without losing existing map.

**Postconditions:**
- Map is saved/updated/deleted as requested.
- Relocalization result is confidence-gated.

**Success criteria:**
- User can create, rename, list, and delete a place map.
- User can relocalize in a previously mapped room under similar conditions.
- System reports confidence and falls back safely when localization is uncertain.

## 9. Product Principles

- **Safety first:** conservative cues, explicit uncertainty, no overclaiming.
- **Accessibility first:** every core flow usable without sight.
- **Immediate utility:** useful within 5 seconds of opening app.
- **Low cognitive load:** few modes, stable signals, clear language.
- **Privacy by default:** on-device processing, no recording by default.
- **Graceful degradation:** if RGB is unavailable, depth still works; if depth confidence is poor, say so.

## 10. Functional Requirements

### 10.1 Shared Core Requirements

| ID | Requirement | Priority |
|---|---|---|
| FR-C1 | App shall detect LiDAR capability and supported device status at launch. | Must |
| FR-C2 | App shall request camera permission with clear purpose text. | Must |
| FR-C3 | App shall capture LiDAR depth frames using AVFoundation on supported devices. | Must |
| FR-C4 | App shall convert depth samples to Float32 meters for internal processing. | Must |
| FR-C5 | App shall compute per-frame timestamp, resolution, and validity statistics. | Must |
| FR-C6 | App shall provide a shared depth-processing pipeline used by indoor and outdoor modes. | Must |
| FR-C7 | App shall operate without network connectivity for core indoor features; outdoor routing may require network but shall degrade gracefully. | Must |
| FR-C8 | App shall expose mode selection: Awareness (indoor accessibility), Visual (sighted low-light), and Outdoor Guidance (post-MVP). | Must |
| FR-C9 | App shall allow user to pause/resume capture. | Must |
| FR-C10 | App shall display/speak a clear unsupported-device message on non-LiDAR devices for LiDAR-dependent modes. | Must |
| FR-C11 | App shall handle session interruptions (phone call, backgrounding) and resume safely. | Must |
| FR-C12 | App shall not store camera/depth/location data unless user explicitly initiates capture/export/diagnostics. | Must |

### 10.2 Depth Processing Requirements

| ID | Requirement | Priority |
|---|---|---|
| FR-D1 | App shall read depth pixel buffers using row stride (`bytesPerRow`) and safe memory access. | Must |
| FR-D2 | App shall ignore invalid depth values (NaN, Inf, zero/negative where invalid, out-of-range). | Must |
| FR-D3 | App shall support configurable confidence/validity filtering. | Must |
| FR-D4 | App shall compute nearest reliable distance for full frame and for zones. | Must |
| FR-D5 | App shall support zone layout: left/center/right (default), with optional 3x3 grid. | Should |
| FR-D6 | App shall apply temporal smoothing to reduce jitter (configurable). | Should |
| FR-D7 | App shall detect "insufficient depth" frames and report low confidence. | Must |
| FR-D8 | App shall provide distance at center point and at user-selected point. | Must |
| FR-D9 | App shall classify distances into bands: very near, near, medium, far, out of range. | Should |
| FR-D10 | App shall maintain a processing rate suitable for real-time feedback (target 15-30 FPS input, 10+ FPS feedback). | Must |

### 10.3 Wayfinding / Walkable-Space Requirements (Total Darkness)

| ID | Requirement | Priority |
|---|---|---|
| FR-W1 | App shall estimate ground/floor plane candidates from LiDAR depth in indoor scenes. | Must |
| FR-W2 | App shall classify depth regions as walkable, blocked, uncertain, or unknown. | Must |
| FR-W3 | App shall compute forward/left/right travel candidates with clearance and confidence scores. | Must |
| FR-W4 | App shall recommend a direction only when confidence exceeds a safety threshold; otherwise report "no clear path" or "unclear". | Must |
| FR-W5 | App shall detect likely obstacles protruding into walkable space and include them in blocking decisions. | Must |
| FR-W6 | App shall mark possible drop-off/negative-obstacle patterns as uncertain/unsafe, not walkable. | Must |
| FR-W7 | App shall provide non-visual wayfinding cues in Awareness mode ("Path clear ahead", "Veer left"). | Must |
| FR-W8 | App shall provide visual walkable-space overlay in Visual mode. | Should |
| FR-W9 | App shall apply temporal smoothing/hysteresis to prevent rapid direction oscillation. | Must |
| FR-W10 | App shall expose sensitivity/clearance thresholds (conservative default). | Should |

### 10.5 Awareness Mode Requirements (Blind/Low-Vision)

| ID | Requirement | Priority |
|---|---|---|
| FR-A1 | All controls shall be VoiceOver accessible with labels, hints, and traits. | Must |
| FR-A2 | App shall provide spoken scene summary on demand. | Must |
| FR-A3 | App shall provide continuous obstacle alerts with configurable verbosity. | Must |
| FR-A4 | App shall announce direction and distance using clear language ("Obstacle center, 1.2 meters"). | Must |
| FR-A5 | App shall provide haptic feedback for proximity warnings. | Must |
| FR-A6 | App shall provide optional spatial/tonal audio feedback for distance and direction. | Should |
| FR-A7 | App shall support alert thresholds (e.g., warn < 1.5 m, urgent < 0.6 m). | Must |
| FR-A8 | App shall suppress repeated identical speech within a cooldown window. | Must |
| FR-A9 | App shall prioritize nearest hazard in center path over peripheral information. | Must |
| FR-A10 | App shall provide a "Scan" gesture/action that speaks left/center/right/overall status. | Must |
| FR-A11 | App shall provide high-contrast large-text visual fallback for low-vision users. | Should |
| FR-A12 | App shall allow user to mute speech, mute haptics, or mute tones independently. | Must |
| FR-A13 | App shall announce sensor state changes (started, paused, low confidence, interrupted). | Must |
| FR-A14 | App shall avoid alarm fatigue by rate-limiting non-urgent messages. | Must |

### 10.6 Visual Mode Requirements (Sighted Low-Light)

| ID | Requirement | Priority |
|---|---|---|
| FR-V1 | App shall render a real-time depth visualization without flashlight. | Must |
| FR-V2 | App shall support visualization styles: heatmap, grayscale, contour/edges. | Should |
| FR-V3 | App shall display center crosshair and numeric distance readout. | Must |
| FR-V4 | App shall allow tap-to-measure distance at a point. | Must |
| FR-V5 | App shall show "No depth" or equivalent indicator for invalid regions. | Must |
| FR-V6 | App shall support optional RGB+depth blend when RGB is available. | Should |
| FR-V7 | App shall support depth-only mode for total darkness. | Must |
| FR-V8 | App shall provide front-facing status: FPS, confidence, range. | Could |
| FR-V9 | App shall support point cloud view in MVP+1 (not required for first MVP). | Could |
| FR-V10 | App shall allow local snapshot save (image of visualization and metadata) when user requests. | Could |
| FR-V11 | App shall support pinch/zoom for point cloud or snapshot view (if implemented). | Could |
| FR-V12 | App shall provide a minimal dark UI that does not blind the user at night. | Must |

### 10.8 Saved Place Maps and Relocalization Requirements (Post-MVP)

| ID | Requirement | Priority |
|---|---|---|
| FR-M1 | App shall allow user to create a place map by scanning an environment with LiDAR/ARKit. | Must |
| FR-M2 | App shall store map metadata (name, created/updated time, device capability, coverage/quality score, notes). | Must |
| FR-M3 | App shall list saved place maps with read access to metadata. | Must |
| FR-M4 | App shall allow user to rename/update/rescan a saved place map. | Must |
| FR-M5 | App shall allow user to delete a saved place map and associated local files after confirmation. | Must |
| FR-M6 | App shall attempt relocalization against selected or candidate saved maps. | Must |
| FR-M7 | App shall report relocalization state: scanning, localized, uncertain, failed. | Must |
| FR-M8 | App shall provide confidence-gated location/orientation output in map coordinates. | Must |
| FR-M9 | App shall fall back to live depth awareness when relocalization is unavailable or low confidence. | Must |
| FR-M10 | App shall keep map data local by default and encrypt/protect it using platform protections where applicable. | Should |
| FR-M11 | App shall support export/import of maps only with explicit user action. | Could |
| FR-M12 | App shall handle map version compatibility/migration across app versions. | Should |

### 10.9 Outdoor Street Guidance Requirements (Post-MVP)

| ID | Requirement | Priority |
|---|---|---|
| FR-O1 | App shall request location permission (When In Use) with clear purpose text for outdoor guidance. | Must |
| FR-O2 | App shall obtain user location, heading, and motion data using Core Location and Core Motion. | Must |
| FR-O3 | App shall support pedestrian route planning and turn instructions using map data (MapKit or equivalent). | Must |
| FR-O4 | App shall announce macro navigation cues (distance to next turn, turn direction, arrival, reroute). | Must |
| FR-O5 | App shall communicate GPS uncertainty ("Location uncertain") and degrade language when accuracy is poor. | Must |
| FR-O6 | App shall run on-device camera/video analysis to detect relevant street-scene elements (people, vehicles, bicycles, obstacles, crosswalks/signals where supported). | Should |
| FR-O7 | App shall fuse camera detections with LiDAR depth (when available) to estimate direction and distance for nearby hazards. | Should |
| FR-O8 | App shall provide micro hazard cues with confidence gating ("Person ahead, 2 meters", "Possible obstacle left"). | Must |
| FR-O9 | App shall detect possible curb/step/elevation changes as advisory cues only, with explicit uncertainty when confidence is low. | Should |
| FR-O10 | App shall prioritize immediate collision hazards over route narration. | Must |
| FR-O11 | App shall provide on-demand situational summary (route status + nearby scene summary). | Must |
| FR-O12 | App shall support perception-only mode when route/GPS is unavailable. | Should |
| FR-O13 | App shall not issue absolute safety assertions ("safe to cross", "clear to walk"). | Must |
| FR-O14 | App shall allow user to configure outdoor verbosity, hazard sensitivity, and route cue frequency. | Should |
| FR-O15 | App shall log no raw GPS tracks or video frames by default; diagnostics require explicit opt-in. | Must |

## 11. Non-Functional Requirements

### 11.1 Performance

| ID | Requirement | Target |
|---|---|---|
| NFR-P1 | Capture-to-feedback latency | < 150 ms typical for haptic/audio alerts |
| NFR-P2 | Visual rendering latency | < 200 ms typical |
| NFR-P3 | Depth processing throughput | >= 10 processed frames/sec sustained |
| NFR-P4 | App launch to ready-to-scan | < 5 seconds on supported device |
| NFR-P5 | Memory use | Stable over 20-minute session; no unbounded growth |
| NFR-P6 | Thermal/battery behavior | No excessive heat in 10-minute indoor session; degrade gracefully |

### 11.2 Reliability

| ID | Requirement | Target |
|---|---|---|
| NFR-R1 | Session interruption recovery | Resume capture after interruption without crash |
| NFR-R2 | Invalid depth handling | No crash on NaN/empty/invalid frames |
| NFR-R3 | Low-confidence behavior | Suppress/label uncertain readings |
| NFR-R4 | Crash-free sessions | > 99% in MVP test matrix |

### 11.3 Accessibility

| ID | Requirement | Target |
|---|---|---|
| NFR-A1 | VoiceOver coverage | 100% of MVP controls and state changes |
| NFR-A2 | Dynamic Type | Support system text scaling for visual text |
| NFR-A3 | Contrast | High-contrast UI option; depth palette not sole meaning carrier |
| NFR-A4 | One-handed use | Core scan/summary actions possible with one hand |
| NFR-A5 | Cognitive load | Default spoken alerts short (< 6 words where possible) |

### 11.4 Privacy and Security

| ID | Requirement | Target |
|---|---|---|
| NFR-S1 | On-device processing | All depth/RGB processing local by default |
| NFR-S2 | Data retention | No raw frame storage by default |
| NFR-S3 | Permissions | Camera only for indoor MVP; location/motion added only for Outdoor mode with explicit consent |
| NFR-S4 | Export control | User-initiated only; clear confirmation for save/share |
| NFR-S5 | Logging | No PII, raw frame payloads, or raw GPS tracks in logs |

### 11.5 Safety

| ID | Requirement | Target |
|---|---|---|
| NFR-SF1 | Safety disclaimer | Shown on first launch and in settings |
| NFR-SF2 | Conservative alerts | Prefer "unclear" over false "clear" when confidence is low |
| NFR-SF3 | Hazard warning | Explicitly warn about stairs/drop-offs/glass/transparent objects/curbs/vehicles |
| NFR-SF4 | No medical claim | No diagnostic or guaranteed-safety language |
| NFR-SF5 | Outdoor guidance disclaimer | State that GPS/vision guidance is advisory and may be wrong or delayed |
| NFR-SF6 | No absolute safety assertions | System must not say "safe to cross" or "safe to walk" |

## 12. System Architecture

### 12.1 High-Level Components

```mermaid
flowchart TD
    A[AVFoundation LiDAR Capture] --> B[Depth Frame Normalizer]
    C[Optional RGB Video Capture] --> D[Frame Synchronizer]
    B --> D
    D --> E[Depth Analysis Engine]
    B --> E
    C --> V[Vision Scene Analyzer]
    D --> V
    E --> F[Scene Model]
    V --> F
    Lc[Core Location / MapKit] --> N[Navigation Engine]
    M[Core Motion / IMU] --> N
    N --> R[Route Guidance Model]
    F --> G[Feedback Policy Engine]
    R --> G
    G --> I[Speech / Haptics / Audio]
    F --> H[Visual Rendering Engine]
    H --> J[SwiftUI + Metal/CI View]
    K[User Settings] --> E
    K --> V
    K --> N
    K --> G
    K --> H
    VO[VoiceOver / Accessibility APIs] --> G
```

### 12.2 Component Responsibilities

| Component | Responsibility |
|---|---|
| Capture Service | Configure `AVCaptureSession`, LiDAR input, depth/video outputs, permissions, interruptions. |
| Frame Normalizer | Convert depth to Float32 meters, expose width/height/bytesPerRow/timestamp/confidence metadata. |
| Frame Synchronizer | Pair RGB and depth frames using `AVCaptureDataOutputSynchronizer` when RGB fusion/vision is enabled. |
| Depth Analysis Engine | Validate samples, smooth, compute nearest distances, zone occupancy, confidence score. |
| Walkable-Space Estimator | Estimate floor plane, classify walkable/blocked/uncertain regions, compute direction and clearance cues. |
| Vision Scene Analyzer | Run on-device object/scene detection (people, vehicles, bikes, crosswalks, obstacles) and optional curb/step cues. |
| Navigation Engine | Manage GPS location, heading, route progress, turn prompts, reroute, and location-uncertainty state. |
| Map Store | CRUD for saved place maps, metadata, versioning, and local file lifecycle. |
| Relocalization Engine | Load candidate maps, attempt ARWorldMap/scene relocalization, output confidence-gated pose. |
| Scene Model | Per-frame structured output: nearest point, zone distances, detections, confidence, warnings. |
| Route Guidance Model | Structured route state: next maneuver, distance remaining, ETA/progress, uncertainty. |
| Feedback Policy Engine | Merge scene/route events into prioritized speech, haptics, tones; enforce cooldowns and safety rules. |
| Visual Rendering Engine | Colorize depth, draw overlays, render point cloud/contours. |
| UI Layer | SwiftUI screens, mode controls, settings, VoiceOver semantics. |
| Settings Store | Persist user preferences locally (`UserDefaults`/lightweight store). |

### 12.3 Suggested Module Layout

```text
NightView/
  App/
    NightViewApp.swift
    AppState.swift
  Capture/
    LiDARCaptureService.swift
    CaptureAuthorization.swift
    DepthFrame.swift
  Analysis/
    DepthAnalyzer.swift
    ZoneAnalyzer.swift
    WalkableSpaceEstimator.swift
    VisionSceneAnalyzer.swift
    SceneModel.swift
  Navigation/
    LocationService.swift
    RouteGuidanceEngine.swift
    RouteModel.swift
  Mapping/
    PlaceMapStore.swift
    PlaceMap.swift
    RelocalizationService.swift
  Feedback/
    FeedbackPolicyEngine.swift
    SpeechFeedback.swift
    HapticFeedback.swift
    ToneFeedback.swift
  Rendering/
    DepthRenderer.swift
    DepthColorMap.swift
    PointCloudRenderer.swift
  UI/
    RootView.swift
    AwarenessModeView.swift
    VisualModeView.swift
    OutdoorGuidanceModeView.swift
    SettingsView.swift
  Settings/
    UserSettings.swift
  Tests/
    DepthAnalyzerTests.swift
    ZoneAnalyzerTests.swift
    WalkableSpaceEstimatorTests.swift
    VisionSceneAnalyzerTests.swift
    RouteGuidanceEngineTests.swift
    PlaceMapStoreTests.swift
    RelocalizationServiceTests.swift
    FeedbackPolicyTests.swift
```

## 13. Data Model

### 13.1 Core Types

```swift
struct DepthFrame {
    let width: Int
    let height: Int
    let bytesPerRow: Int
    let timestamp: Double
    let distancesMeters: [Float] // normalized Float32 depth values
    let confidence: Float // 0...1 aggregate confidence
}

struct ZoneDistance {
    let zone: ZoneID // left, center, right, etc.
    let nearestMeters: Float?
    let confidence: Float
}

struct SceneModel {
    let timestamp: Double
    let overallNearestMeters: Float?
    let centerNearestMeters: Float?
    let zones: [ZoneDistance]
    let confidence: Float
    let isReliable: Bool
    let warning: SceneWarning?
}

enum SceneWarning {
    case lowConfidence
    case tooClose
    case invalidDepth
}

struct PlaceMap {
    let id: String
    let name: String
    let createdAt: Date
    let updatedAt: Date
    let mapFileURL: URL
    let coverageScore: Float
    let notes: String?
}

struct LocalizationResult {
    let placeID: String
    let poseConfidence: Float
    let positionMeters: SIMD3<Float>?
    let yawDegrees: Float?
    let state: LocalizationState // scanning, localized, uncertain, failed
}
```

### 13.2 Processing Rules

- Distances are in meters.
- Valid MVP range: `0.2 m ... 5.0 m` (configurable).
- Values outside range are ignored for nearest-distance unless specifically needed for "out of range".
- A frame is reliable when valid-sample ratio and confidence exceed thresholds.
- Nearest distance uses robust minimum (e.g., 5th percentile of valid samples in zone) to reduce single-pixel noise.

## 14. User Interface and Interaction Design

### 14.1 Global UX

- App opens directly into last-used mode.
- Large "Start/Stop Scan" control.
- Mode switcher: `Awareness` | `Visual` | `Outdoor` (Outdoor shown when enabled/available).
- Persistent safety note in Settings; first-launch acknowledgement.
- Dark visual theme by default.

### 14.2 Awareness Mode UI (Accessible)

Primary UI is intentionally simple:

- Status label: "Scanning", "Paused", "Low confidence".
- Large button: "Read surroundings".
- Toggles: Speech, Haptics, Tones.
- Slider: Alert distance.
- Verbosity: Brief / Normal / Detailed.

VoiceOver behavior:
- On start: "Scanning started. Point phone ahead."
- On summary: "Center clear. Left object 1.0 meter. Right object 2.4 meters."
- On urgent hazard: interruptible high-priority announcement.
- On low confidence: "Depth unclear. Move phone slowly."

Gestures (MVP):
- Single tap: read summary.
- Double tap (VoiceOver default): activate focused control.
- Two-finger tap: pause/resume (optional).

### 14.3 Visual Mode UI (Sighted Low-Light)

- Full-screen depth view.
- Top overlay: mode, FPS/confidence (optional).
- Center crosshair with distance label.
- Bottom controls: style (Heatmap/Gray/Contour), RGB blend (if available), pause, snapshot.
- Tap anywhere: shows local distance.
- Color legend: near/far mapping.

Low-light design:
- Dark background and muted controls.
- Avoid bright white full-screen flashes.
- Optional red/night palette to preserve dark adaptation.

## 15. Feedback Design

### 15.1 Speech

- Short, deterministic phrases.
- Priority order: urgent close obstacle > possible step/curb hazard > center obstacle > route turn > left/right obstacle > clear.
- Cooldown: no identical message within 2 seconds (configurable), except urgent hazards.
- Examples:
  - "Very close, center."
  - "Obstacle center, 0.8 meters."
  - "Possible curb ahead, use caution."
  - "Turn right in 20 meters."
  - "Location uncertain."
  - "Depth unclear."

### 15.2 Haptics

| Condition | Pattern |
|---|---|
| No nearby obstacle | None |
| Near (< 1.5 m) | Light periodic tap |
| Very near (< 0.8 m) | Stronger, faster taps |
| Urgent (< 0.5 m) | Continuous warning pattern while condition persists |
| Route turn approaching (outdoor) | Distinct double-tap pattern, optional |

Haptics use `CoreHaptics` where available; fallback to `UINotificationFeedbackGenerator`/`UIImpactFeedbackGenerator`.

### 15.3 Spatial/Tonal Audio

- Optional tone mode for continuous scanning.
- Pitch increases as distance decreases.
- Stereo pan reflects zone (left/center/right).
- Volume capped and user-adjustable.
- Mutually compatible with speech (speech has priority; tones duck during speech).

### 15.4 Visual Encoding

- Heatmap default: near = warm, far = cool; include legend.
- Grayscale option for users who prefer luminance mapping.
- Contour option highlights depth discontinuities for object edges.
- Invalid depth shown as neutral mask (e.g., black/gray hatch), not misleading color.
- Outdoor mode (when visual debug view is enabled): route arrow/instruction banner plus hazard overlays labeled with confidence.

## 16. Capture and Rendering Implementation

### 16.1 Capture

- Use AVFoundation LiDAR capture as documented in `docs/1.md`.
- Primary input: `.builtInLiDARDepthCamera`, back-facing.
- Use `AVCaptureDepthDataOutput` for depth.
- For Visual mode RGB fusion, also use `AVCaptureVideoDataOutput` and `AVCaptureDataOutputSynchronizer`.
- Enable `isFilteringEnabled` by default; expose "Raw depth" debug toggle.

### 16.2 Depth Normalization

- Convert to `kCVPixelFormatType_DepthFloat32`.
- Access pixel rows by `bytesPerRow`.
- Copy/retain only necessary frame data for processing queue.
- Drop late frames when processing is busy.

### 16.3 Rendering

- Visual mode: convert depth buffer to `CGImage`/`CIImage`/Metal texture.
- Apply color map on GPU where possible.
- Draw overlays (crosshair, distance label, legend, warning banner).
- Walkable-space overlay (v0.3): tint walkable/blocked/uncertain regions and draw suggested direction arrow.
- Point cloud (post-MVP): project depth samples into 3D points using camera intrinsics.

### 16.4 Saved Maps and Relocalization (Post-MVP)

- **Map capture:** use ARKit world mapping / LiDAR scene reconstruction (e.g., `ARWorldMap` for relocalization; RoomPlan/mesh export optional for visualization).
- **CRUD:** store map payload + metadata in app sandbox; support list/rename/update/delete; version maps for compatibility.
- **Relocalization:** load candidate map, run AR session relocalization, surface state (`scanning/localized/uncertain/failed`) and confidence.
- **Pose output:** provide map-relative position/orientation only when confidence passes threshold; otherwise fall back to live depth cues.
- **Privacy:** local-only by default; explicit user action for export/import/delete.

### 16.5 Outdoor Navigation and Perception (Post-MVP)

- **Location/route:** use Core Location for GPS/heading and MapKit for pedestrian route steps.
- **Macro guidance:** generate turn/distance prompts from route progress; degrade wording when horizontal accuracy is poor.
- **Vision perception:** run on-device Vision/Core ML models on RGB frames for object detection/segmentation (person, bicycle, vehicle, pole, crosswalk signal/sign where supported).
- **Depth fusion:** attach LiDAR distance to detected objects/regions when available; if LiDAR unavailable, use monocular distance estimates only as low-confidence hints.
- **Step/curb cues:** infer possible elevation transitions from depth discontinuities and ground-plane changes; emit advisory-only cues with confidence labels.
- **Feedback arbitration:** merge route and perception events through a single policy engine so urgent nearby hazards preempt route narration.

### 16.6 Threading

- Session configuration on dedicated session queue.
- Capture callbacks on dedicated output queue.
- Analysis on worker queue.
- Navigation updates on location queue.
- UI updates and speech/haptics on main thread as required.

## 17. Safety, Limitations, and Risk Mitigation

### 17.1 Known Limitations

- LiDAR effective range is limited (typically up to ~5 m).
- Depth can be missing/noisy on glass, mirrors, shiny, very dark, absorbent, or thin surfaces.
- Small or narrow hazards may be missed.
- Drop-offs/stairs/curbs are difficult to infer reliably from a single forward-facing depth frame.
- Depth frame resolution is lower than RGB video.
- Device orientation and user hand position affect coverage.
- GPS accuracy can drift (often 3-10 m, worse in urban canyons) and is unsuitable for foot-placement guidance.
- Camera/ML detection can miss or misclassify people, vehicles, bicycles, signs, and steps, especially with occlusion, glare, shadows, or unusual objects.
- Outdoor scenes are dynamic; moving hazards may outpace detection/update cycles.
- Route/map data may be stale, unavailable, or misaligned with pedestrian reality.

### 17.2 Mitigations

- Conservative messaging: "unclear" instead of "clear" when confidence is low.
- Prominent first-launch safety disclaimer and settings reminder.
- Urgent warning only when confidence and proximity criteria are both met.
- Encourage slow panning and chest-height pointing.
- Provide calibration/setup tips in onboarding.
- Log anonymized QA metrics during testing (no raw frames) to tune thresholds.

### 17.3 User-Facing Safety Copy (MVP)

> NightView provides environment awareness using iPhone LiDAR. It may miss hazards, including stairs, drop-offs, glass, mirrors, and thin objects. Do not use it as a replacement for a white cane, guide dog, orientation and mobility training, or your own judgment.

## 18. Privacy and Data Handling

- Core processing is on-device.
- No account required.
- No analytics SDK in MVP unless explicitly added later with consent.
- Camera permission is required for indoor modes; microphone is not.
- Location permission (When In Use) is required only for Outdoor Guidance and must be requested separately with clear purpose.
- No raw GPS tracks, camera frames, or depth frames are stored by default.
- Saved snapshots are local to device Photos/Files only when user chooses.
- Debug export (if implemented) must redact/avoid personal metadata and require explicit action.

## 19. Device Compatibility

| Item | MVP Requirement |
|---|---|
| Device | iPhone Pro / iPad Pro with LiDAR (`.builtInLiDARDepthCamera`) |
| OS | iOS 17+ (target; final value confirmed during implementation) |
| Orientation | Portrait first; landscape optional |
| Sensors | Rear LiDAR required; RGB camera optional for fusion |
| Unsupported devices | Show unsupported message; do not crash |

## 20. Settings

| Setting | Default | Purpose |
|---|---|---|
| Mode | Last used | Fast startup |
| Speech feedback | On in Awareness/Outdoor, Off in Visual | Mode-appropriate defaults |
| Haptics | On in Awareness/Outdoor | Proximity warning |
| Tone feedback | Off | Optional continuous cue |
| Alert distance | 1.5 m | Warn threshold |
| Urgent distance | 0.6 m | Urgent threshold |
| Verbosity | Brief | Reduce cognitive load |
| Depth style | Heatmap | Visual mode |
| RGB blend | Off | Dark-mode default |
| Raw depth filter | Off (filtered on) | Stable output |
| Show confidence | Off | Debug/advanced |
| Outdoor route cues | On (Outdoor) | Turn/distance announcements |
| Outdoor hazard sensitivity | Medium | Balance missed hazards vs alert fatigue |
| Location permission | Off until requested | Required only for Outdoor mode |

## 21. Error Handling and Edge Cases

| Case | Expected behavior |
|---|---|
| No camera permission | Explain why needed; link to Settings; no capture. |
| Non-LiDAR device | Clear unsupported message. |
| Camera interrupted | Pause feedback/rendering; announce/present state; resume when possible. |
| App backgrounded | Stop capture; restart on foreground if previously active. |
| Low confidence frame burst | Show/speak "Depth unclear"; suppress hazard claims. |
| All-zero/NaN depth | Treat as invalid frame. |
| Thermal pressure | Reduce frame rate/resolution; keep safety messaging active. |
| Memory pressure | Drop buffered frames; avoid retaining pixel buffers. |
| VoiceOver on | Ensure announcements are not spammy and controls are labeled. |

## 22. Testing and Validation Plan

### 22.1 Unit Tests

- Depth normalization (Float16/Float32 conversion, bytesPerRow indexing).
- Invalid value filtering (NaN/Inf/out-of-range).
- Zone nearest-distance calculation.
- Confidence scoring.
- Feedback policy (priority, cooldown, threshold crossing).

### 22.2 Integration Tests

- Capture session starts/stops on supported device.
- Synchronizer delivers paired RGB+depth frames when enabled.
- Session interruption/resume.
- Settings persistence.

### 22.3 Manual Device Tests (Required)

- Total darkness room (no flashlight): depth visualization remains informative.
- Dim hallway: obstacle distance readout stable.
- Typical home scenes: couch, chair, table, doorway, wall.
- Blind/low-vision VoiceOver walkthrough: all controls operable.
- Haptic/speech/tone clarity while walking slowly.
- Reflective/glass surfaces: verify "unclear" behavior and no dangerous false "clear".

### 22.4 Accessibility Evaluation

- VoiceOver labels/hints/traits audit.
- Dynamic Type audit.
- Contrast audit for visual mode.
- Real-user feedback sessions with blind and low-vision participants.

### 22.5 Safety Evaluation

- Scenario tests for near obstacles, moved furniture, narrow passages.
- Document false positives/false negatives.
- Validate warning thresholds and wording.

## 23. Success Metrics

| Metric | Target |
|---|---|
| Time to first useful scan | < 5 s |
| Awareness mode task success (clear vs blocked center path) | >= 90% in controlled home test |
| Direction identification (left/center/right nearest obstacle) | >= 85% in controlled home test |
| Distance readout usefulness (sighted) | Users can identify nearest object within +/- 0.3 m at 0.5-3 m in test scenes |
| VoiceOver operability | 100% critical tasks without sighted assistance |
| Crash-free 10-minute session | >= 99% |

## 24. MVP Scope and Milestones

### 24.1 MVP (v0.1)

- LiDAR depth capture.
- Awareness mode: left/center/right zones, speech summary, proximity haptics.
- Visual mode: heatmap, center distance, tap-to-measure, depth-only dark mode.
- Settings: thresholds, speech/haptics toggles.
- Safety disclaimer and unsupported-device handling.

### 24.2 v0.2

- Spatial/tonal audio.
- RGB+depth blend.
- Contour/edge view.
- Improved smoothing/confidence model.
- Snapshot export.

### 24.3 v0.3

- Point cloud/mesh view.
- Optional object detection labels (on-device ML).
- Total-darkness walkable-space/wayfinding mode (LiDAR floor/clearance/direction cues).
- User-tunable profiles (Blind, Low Vision, Sighted Dark).

### 24.4 v0.4 (Outdoor Guidance Extension)

- Outdoor mode with GPS + compass + MapKit pedestrian routing.
- Macro turn/distance guidance with location-uncertainty handling.
- On-device camera/vision scene detection (people, vehicles, bicycles, common obstacles).
- LiDAR-distance fusion for nearby hazard cues when available.
- Advisory curb/step/elevation-change cues with strict confidence gating.
- Unified feedback policy for route vs hazard priority.

### 24.5 v0.5 (Saved Maps and Relocalization)

- Place map CRUD (create/list/rename/update/delete).
- ARKit/LiDAR map capture with coverage/quality feedback.
- Relocalization against saved maps with confidence-gated pose.
- Map-relative situational cues ("near entrance, facing kitchen").
- Local storage, versioning, and explicit export/import controls.

## 25. Risks and Open Questions

| Risk / Question | Notes |
|---|---|
| False confidence near drop-offs/glass | Needs conservative UX and real-world testing; may require explicit "not reliable for drop-offs" messaging. |
| Alert fatigue for blind users | Tune cooldowns, verbosity, and priority rules with user testing. |
| Heat/battery during continuous scan | Cap FPS, use efficient processing, expose low-power mode. |
| Which iOS version to target | Depends on chosen APIs and deployment goals; iOS 17+ recommended baseline. |
| Should front TrueDepth be supported later? | Possible for close-range scanning, but rear LiDAR is better for room awareness. |
| Point cloud in MVP? | Useful but adds complexity; defer unless cheap to implement. |
| Walkable-space false positives | A flat-looking surface may still be unsafe (drop-off/glass); mark uncertainty aggressively and require confidence. |
| GPS accuracy outdoors | GPS is coarse for pedestrian micro-guidance; use as macro navigation only and expose uncertainty. |
| Step/curb detection reliability | High-risk false negatives/positives; ship as advisory cues only, never guaranteed. |
| Moving hazards (bikes/scooters/cars) | Requires fast detection and conservative warnings; cannot guarantee timely detection. |
| Model performance on-device | Vision models must balance latency, battery, and accuracy; consider model size/quantization. |
| Map/routing availability | Offline or stale map data can break routing; provide perception-only fallback. |
| Map relocalization drift/failure | Furniture/layout changes, similar-looking spaces, or poor scans can prevent or mislead localization; require confidence gating and fallback. |
| Spatial data sensitivity | Saved place maps reveal home/layout information; store locally, protect, and make deletion easy. |

## 26. Acceptance Criteria

NightView MVP is acceptable when:

- It runs on a supported LiDAR iPhone and shows live depth information.
- A sighted user can understand nearby room structure in a dark room without using a flashlight.
- A blind/VoiceOver user can start scanning, trigger a summary, and receive obstacle direction/distance feedback.
- The app communicates uncertainty instead of presenting invalid depth as safe/clear.
- Core processing runs on-device and no raw frames are stored by default.
- The safety disclaimer is visible and accurate.

Walkable-space wayfinding extension is acceptable when:

- In a dark indoor test space, the app identifies at least one clear direction when one exists.
- Blocked directions are labeled blocked/uncertain with no "clear path" claim.
- Direction suggestions are stable and include confidence/uncertainty messaging.
- Blind/low-vision users receive usable non-visual direction cues; sighted users see walkable overlay.

Outdoor guidance extension is acceptable when:

- It provides pedestrian route prompts and clearly indicates location uncertainty.
- It emits nearby hazard cues from camera/LiDAR perception with confidence gating.
- It prioritizes immediate hazards over route narration.
- It never states "safe to cross" or "safe to walk" and labels step/curb cues as advisory.
- Location/camera processing follows explicit permission and privacy rules.

Saved-map relocalization extension is acceptable when:

- User can create/list/rename/update/delete a place map locally.
- App can relocalize in a previously mapped place under similar conditions and report confidence.
- On failure/low confidence, app falls back to live awareness without false location claims.
- Map data is stored locally by default and can be deleted completely.
