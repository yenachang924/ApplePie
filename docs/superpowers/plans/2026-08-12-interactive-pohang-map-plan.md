# Interactive Pohang Map Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Pohang map freely pannable and pinch-zoomable while profile controls collapse into an attached GPS/QR action bar.

**Architecture:** `ZoomablePohangMapView` emits a map-interaction callback at the start of drag and magnification gestures. `ProfileSheetRouteModel` stores a `mapFocused` route, and `ProfileSheetView` maps it to an attached compact detent with profile, GPS, and QR controls. The map backdrop remains a code-native multilayer gradient, keeping the map image interactive.

**Tech Stack:** SwiftUI, Observation, CoreLocation, XCTest, iOS Simulator

## Global Constraints

- Preserve the existing 1x through 3x map scale clamp and bounded pan behavior.
- Keep pin selection, GPS visit verification, QR presentation, and existing compact/expanded profile states reachable.
- Do not add a bitmap wallpaper asset; use a code-native blue, teal, and navy gradient inspired by the supplied reference.
- Keep the map-focused bar attached to the sheet surface with no detached lower visual fragment.

---

### Task 1: Route map gestures to a map-focused profile presentation

**Files:**
- Modify: `ApplePie/Features/Profile/ProfileSheetRouteModel.swift`
- Modify: `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- Modify: `ApplePie/Features/MapFeature/ZoomablePohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Test: `ApplePieTests/FeatureModelTests.swift`
- Test: `ApplePieTests/MapFeature/MapFeatureTests.swift`

**Interfaces:**
- Produces `ProfileSheetRouteModel.Route.mapFocused` and `ProfileSheetRouteModel.focusMap()`.
- Produces `ZoomablePohangMapView(onMapInteraction:)` where the closure runs when a drag or magnification gesture begins.

- [x] **Step 1: Write failing route and gesture tests**

```swift
func testMapInteractionCollapsesProfileToMapFocusedRoute() {
    let route = ProfileSheetRouteModel()
    route.setRoute(.expanded)
    route.focusMap()
    XCTAssertEqual(route.route, .mapFocused)
}
```

- [x] **Step 2: Run the focused tests and verify the missing route fails**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests/testMapInteractionCollapsesProfileToMapFocusedRoute`

Expected: compilation failure because `mapFocused` and `focusMap()` do not exist.

- [x] **Step 3: Implement the route and gesture callback**

```swift
enum Route: Equatable { case mapFocused, compact, expanded }

func focusMap() { route = .mapFocused }

private let onMapInteraction: () -> Void
```

Call `onMapInteraction()` from the `onChanged` phase of magnification and drag gestures, then pass `routeModel.focusMap` from `PohangMapView`.

- [x] **Step 4: Run the focused tests and verify they pass**

Run: same command as Step 2.

Expected: PASS.

### Task 2: Render an attached compact action bar and richer map backdrop

**Files:**
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Test: `ApplePieTests/FeatureModelTests.swift`

**Interfaces:**
- Consumes `Route.mapFocused`.
- Produces a map-focused detent and an action bar that calls the existing profile and QR route actions.

- [x] **Step 1: Write failing presentation tests**

```swift
func testMapFocusedRouteUsesTheAttachedActionBarDetent() {
    XCTAssertLessThan(ProfileSheetPresentation.mapFocusedHeight, ProfileSheetPresentation.compactHeight)
    XCTAssertEqual(ProfileSheetPresentation.route(for: .height(ProfileSheetPresentation.mapFocusedHeight)), .mapFocused)
}
```

- [x] **Step 2: Run the focused test and verify the missing detent fails**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests/testMapFocusedRouteUsesTheAttachedActionBarDetent`

Expected: compilation failure because `mapFocusedHeight` does not exist.

- [x] **Step 3: Implement the map-focused sheet and backdrop**

```swift
static let mapFocusedHeight: CGFloat = 104

if isMapFocused {
    mapFocusedActionBar
} else if isExpanded {
    expandedProfileContent(composition: expandedComposition)
} else {
    compactProfileContent(profile: state.savedDraft)
}
```

Build the action bar from an avatar expansion button, a GPS button that invokes the existing location request closure, and the existing QR action closure. Use one bottom attachment surface, not an additional nested sheet. Add navy, royal-blue, cyan, and teal radial/linear layers to `PohangMapBackdrop` and retain `allowsHitTesting(false)` for decorative layers.

- [x] **Step 4: Run the focused test and verify it passes**

Run: same command as Step 2.

Expected: PASS.

### Task 3: Verify interactions and ship

**Files:**
- Modify: `ApplePieTests/FeatureModelTests.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`

- [x] **Step 1: Run focused route, transform, and QR tests**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests -only-testing:ApplePieTests/MapFeatureTests -only-testing:ApplePieTests/QRExchangeTests`

Expected: PASS.

- [x] **Step 2: Build, install, and capture the app on iPhone 17 Pro**

Run: `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`, install the app using `xcrun simctl install`, launch `academy.applepie`, then capture a screenshot using `xcrun simctl io ... screenshot`.

Expected: the map shows its richer multicolor backdrop, pins are visible, and the bottom action bar is attached to the screen edge.

- [x] **Step 3: Run the full suite and simulator build**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'` and `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator'`.

Expected: `TEST SUCCEEDED` and `BUILD SUCCEEDED`.

- [x] **Step 4: Commit the implementation**

```bash
git add ApplePie ApplePieTests docs/superpowers/plans/2026-08-12-interactive-pohang-map-plan.md
git commit -m "feat: focus profile controls during map interaction"
```
