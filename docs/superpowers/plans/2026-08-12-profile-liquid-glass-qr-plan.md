# Profile Liquid Glass and QR Access Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Restore profile editing and QR access in a Liquid Glass profile sheet, and let users share a generated QR card through the iOS share sheet while retaining existing GPS visit verification.

**Architecture:** `ProfileSheetView` remains responsible for modal presentation and routes existing callbacks to the profile editor and QR sheet. `QRExchangeViewModel` exposes share-ready content only after QR image generation succeeds, while `QRExchangeView` owns the system share-sheet presentation. GPS remains unchanged in `PohangMapView` and `PlaceDetailSheet`.

**Tech Stack:** SwiftUI, Observation, UIKit `UIActivityViewController`, VisionKit, Core Location, XCTest, iOS 26 Liquid Glass.

## Global Constraints

- Target iOS 26.0; use `glassEffect` for the profile sheet surface.
- Keep `PeerFeature` excluded from the app target.
- Never include current GPS coordinates in a QR payload or QR share.
- Preserve current `ProfileSheetRouteModel` handoff to `QRExchangeView`.
- Validate with iPhone 17 Pro Simulator build and XCTest.

---

### Task 1: Expose restored profile actions

**Files:**
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePieTests/FeatureModelTests.swift`

**Interfaces:**
- Consumes: `ProfileSheetState.beginEditing()`, `ProfileSheetState.confirmEditing(onSaveProfile:)`, `ProfileSheetRouteModel.restoreAfterProfileEditing()`.
- Produces: visible profile edit and QR exchange actions in both the accessible profile modal control path and its `ProfileEditorView` cover.

- [ ] **Step 1: Write the failing test**

```swift
func testProfileSheetLayoutExposesRestoredEditAndQRActions() {
    XCTAssertTrue(ProfileSheetLayout.showsProfileEditAction)
    XCTAssertTrue(ProfileSheetLayout.showsQRExchangeAction)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests`

Expected: compilation failure because the two layout flags do not exist.

- [ ] **Step 3: Write minimal implementation**

```swift
@State private var isEditing = false

Button { state.beginEditing(); isEditing = true } label: {
    Label("프로필 편집", systemImage: "pencil")
}

Button { onStartQRExchange(state.savedDraft) } label: {
    Label("QR 카드", systemImage: "qrcode")
}
```

Restore the pre-existing `fullScreenCover` with `ProfileEditorView`, and make the action bar use `glassEffect`.

- [ ] **Step 4: Run test to verify it passes**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests`

Expected: all `FeatureModelTests` pass.

- [ ] **Step 5: Commit**

```bash
git add ApplePie/Features/Profile/ProfileSheetView.swift ApplePieTests/FeatureModelTests.swift
git commit -m "feat: restore profile sheet actions"
```

### Task 2: Make the profile modal Liquid Glass

**Files:**
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePieTests/FeatureModelTests.swift`

**Interfaces:**
- Consumes: `ProfileSheetPresentation` detents and `ProfileSheetLayout` verification flags.
- Produces: a transparent sheet presentation background and a Liquid Glass content surface without changing map or GPS behavior.

- [ ] **Step 1: Write the failing test**

```swift
func testProfileSheetLayoutUsesLiquidGlassSurface() {
    XCTAssertTrue(ProfileSheetLayout.usesLiquidGlassSurface)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests`

Expected: compilation failure because `usesLiquidGlassSurface` does not exist.

- [ ] **Step 3: Write minimal implementation**

```swift
.background(.white.opacity(0.18), in: Rectangle())
.glassEffect(in: Rectangle())
.presentationBackground(.clear)
```

Keep the rounded modal geometry and detents unchanged.

- [ ] **Step 4: Run test to verify it passes**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests`

Expected: all `FeatureModelTests` pass.

- [ ] **Step 5: Commit**

```bash
git add ApplePie/Features/Profile/ProfileSheetView.swift ApplePieTests/FeatureModelTests.swift
git commit -m "feat: apply liquid glass profile sheet"
```

### Task 3: Expose generated QR cards to the system share sheet

**Files:**
- Modify: `ApplePie/Features/QRExchange/QRExchangeView.swift`
- Modify: `ApplePieTests/QRExchangeTests.swift`

**Interfaces:**
- Consumes: `QRExchangeViewModel.qrImage`, `QRCardPayload.nickname`.
- Produces: `QRShareItem` with `UIImage` and share text only when QR generation succeeds, and a `UIActivityViewController` sheet from `QRExchangeView`.

- [ ] **Step 1: Write the failing test**

```swift
func testQRShareItemIsUnavailableBeforeGenerationAndIncludesImageAfterGeneration() {
    let viewModel = QRExchangeViewModel(localPayload: makePayload()) { _ in }
    XCTAssertNil(viewModel.shareItem)

    viewModel.generateQRCode()

    XCTAssertEqual(viewModel.shareItem?.text, "ApplePie 카드: Pola")
    XCTAssertNotNil(viewModel.shareItem?.image)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/QRExchangeTests`

Expected: compilation failure because `shareItem` does not exist.

- [ ] **Step 3: Write minimal implementation**

```swift
struct QRShareItem {
    let image: UIImage
    let text: String
}

var shareItem: QRShareItem? {
    guard let qrImage else { return nil }
    return QRShareItem(image: qrImage, text: "ApplePie 카드: \(localPayload.nickname)")
}
```

Present `[shareItem.image, shareItem.text]` through a small `UIViewControllerRepresentable` wrapping `UIActivityViewController`, and hide the share button until `shareItem` is available.

- [ ] **Step 4: Run test to verify it passes**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/QRExchangeTests`

Expected: all `QRExchangeTests` pass.

- [ ] **Step 5: Commit**

```bash
git add ApplePie/Features/QRExchange/QRExchangeView.swift ApplePieTests/QRExchangeTests.swift
git commit -m "feat: share generated QR cards"
```

### Task 4: Verify GPS, QR, and modal integration

**Files:**
- Verify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Verify: `ApplePie/Features/MapFeature/PlaceDetailSheet.swift`
- Verify: `ApplePie/App/RootView.swift`
- Test: `ApplePieTests/MapFeature/MapFeatureTests.swift`
- Test: `ApplePieTests/FeatureModelTests.swift`
- Test: `ApplePieTests/QRExchangeTests.swift`

**Interfaces:**
- Consumes: `LiveLocationProvider.requestWhenInUseAndStart()`, `ProfileSheetRouteModel.beginQRExchange()`, `QRExchangeViewModel.shareItem`.
- Produces: evidence that GPS requests remain map-scoped, QR routes dismiss and restore the profile sheet, and sharing is available after QR generation.

- [ ] **Step 1: Run targeted suites**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/MapFeatureTests -only-testing:ApplePieTests/FeatureModelTests -only-testing:ApplePieTests/QRExchangeTests`

Expected: no test failures.

- [ ] **Step 2: Build the app**

Run: `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator'`

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 3: Exercise the simulator**

Run the app on iPhone 17 Pro Simulator. Confirm that the profile sheet has the glass surface, edit opens the editor, QR opens the QR screen, generated QR exposes the share button, scanner handles camera permission, and the map location control remains reachable after closing the sheet.

- [ ] **Step 4: Commit verification-only changes if any**

```bash
git status --short
```

Expected: no verification-only source changes.
