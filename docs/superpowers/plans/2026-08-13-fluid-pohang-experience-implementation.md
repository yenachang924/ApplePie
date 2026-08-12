# Fluid Pohang Experience Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Preserve ApplePie’s offline visit, SwiftData, and QR contracts while making map focus, pin selection, place verification, reward feedback, profile editing, and QR exchange flow continuously within four HIG screens.

**Architecture:** Keep `RootView` as the persistence composition root and add one observable experience coordinator for presentation state. Reuse the existing repositories, GPS provider, map masks, and QR codec; split QR generation into profile inline content and camera scanning into the fourth modal. Place the current Pohang canvas inside a larger bundled geographic context canvas so gestures and focus transitions share one transform.

**Tech Stack:** Swift 6, SwiftUI iOS 26, Observation `@Observable`, SwiftData, CoreLocation, CoreImage QR generation, AVFoundation camera through the existing scanner boundary, XCTest, bundled JSON/assets only.

## Global Constraints

- Target: iOS 26+, iPhone.
- Runtime network request를 추가하지 않는다.
- 장소 정보와 좌표, 지도 asset은 앱 번들에 저장한다.
- 기존 `CoreLocation`, `MapVisitRepository`, `SwiftData`, `QRCardCodec` 계약을 유지한다.
- 기존 5개 장소의 `placeID`와 `districtID`를 바꾸지 않는다.
- Liquid Glass는 control/navigation 계층에만 사용하고 지도 지형에는 적용하지 않는다.
- 한 시점에 활성 Modal은 최대 하나다.
- 화면 계약은 Map/Profile, Place Detail, Profile Editor, QR Scanner 네 종류다.
- 모든 변경은 failing test → minimal implementation → focused test → full build 순서로 검증한다.
- 각 Task의 report에 `문제 → 원인 → 변경 → 검증 → 남은 수동 확인 → PPT 캡처 후보`를 기록한다.
- 앱 구현 Task와 ACT journal 갱신을 같은 commit에 섞지 않는다. 저널은 Task 8에서 검증 결과와 함께 반영한다.

---

## File Structure

### New production files

- `ApplePie/App/AppExperienceCoordinator.swift` — four-screen route와 지도/방문 phase의 single source of truth.
- `ApplePie/Features/Profile/ProfileInlineQRView.swift` — profile surface 안의 QR 생성·공유·scanner 진입 UI.
- `ApplePie/Features/QRExchange/QRScannerSheet.swift` — 기존 scanner와 save callback만 담는 네 번째 Modal.
- `ApplePie/Features/MapFeature/PohangGeographicContext.swift` — larger context canvas geometry, local Pohang rect, focus transform 계산.
- `ApplePie/Features/MapFeature/PohangContextBackdrop.swift` — bundled geographic data를 content layer로 렌더링.
- `ApplePie/Resources/southeast-korea-context.json` — 개발 시 검증해 번들에 넣는 단순화 지형 좌표.
- `ApplePie/Features/MapFeature/MapInteractionModel.swift` — gesture, focus, selection의 결정적 상태 전환.
- `ApplePie/Features/Profile/ProfileOnboardingHint.swift` — 최초 1회 지도 행동 안내와 local preference protocol.

### Modified production files

- `ApplePie/App/RootView.swift` — coordinator 주입, inline QR payload, scanner Modal, 기존 persistence callbacks 연결.
- `ApplePie/Features/Profile/ProfileSheetRouteModel.swift` — QR 전체 sheet route 제거, scanner route는 coordinator로 이전.
- `ApplePie/Features/Profile/ProfileSheetView.swift` — inline QR insertion, smooth detent content, onboarding hint.
- `ApplePie/Features/Profile/ProfileEditorView.swift` — fixed material top bar.
- `ApplePie/Features/QRExchange/QRExchangeView.swift` — QR generation/scanner reusable units 노출; codec/state logic 유지.
- `ApplePie/Features/MapFeature/PohangMapView.swift` — phase/coordinator와 map interaction 연결.
- `ApplePie/Features/MapFeature/ZoomablePohangMapView.swift` — context canvas, gestures, double tap, selected pin focus.
- `ApplePie/Features/MapFeature/PohangMapTransform.swift` — context bounds와 focus 계산.
- `ApplePie/Features/MapFeature/PohangMapPinView.swift` — reference pin, halo visit encoding, finite selection feedback.
- `ApplePie/Features/MapFeature/PlaceDetailSheet.swift` — reference compact/expanded hierarchy와 CTA state transition.
- `ApplePie/Features/MapFeature/PohangPlaceCatalog.swift` — Academy candidate place 추가.
- `ApplePie.xcodeproj/project.pbxproj` — 새 Swift/JSON/asset target registration only; signing settings 보존.

### Tests and documentation

- `ApplePieTests/AppExperienceCoordinatorTests.swift`
- `ApplePieTests/FeatureModelTests.swift`
- `ApplePieTests/MapFeature/MapFeatureTests.swift`
- `ApplePieTests/QRExchangeTests.swift`
- `docs/portfolio/raw/10-fluid-pohang-validation.md`
- `docs/portfolio/CBL-ACT-EC3-board-ready.md`

---

### Task 1: Four-screen coordinator and inline QR contract

**Files:**
- Create: `ApplePie/App/AppExperienceCoordinator.swift`
- Create: `ApplePie/Features/Profile/ProfileInlineQRView.swift`
- Create: `ApplePie/Features/QRExchange/QRScannerSheet.swift`
- Create: `ApplePieTests/AppExperienceCoordinatorTests.swift`
- Modify: `ApplePie/App/RootView.swift`
- Modify: `ApplePie/Features/Profile/ProfileSheetRouteModel.swift`
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePie/Features/QRExchange/QRExchangeView.swift`
- Modify: `ApplePieTests/FeatureModelTests.swift`
- Modify: `ApplePieTests/QRExchangeTests.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj`

**Interfaces:**
- Consumes: `LocalProfileDraft`, `QRCardPayload`, `QRCardCodec`, `QRExchangeViewModel`, `RootViewPersistence.saveScannedFriendCardForQRExchange`.
- Produces:
  - `@MainActor @Observable final class AppExperienceCoordinator`
  - `enum AppScreen: Equatable { case mapProfile, placeDetail(UUID), profileEditor, qrScanner }`
  - `enum MapBrowseMode: Equatable { case mapFocused, compact, expanded }`
  - `var activeScreen: AppScreen`
  - `var mapBrowseMode: MapBrowseMode`
  - `var isInlineQRPresented: Bool`
  - `static let supportedScreenCount = 4`
  - `func toggleInlineQR()`
  - `func presentQRScanner()` / `func dismissQRScanner()`
  - `ProfileInlineQRView(payload:onScan:)`
  - `QRScannerSheet(onSaveFriendCard:onDismiss:)`

- [ ] **Step 1: Write the failing four-screen tests**

```swift
@MainActor
final class AppExperienceCoordinatorTests: XCTestCase {
    func testInlineQRDoesNotCreateAFifthScreen() {
        let sut = AppExperienceCoordinator()
        sut.toggleInlineQR()
        XCTAssertTrue(sut.isInlineQRPresented)
        XCTAssertEqual(sut.activeScreen, .mapProfile)
    }

    func testScannerIsTheOnlyQRModal() {
        let sut = AppExperienceCoordinator()
        sut.presentQRScanner()
        XCTAssertEqual(sut.activeScreen, .qrScanner)
        sut.dismissQRScanner()
        XCTAssertEqual(sut.activeScreen, .mapProfile)
    }
}
```

- [ ] **Step 2: Run RED**

Run:

```bash
xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/AppExperienceCoordinatorTests
```

Expected: compile failure because `AppExperienceCoordinator` does not exist.

- [ ] **Step 3: Implement the minimal coordinator**

```swift
import Observation

enum AppScreen: Equatable {
    case mapProfile
    case placeDetail(UUID)
    case profileEditor
    case qrScanner
}

enum MapBrowseMode: Equatable { case mapFocused, compact, expanded }

@MainActor
@Observable
final class AppExperienceCoordinator {
    private(set) var activeScreen: AppScreen = .mapProfile
    static let supportedScreenCount = 4
    var mapBrowseMode: MapBrowseMode = .compact
    var isInlineQRPresented = false

    func toggleInlineQR() { isInlineQRPresented.toggle() }
    func presentQRScanner() { activeScreen = .qrScanner }
    func dismissQRScanner() { activeScreen = .mapProfile }
}
```

- [ ] **Step 4: Split QR presentation without rewriting QR logic**

Move the current QR image generation card into `ProfileInlineQRView`. Move the current camera-only branch and status capsule into `QRScannerSheet`. Keep `QRCardCodec`, `QRExchangeViewModel.handleScannedValue(_:)`, duplicate/stale checks, and Root persistence callback signatures unchanged.

In `RootView`, delete `isQRExchangePresented` and the full `QRExchangeView` sheet. Bind one scanner sheet to `coordinator.activeScreen == .qrScanner`. Pass a locally generated `QRCardPayload` into `ProfileSheetView` for inline rendering.

- [ ] **Step 5: Add presentation regression assertions**

```swift
func testProfileSheetExposesInlineQRInsteadOfExchangeSheet() {
    XCTAssertTrue(ProfileSheetLayout.showsQRExchangeAction)
    XCTAssertTrue(ProfileSheetLayout.usesInlineQR)
    XCTAssertEqual(AppExperienceCoordinator.supportedScreenCount, 4)
}
```

- [ ] **Step 6: Run focused GREEN tests**

Run:

```bash
xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/AppExperienceCoordinatorTests -only-testing:ApplePieTests/FeatureModelTests -only-testing:ApplePieTests/QRExchangeTests
```

Expected: all selected tests pass.

- [ ] **Step 7: Build and commit**

```bash
xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
git add ApplePie/App ApplePie/Features/Profile ApplePie/Features/QRExchange ApplePieTests ApplePie.xcodeproj/project.pbxproj
git commit -m "feat: integrate QR into profile flow"
```

---

### Task 2: Deterministic experience phase and persistence-safe reward order

**Files:**
- Modify: `ApplePie/App/AppExperienceCoordinator.swift`
- Modify: `ApplePie/App/RootView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/MapFeatureModel.swift`
- Modify: `ApplePieTests/AppExperienceCoordinatorTests.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`

**Interfaces:**
- Consumes: Task 1 `AppExperienceCoordinator`, existing `MapFeatureModel.recordVisit()`, `persistReward(_:)`.
- Produces:
  - `enum AppExperiencePhase: Equatable`
  - `func selectPlace(id: UUID)`
  - `func beginVisitVerification(id: UUID)`
  - `func completeRewardPersistence(id: UUID)`
  - `func failVisitVerification(id: UUID)`

- [ ] **Step 1: Write RED transition tests**

```swift
func testRewardCannotPresentBeforeBothStoresSucceed() {
    let id = UUID()
    let sut = AppExperienceCoordinator()
    sut.selectPlace(id: id)
    sut.beginVisitVerification(id: id)
    XCTAssertEqual(sut.phase, .verifyingVisit(id))
    XCTAssertFalse(sut.isRewardPresented)
}

func testPersistedRewardTransitionsToPresentation() {
    let id = UUID()
    let sut = AppExperienceCoordinator()
    sut.selectPlace(id: id)
    sut.beginVisitVerification(id: id)
    sut.completeRewardPersistence(id: id)
    XCTAssertEqual(sut.phase, .presentingReward(id))
}
```

- [ ] **Step 2: Run RED and confirm missing phase API**

Use the Task 1 focused test command with `AppExperienceCoordinatorTests` and `MapFeatureTests`.

- [ ] **Step 3: Implement phase state**

```swift
enum AppExperiencePhase: Equatable {
    case launching
    case browsingMap(MapBrowseMode)
    case selectingPlace(UUID)
    case viewingPlace(UUID)
    case verifyingVisit(UUID)
    case presentingReward(UUID)
}
```

Keep a single mutation per event. Do not start success UI in `recordVisit()` before `persistReward` and `onRewardAcquired` both return.

- [ ] **Step 4: Connect the existing save sequence**

Refactor `PohangMapView` so the action closure performs:

```swift
coordinator.beginVisitVerification(id: place.id)
if try feature.recordVisit() {
    try feature.persistReward {
        try onRewardAcquired(place.rewardEmojiID)
    }
    coordinator.completeRewardPersistence(id: place.id)
}
```

On either persistence error, retain retryable `PlaceVisitActionState` and call `failVisitVerification(id:)`; never set reward presentation.

- [ ] **Step 5: Run GREEN and commit**

Run focused coordinator/map tests, then the Simulator build.

```bash
git add ApplePie/App/AppExperienceCoordinator.swift ApplePie/App/RootView.swift ApplePie/Features/MapFeature ApplePieTests
git commit -m "refactor: coordinate visit presentation state"
```

---

### Task 3: Offline geographic context canvas and smooth map focus

**Files:**
- Create: `ApplePie/Features/MapFeature/PohangGeographicContext.swift`
- Create: `ApplePie/Features/MapFeature/PohangContextBackdrop.swift`
- Create: `ApplePie/Features/MapFeature/MapInteractionModel.swift`
- Create: `ApplePie/Resources/southeast-korea-context.json`
- Modify: `ApplePie/Features/MapFeature/PohangMapTransform.swift`
- Modify: `ApplePie/Features/MapFeature/ZoomablePohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj`

**Interfaces:**
- Consumes: `PohangMapTransform`, Task 2 coordinator browse mode, current `PohangMapCanvas` and district mask.
- Produces:
  - `struct PohangGeographicContext`
  - `static let canvasAspectRatio: CGFloat`
  - `static let pohangRect: CGRect`
  - `static func targetTransform(for: MapBrowseMode, viewport: CGSize) -> PohangMapTransform`
  - `@Observable final class MapInteractionModel`
  - `func beginUserGesture()` / `func focus(mode:viewport:)` / `func focus(place:viewport:)`

- [ ] **Step 1: Create validated local geography data**

At development time only, use Natural Earth `Admin 0 – Countries, 1:10m`, whose vector data is public domain: `https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-admin-0-countries/`. Extract the South Korea polygon, crop to the southeast context needed by this app, and simplify it without changing the coastline’s recognizable silhouette. Record source, public-domain status, crop bounds, and simplification command in `docs/portfolio/raw/10-fluid-pohang-validation.md`. Convert the result to normalized `[x, y]` pairs in `southeast-korea-context.json`; no runtime download or remote URL remains.

Expected JSON shape:

```json
{
  "source": "recorded-in-validation-doc",
  "polygons": [[[0.08, 0.10], [0.18, 0.08], [0.25, 0.16]]]
}
```

- [ ] **Step 2: Write RED focus/bounds tests**

```swift
func testMapFocusedTransformIsCloserThanCompact() {
    let viewport = CGSize(width: 393, height: 852)
    let compact = PohangGeographicContext.targetTransform(for: .compact, viewport: viewport)
    let focused = PohangGeographicContext.targetTransform(for: .mapFocused, viewport: viewport)
    XCTAssertGreaterThan(focused.scale, compact.scale)
}

func testUserGestureCancelsPendingAutomaticFocus() {
    let sut = MapInteractionModel()
    sut.queueAutomaticFocus(.mapFocused)
    sut.beginUserGesture()
    XCTAssertNil(sut.pendingFocus)
}
```

- [ ] **Step 3: Run RED**

Run `MapFeatureTests`; expect missing context/model symbols.

- [ ] **Step 4: Implement context rendering**

`PohangContextBackdrop` decodes the bundled JSON once and draws it with `Canvas` or `Path` using low-saturation fills and strokes. Do not call `.glassEffect` on it. Place current `pohang-map-complete`, district masks, and pins in `PohangGeographicContext.pohangRect` inside the larger canvas.

- [ ] **Step 5: Implement transform ownership**

Move focus corrections into `MapInteractionModel`. On sheet route change, call one focus event and animate the resulting `PohangMapTransform` with a single 0.5-second spring. Gesture `.onChanged` cancels pending auto focus; gesture `.onEnded` clamps once. Preserve transform when place detail dismisses.

- [ ] **Step 6: Add double-tap and selected pin focus**

Double tap toggles between `.mapFocused` and `.compact`. Pin selection calculates the smallest offset required to place the pin inside the visible rect above the profile sheet, without resetting scale.

- [ ] **Step 7: Run tests, build, visually capture, and commit**

Run `MapFeatureTests`, build Simulator, launch iPhone 17 Pro, and capture compact/mapFocused/pan states. Record manual visual observations in the Task report.

```bash
git add ApplePie/Features/MapFeature ApplePie/Resources ApplePieTests/MapFeature ApplePie.xcodeproj/project.pbxproj docs/portfolio/raw/10-fluid-pohang-validation.md
git commit -m "feat: add geographic context map focus"
```

---

### Task 4: Reference pin silhouette and finite selection feedback

**Files:**
- Modify: `ApplePie/Features/MapFeature/PohangMapPinView.swift`
- Modify: `ApplePie/Features/MapFeature/ZoomablePohangMapView.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`

**Interfaces:**
- Consumes: Task 3 map interaction, existing `visitCountForDistrict`.
- Produces: `MapPinPresentation.haloOpacity`, `accessibilityVisitDescription`, selected/resting geometry values.

- [ ] **Step 1: Write RED presentation tests**

```swift
func testVisitCountChangesHaloWithoutAddingABadge() {
    XCTAssertNil(MapPinPresentation(visitCount: 3).badgeText)
    XCTAssertGreaterThan(
        MapPinPresentation(visitCount: 3).haloOpacity,
        MapPinPresentation(visitCount: 0).haloOpacity
    )
}

func testPinMatchesReferenceMetrics() {
    XCTAssertEqual(PohangMapPinMetrics.headDiameter, 54)
    XCTAssertEqual(PohangMapPinMetrics.outerRingWidth, 3)
    XCTAssertEqual(PohangMapPinMetrics.anchorGap, 6)
}
```

- [ ] **Step 2: Run RED and implement the reference pin**

Create `PohangMapPinMetrics` in the same file with a 54pt head diameter, 3pt outer ring, and 6pt anchor gap. Replace the `mappin` SF Symbol and right badge with the white center dot/stem geometry and a separate anchor dot. Encode visits through at most three concentric halo rings and opacity, not an overlaid numeric badge.

- [ ] **Step 3: Implement one finite selection sequence**

Touch style supplies 0.96 scale. Selection state supplies 8pt lift and 1.06 scale for 320ms, then settles at 1.0 with stronger ring. Reduce Motion changes only opacity/ring strength. Cancel the task when selection moves to another pin.

- [ ] **Step 4: Run focused tests/build and commit**

```bash
git add ApplePie/Features/MapFeature/PohangMapPinView.swift ApplePie/Features/MapFeature/ZoomablePohangMapView.swift ApplePieTests/MapFeature/MapFeatureTests.swift
git commit -m "feat: match reference map pin feedback"
```

---

### Task 5: Place detail, GPS CTA, and reward transition fidelity

**Files:**
- Modify: `ApplePie/Features/MapFeature/PlaceDetailSheet.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/RewardAcquisitionOverlay.swift`
- Modify: `ApplePie/Features/MapFeature/MapFeatureModel.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`

**Interfaces:**
- Consumes: Task 2 `AppExperiencePhase`, existing `PlaceVisitActionState`, `RewardVisual`.
- Produces: compact/expanded layout copy, `PlaceVisitActionState.primaryAction`, reward timing assertions.

- [ ] **Step 1: Write RED state/copy tests**

```swift
func testIdleVisitActionRequestsLocation() {
    XCTAssertEqual(PlaceVisitActionState.idle.primaryAction, .requestLocation)
    XCTAssertEqual(PlaceVisitActionState.idle.actionTitle, "방문 위치 확인하기")
}

func testEligibleVisitActionRecordsReward() {
    XCTAssertEqual(PlaceVisitActionState.eligible.primaryAction, .recordVisit)
    XCTAssertEqual(PlaceVisitActionState.eligible.actionTitle, "방문 인증하고 이모지 받기")
}
```

- [ ] **Step 2: Run RED and implement one primary CTA**

Add `enum PrimaryAction { case requestLocation, recordVisit, none }`. The main CTA invokes location for idle/error states and visit persistence only for eligible/retryable save states. During checking/saving it is disabled and shows `ProgressView`.

- [ ] **Step 3: Match compact/expanded hierarchy**

Compact: title/category, 120–144pt reward, two-line description, status capsule, primary CTA. Expanded: centered large title/category/reward, full description, status, CTA. Use standard material for content surface and Liquid Glass only on close/CTA controls.

- [ ] **Step 4: Sequence dismissal and reward**

After persistence succeeds, animate the place sheet toward compact or dismiss it, then present reward overlay. Animate district opacity and pin halo from the updated record count after the overlay appears. Never hide a save error behind dismissal.

- [ ] **Step 5: Run map tests/build and commit**

```bash
git add ApplePie/Features/MapFeature ApplePieTests/MapFeature/MapFeatureTests.swift
git commit -m "feat: smooth visit reward experience"
```

---

### Task 6: Academy place and locally bundled reward

**Files:**
- Modify: `ApplePie/Features/MapFeature/PohangPlaceCatalog.swift`
- Create: `ApplePie/Assets.xcassets/reward-academy-token.imageset/Contents.json`
- Create: `ApplePie/Assets.xcassets/reward-academy-token.imageset/reward-academy-token.png`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`
- Modify: `docs/portfolio/raw/10-fluid-pohang-validation.md`

**Interfaces:**
- Consumes: existing `PlaceDefinition`, Task 5 reward rendering.
- Produces: sixth stable place UUID, candidate coordinate, local asset.

- [ ] **Step 1: Write RED catalog tests**

```swift
func testCatalogContainsAcademyCandidate() throws {
    let academy = try XCTUnwrap(
        PohangPlaceCatalog.places.first { $0.name == "Apple Developer Academy @ POSTECH" }
    )
    XCTAssertEqual(academy.coordinate.latitude, 36.01435, accuracy: 0.00001)
    XCTAssertEqual(academy.coordinate.longitude, 129.32575, accuracy: 0.00001)
    XCTAssertEqual(academy.verificationRadiusMeters, 100)
    XCTAssertTrue(academy.description.contains("이 앱의 시작점"))
}
```

- [ ] **Step 2: Run RED and add the stable catalog entry**

Use UUID `66666666-6666-6666-6666-666666666666`. Do not modify the previous five UUIDs/district IDs. Map Academy to the C5 segment after comparing the normalized point against the district asset layout.

- [ ] **Step 3: Create a compliant temporary reward token**

Do not redraw or distort the Apple logo. Use a neutral Academy-themed locally bundled token until official brand usage is verified. If an Apple-provided symbol is used, record its API/resource name and usage basis in the validation doc. Ensure transparent PNG and exact asset name `reward-academy-token`.

- [ ] **Step 4: Verify all six assets and coordinates**

Extend the bundle-load test to all six rewards. Mark the C5 coordinate as candidate in the validation doc and add an unchecked real-device onsite GPS item; do not claim field verification.

- [ ] **Step 5: Run tests/build and commit**

```bash
git add ApplePie/Features/MapFeature/PohangPlaceCatalog.swift ApplePie/Assets.xcassets/reward-academy-token.imageset ApplePieTests/MapFeature/MapFeatureTests.swift docs/portfolio/raw/10-fluid-pohang-validation.md
git commit -m "feat: add Academy visit place"
```

---

### Task 7: Profile editor blur and first-action guidance

**Files:**
- Create: `ApplePie/Features/Profile/ProfileOnboardingHint.swift`
- Modify: `ApplePie/Features/Profile/ProfileEditorView.swift`
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- Modify: `ApplePieTests/FeatureModelTests.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj`

**Interfaces:**
- Consumes: Task 1 inline QR, existing editor session save/cancel.
- Produces:
  - `protocol MapOnboardingPreference`
  - `struct UserDefaultsMapOnboardingPreference`
  - `ProfileEditorConfiguration.usesFixedMaterialHeader = true`

- [ ] **Step 1: Write RED tests**

```swift
func testOnboardingHintAppearsOnlyOnce() {
    let store = InMemoryMapOnboardingPreference()
    XCTAssertTrue(store.shouldShowHint)
    store.markHintSeen()
    XCTAssertFalse(store.shouldShowHint)
}

func testEditorUsesFixedMaterialHeader() {
    XCTAssertTrue(ProfileEditorConfiguration.usesFixedMaterialHeader)
}
```

- [ ] **Step 2: Run RED and implement preference abstraction**

Production implementation stores one Boolean key, `applepie.mapOnboardingHintSeen`, in `UserDefaults`. Tests use an in-memory implementation. This preference is UI guidance only; SwiftData models are unchanged.

- [ ] **Step 3: Add fixed top material**

Use `safeAreaInset(edge: .top)` or an overlay with `.background(.regularMaterial)` so title/cancel/confirm remain readable while the editor’s single ScrollView moves underneath. Do not add a colored header block or apply Liquid Glass to all content sections.

- [ ] **Step 4: Add one-time map hint**

Show `지도를 움직이거나 핀을 눌러 장소를 살펴보세요` above the compact sheet on first launch. Dismiss on the first map gesture or pin selection with opacity/offset transition. Maintain a visible GPS action for users who want a concrete first step.

- [ ] **Step 5: Run tests/build and commit**

```bash
git add ApplePie/Features/Profile ApplePieTests/FeatureModelTests.swift ApplePie.xcodeproj/project.pbxproj
git commit -m "feat: guide map and profile interactions"
```

---

### Task 8: Full validation, device evidence, ACT journal, and presentation capture map

**Files:**
- Modify: `ApplePieTests/ApplePieTests.swift`
- Modify: `docs/portfolio/raw/10-fluid-pohang-validation.md`
- Modify: `docs/portfolio/CBL-ACT-EC3-board-ready.md`

**Interfaces:**
- Consumes: Tasks 1–7.
- Produces: fresh Simulator/device evidence and Day 13/14 presentation-ready record.

- [ ] **Step 1: Add final contract tests**

Add assertions that:

```swift
XCTAssertEqual(AppExperienceCoordinator.supportedScreenCount, 4)
XCTAssertFalse(AppExperienceCoordinator().isInlineQRPresented)
XCTAssertEqual(PohangPlaceCatalog.places.count, 6)
```

Also cover single active Modal, failed reward persistence, transform preservation after place dismissal, inline QR generation, scanner save callback, and onboarding preference.

- [ ] **Step 2: Run the full Simulator suite**

```bash
xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieFluidPohangSimulatorTests
```

Record the exact test count, failure count, exit code, and `.xcresult` path. Do not reuse historical counts.

- [ ] **Step 3: Run Simulator build and capture the four-screen contract**

```bash
xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieFluidPohangSimulatorBuild
```

Capture:

1. compact map/profile
2. mapFocused with surrounding geography
3. place detail compact and expanded
4. expanded profile with inline QR
5. profile editor fixed blur
6. QR scanner state
7. reward success and visited pin halo

- [ ] **Step 4: Run signed device build**

Run `xcrun xcdevice list` first and confirm that `장예나의 iPhone` still resolves to `00008110-0000788621FA401E`. If it does not, stop the device step and record the changed device identity instead of silently targeting another device.

```bash
xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'id=00008110-0000788621FA401E' -derivedDataPath /tmp/ApplePieFluidPohangDeviceBuild
```

- [ ] **Step 5: Execute but do not fabricate manual checks**

- [ ] Permission allow/deny
- [ ] 100m inside/outside at a real or GPX location
- [ ] Academy C5 candidate coordinate onsite
- [ ] reward haptic once
- [ ] profile detent/map focus continuity
- [ ] two-iPhone camera QR exchange in airplane mode
- [ ] Reduce Motion/Transparency/Contrast

Unchecked items stay unchecked and are reported as limitations.

- [ ] **Step 6: Update the human-readable development record**

Append a Day 13/14 section using:

```text
받은 피드백
→ 코드에서 찾은 원인
→ 비교한 대안
→ 선택한 구현
→ 자동 검증 결과
→ 수동 검증 결과/미완료
→ 디자인하며 배운 것
→ 코딩하며 배운 것
→ PPT에 넣을 Before/After 캡처
```

Keep first-person Korean prose and distinguish observed facts from interpretation.

- [ ] **Step 7: Verify docs and commit**

```bash
git diff --check
git add ApplePieTests/ApplePieTests.swift docs/portfolio/raw/10-fluid-pohang-validation.md docs/portfolio/CBL-ACT-EC3-board-ready.md
git commit -m "test: validate fluid Pohang experience"
```

---

## Final Review Gate

After Task 8:

1. Dispatch one whole-branch reviewer using `superpowers:requesting-code-review`.
2. Review exact range from the plan baseline to HEAD.
3. Fix all Critical/Important findings with one scoped fix round and re-review.
4. Re-run the full Simulator test and signed device build after the final code change.
5. Use `superpowers:verification-before-completion` before claiming completion.
6. Use `superpowers:finishing-a-development-branch` to offer integration choices.
