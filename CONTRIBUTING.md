# Contributing to NightView

Thanks for helping improve NightView. This project is an assistive, safety-sensitive iOS prototype — changes should be conservative, testable, and honest about limitations.

## Safety first

NightView is **advisory only**. It must never claim a path is safe/clear, and it must not be framed as a replacement for a white cane, guide dog, orientation and mobility training, or personal judgment.

When changing perception/feedback behavior:
- prefer false negatives over false positives for “clear/safe” guidance;
- surface uncertainty (`lowConfidence`, `cameraOccluded`, degraded) clearly;
- gate spoken/haptic cues by confidence and cooldowns;
- do not add absolute distance claims for non-metric depth sources.

## Development setup

Requirements:
- macOS with Xcode 16+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)
- An iPhone Pro with LiDAR for real ARKit/depth validation (simulator is not enough for sensor behavior)

Generate project:

```bash
xcodegen generate
```

Build (simulator):

```bash
xcodebuild -project NightView.xcodeproj -scheme NightView \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/nightview-dd build CODE_SIGNING_ALLOWED=NO
```

Run tests:

```bash
xcodebuild -project NightView.xcodeproj -scheme NightView \
  -destination 'platform=iOS Simulator,id=<SIMULATOR_ID>' \
  -derivedDataPath /tmp/nightview-dd test CODE_SIGNING_ALLOWED=NO
```

## What to contribute

Good contributions:
- bug fixes with tests
- accessibility improvements (VoiceOver labels/hints, Dynamic Type, contrast, haptics/speech clarity)
- perception quality improvements with measurable evidence
- on-device validation notes (device model, iOS version, scenario, result)
- docs/spec/plan updates that match the code

Please open an issue first for large changes (new sensors, model changes, architecture shifts).

## Code guidelines

- Swift/SwiftUI, iOS 17+.
- Keep modules aligned with the existing layout (`Capture/`, `Analysis/`, `Feedback/`, `Rendering/`, `UI/`, etc.).
- Use modern Swift types and clear naming; prefer small, testable pure logic for analyzers/policy.
- Do not add hidden network calls or telemetry. NightView is on-device by default.
- Do not commit secrets, signing assets, or large model binaries unless licensing/size are explicitly handled. Model weights are gitignored by default.

## Tests and evidence

- Add/update unit tests for logic changes (`NightViewTests/`).
- Run build + tests before opening a PR.
- Include evidence in the PR: command output summary, screenshots for UI changes, and device validation notes when sensor behavior changed.
- If you cannot validate on LiDAR hardware, say so explicitly.

## Pull requests

1. Fork and create a branch.
2. Make focused commits with clear messages.
3. Ensure `xcodebuild ... build` and `xcodebuild ... test` pass.
4. Update docs (`README.md`, `docs/plans/test-results.md`, or specs) when behavior changes.
5. Open a PR describing the change, risk, and validation.

## Reporting issues

Include:
- device model and iOS version
- whether LiDAR is available
- mode (Awareness/Visual/Places/Outdoor)
- steps to reproduce
- expected vs actual behavior
- logs/screenshots if relevant

For safety-sensitive reports (missed obstacle, false “clear”, drop-off/stairs behavior), mark clearly and include environment details.

## License

By contributing, you agree that your contributions are licensed under the repository’s GPL-3.0 license.
