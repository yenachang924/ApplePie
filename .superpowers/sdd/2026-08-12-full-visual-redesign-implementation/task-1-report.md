# Task 1 Report — 완성 포항 지도 Asset과 Zoom 상태

## RED/GREEN evidence

- RED: `xcodebuild test ... -only-testing:ApplePieTests/MapFeatureTests` failed at compile time because `PohangMapTransform` was not yet defined (and the new transform tests could not compile).
- GREEN: the same focused test command passed: 23 tests, 0 failures.
- Simulator build passed with `xcodebuild build ... -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`.

## Files

- `ApplePie/Assets.xcassets/pohang-map-complete.imageset/Contents.json`
- `ApplePie/Assets.xcassets/pohang-map-complete.imageset/pohang-map-complete.png` (865×730 source asset)
- `ApplePie/Features/MapFeature/PohangMapTransform.swift`
- `ApplePieTests/MapFeature/MapFeatureTests.swift`
- `ApplePie.xcodeproj/project.pbxproj`

## Self-review

- Scale clamps to `1...3`; unit scale always resets offset to `.zero`.
- At zoomed scales, each offset axis is clamped to half of the extra scaled viewport extent.
- Asset bundle loading is covered by a focused test.
- No Map/Profile/QR behavior was changed.
- `git diff --check` is clean.

## Concerns

- The source Keynote path uses a lowercase `data` directory on this machine, while the brief spells it `Data`; the requested image was found and copied successfully.
