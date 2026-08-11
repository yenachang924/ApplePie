# Task 2 Report — Base Map + Visit Mask + Pin Zoom Container

## RED/GREEN evidence

- RED 1: `testZoomableMapUsesTheCompletePohangAssetAsItsStableBase` failed because `ZoomablePohangMapView` did not yet exist.
- GREEN 1: the focused stable-base test passed after adding the new view and target membership.
- RED 2: `testZoomableMapPlacesPinsFromNormalizedCoordinatesInItsCanvas` failed because `pinPosition` was not yet defined.
- GREEN 2: the focused normalized-pin test passed after the shared coordinate conversion was added and used by the pin layout.
- RED 3: `testZoomableMapSelectionPreservesThePlaceIdentityForFeatureCallback` failed because the zoom container did not expose the callback pin mapping.
- GREEN 3: the focused callback-identity test passed after the container mapping was added and used by `PohangMapView`.

## Verification

- `xcodebuild test -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/MapFeatureTests -derivedDataPath /tmp/ApplePieTask2FinalTests` passed.
- `xcodebuild build -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieTask2FinalBuild` passed.
- Simulator screenshot captured and visually reviewed: `/tmp/ApplePieTask2-map-after-load.png`.
- `git diff --check` passed.

## Scope

- Added `ZoomablePohangMapView` as the single transformed 800:685-aspect map canvas.
- The stable `pohang-map-complete` asset is rendered once beneath transparent visit tint masks and 44pt pin buttons.
- Magnification (`1...3`) and drag share `PohangMapTransform`; simultaneous gesture tracking, end-of-gesture clamping, unit-scale recentering, and Reduce Motion bounds correction are retained.
- Pin selection still updates `MapFeatureModel`, presents place detail, and preserves existing reward/offline flows.
- No Profile or QR source was changed.

## Self-review

- Removed white underlays and shadows from district assets so they only tint the stable base map.
- All five pins render from their normalized catalog locations inside the same transformed canvas.
- The screenshot shows one continuous base silhouette, five pins, and no reconstructed white map underlay.

## Concerns

- The normal sandbox occasionally loses its CoreSimulator service connection; final Simulator build and screenshot capture succeeded with approved simulator access.
