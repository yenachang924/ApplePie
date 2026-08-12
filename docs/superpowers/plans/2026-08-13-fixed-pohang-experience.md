# Fixed Pohang Experience Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 포항을 고정된 중앙 구도로 보여주고, 제공 PNG pin·연속 profile sheet·Dark Mode 대응·상태 기반 animation을 기존 offline GPS/QR/SwiftData 흐름에 연결한다.

**Architecture:** `ZoomablePohangMapView`를 gesture/focus canvas가 아닌 고정 overview renderer로 단순화한다. 배경 animation, pin presentation, profile surface policy는 각각 작은 값 타입으로 분리해 XCTest에서 검증하고, 기존 `AppExperienceCoordinator`와 저장소 경계는 유지한다.

**Tech Stack:** Swift 6, SwiftUI iOS 26 `MeshGradient`/`glassEffect`, Observation `@Observable`, CoreLocation, SwiftData, XCTest.

## Global Constraints

- iOS 26+, iPhone, offline runtime.
- 네트워크 API, 외부 package, 새 화면, 새 저장 모델을 추가하지 않는다.
- 방문 판정은 WGS84와 100m 반경을 유지한다.
- QR·GPS·reward·SwiftData 동작을 변경하지 않는다.
- 모든 motion은 유한하며 Reduce Motion에서는 opacity 또는 즉시 전환을 사용한다.

---

### Task 1: Fixed map and efficient animated background

**Files:**
- Create: `ApplePie/Features/MapFeature/PohangAnimatedBackground.swift`
- Modify: `ApplePie/Features/MapFeature/ZoomablePohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangGeographicContext.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Test: `ApplePieTests/MapFeature/MapFeatureTests.swift`

**Interfaces:**
- Produces: `PohangBackgroundAnimationPolicy.maximumFramesPerSecond`, `isPaused(reduceMotion:sceneIsActive:)`, `PohangGeographicContext.fixedOverviewTransform(viewport:)`.
- Preserves: `ZoomablePohangMapView` place-selection closure and district visit opacity inputs.

- [ ] **Step 1: Write failing tests** for 15fps, Reduce Motion pause, fixed transform, and no external-context rendering policy.

```swift
XCTAssertEqual(PohangBackgroundAnimationPolicy.maximumFramesPerSecond, 15)
XCTAssertTrue(PohangBackgroundAnimationPolicy.isPaused(reduceMotion: true, sceneIsActive: true))
XCTAssertEqual(PohangMapPresentation.allowsUserGestures, false)
XCTAssertEqual(PohangMapPresentation.rendersExternalContext, false)
```

- [ ] **Step 2: Run RED** with `xcodebuild test ... -only-testing:ApplePieTests/MapFeatureTests` and confirm missing symbols.
- [ ] **Step 3: Implement** a 3×3 `MeshGradient` driven by a paused 15fps `TimelineView`, remove `PohangContextBackdrop` from the render tree, remove drag/pinch/double-tap, and apply the same fixed overview transform for every profile route.
- [ ] **Step 4: Run GREEN**, then commit `feat: fix the pohang overview composition`.

### Task 2: Supplied PNG pin and finite selection handoff

**Files:**
- Create: `ApplePie/Assets.xcassets/pohang-place-pin.imageset/Contents.json`
- Create: `ApplePie/Assets.xcassets/pohang-place-pin.imageset/pohang-place-pin.png`
- Modify: `ApplePie/Features/MapFeature/PohangMapPinView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Modify: `ApplePie/App/AppExperienceCoordinator.swift`
- Test: `ApplePieTests/MapFeature/MapFeatureTests.swift`
- Test: `ApplePieTests/AppExperienceCoordinatorTests.swift`

**Interfaces:**
- Produces: `MapPinPresentation.assetName == "pohang-place-pin"`, `visualSize == 42`, `hitTargetSize == 44`, `selectionFeedbackDuration`.

- [ ] **Step 1: Write failing tests** asserting the single asset, no rings/badge, 42pt visual, 44pt hit target, unchanged map transform on selection, and detail presentation only after feedback completion.
- [ ] **Step 2: Run RED** and confirm old ring/badge implementation fails.
- [ ] **Step 3: Register the supplied transparent PNG** and replace the synthesized pin with one `Image`; selection uses finite scale and Reduce Motion uses opacity.
- [ ] **Step 4: Delay `beginPlaceDetail()` until the selection feedback completes** without changing GPS/reward state.
- [ ] **Step 5: Run GREEN**, then commit `feat: use the provided pohang pin interaction`.

### Task 3: One continuous adaptive profile sheet

**Files:**
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePie/Features/Profile/ProfileCardListView.swift`
- Test: `ApplePieTests/FeatureModelTests.swift`

**Interfaces:**
- Produces: `ProfileSheetSurfacePolicy.usesSystemSheetSurface == true`, `usesRootRectangleGlass == false`, `FriendCardSurfacePolicy.usesFixedWhiteBackground == false`.

- [ ] **Step 1: Write failing policy tests** for one system surface, visible `savedDraft.name`, adaptive friend cards, and no separate footer.
- [ ] **Step 2: Run RED** and confirm the policies do not exist.
- [ ] **Step 3: Remove root rectangle background/glass/clear modifiers**, add the name to the 104pt bar, and use semantic material/Glass for friend rows instead of `Color.white`.
- [ ] **Step 4: Apply finite expand/collapse, inline QR, and friend insertion transitions**, using opacity for Reduce Motion.
- [ ] **Step 5: Run GREEN**, then commit `fix: unify the adaptive profile sheet surface`.

### Task 4: Offline place coordinate audit

**Files:**
- Modify: `ApplePie/Features/MapFeature/PohangPlaceCatalog.swift`
- Modify: `docs/portfolio/CBL-ACT-EC3-board-ready.md`
- Test: `ApplePieTests/MapFeature/MapFeatureTests.swift`

**Interfaces:**
- Preserves `PlaceDefinition.coordinate` as the sole GPS source and `normalizedPoint` as display-only.

- [ ] **Step 1: Add failing catalog assertions** for the six reviewed WGS84 values and correct district-mask containment.
- [ ] **Step 2: Run RED** only when a reviewed value differs from the current catalog.
- [ ] **Step 3: Update catalog comments and the 내연산 entry-point explanation** using official Pohang/Academy sources; do not add runtime networking.
- [ ] **Step 4: Run GREEN**, then commit `docs: record verified pohang place coordinates`.

### Task 5: Full verification and development record

**Files:**
- Modify: `docs/portfolio/CBL-ACT-EC3-board-ready.md`
- Modify: `docs/presentation/source-notes.md` if present.

- [ ] **Step 1: Run focused Map/Profile/Coordinator tests.**
- [ ] **Step 2: Run the full XCTest suite** on iPhone 17 Pro Simulator.
- [ ] **Step 3: Run Simulator build and generic arm64 signed build.**
- [ ] **Step 4: Capture Light/Dark Mode screenshots** of fixed map, 104pt bar, expanded profile, pin detail and verify no white card/seam/external polygon.
- [ ] **Step 5: Record the troubleshooting narrative and exact commands/results** in the Day-based portfolio document.
- [ ] **Step 6: Commit** `test: validate the fixed pohang experience`.
