# ApplePie Full Visual Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 최근 Hi-Fi 레퍼런스와 Apple 지도 앱 패턴에 맞게 전체 UI를 재구성하되 GPS, SwiftData, QR 친구 추가 기능을 보존한다.

**Architecture:** 기존 `@Observable` FeatureModel과 repository protocol은 그대로 두고 view/presentation 계층을 교체한다. 포항 완성 지도는 단일 base asset으로 렌더링하고 방문 누끼·핀을 같은 transform container에 올린다. 프로필은 dismiss되지 않는 nonmodal sheet로 유지하며 expanded에서 내 카드 1개와 친구 목록을 분리한다.

**Tech Stack:** Swift 6, SwiftUI iOS 26, Observation, SwiftData, CoreLocation, CoreImage QR, XCTest

## Global Constraints

- iOS 26.0 이상, iPhone 전용이다.
- 핵심 기능은 비행기 모드에서도 동작한다.
- 새로운 네트워크 API, 원격 API, `MapKit` 온라인 타일을 도입하지 않는다.
- 기존 GPS 100m 판정, SwiftData 저장, QR payload 계약을 유지한다.
- Liquid Glass는 control/navigation 계층에만 사용한다.
- custom button은 44×44pt hit region과 press state를 가진다.
- 모든 motion은 `accessibilityReduceMotion`을 존중한다.
- Keynote source는 `/Users/appledeveloperacademy/Library/Mobile Documents/com~apple~Keynote/Documents/8.3.key`다.

---

### Task 1: 완성 포항 지도 Asset과 Zoom 상태

**Files:**
- Create: `ApplePie/Assets.xcassets/pohang-map-complete.imageset/Contents.json`
- Create: `ApplePie/Assets.xcassets/pohang-map-complete.imageset/pohang-map-complete.png`
- Create: `ApplePie/Features/MapFeature/PohangMapTransform.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj`

**Interfaces:**
- Consumes: Keynote `Data/cctv_map-8313.png`
- Produces: `PohangMapTransform`, `clampedScale(_:)`, `clampedOffset(_:scale:viewport:)`

- [ ] **Step 1: 지도 asset과 transform RED 테스트 작성**

```swift
func testCompleteMapAssetLoads() {
    XCTAssertNotNil(UIImage(named: "pohang-map-complete"))
}

func testMapScaleClampsBetweenOneAndThree() {
    XCTAssertEqual(PohangMapTransform.clampedScale(0.4), 1)
    XCTAssertEqual(PohangMapTransform.clampedScale(4.0), 3)
}
```

- [ ] **Step 2: focused test가 asset/type 부재로 실패하는지 확인**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/MapFeatureTests`

- [ ] **Step 3: Keynote 원본을 asset catalog에 복사하고 transform 구현**

```swift
struct PohangMapTransform: Equatable {
    var scale: CGFloat = 1
    var offset: CGSize = .zero

    static func clampedScale(_ value: CGFloat) -> CGFloat {
        min(max(value, 1), 3)
    }
}
```

- [ ] **Step 4: offset clamp 테스트와 구현 추가**

```swift
func testUnitScaleAlwaysCentersMap() {
    let value = PohangMapTransform.clampedOffset(
        CGSize(width: 40, height: -30), scale: 1, viewport: .init(width: 390, height: 700)
    )
    XCTAssertEqual(value, .zero)
}
```

- [ ] **Step 5: focused test와 Simulator build 실행**

- [ ] **Step 6: 커밋**

```bash
git commit -m "feat: add stable pohang map canvas"
```

---

### Task 2: Base Map + 방문 Mask + Pin Zoom Container

**Files:**
- Create: `ApplePie/Features/MapFeature/ZoomablePohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangDistrictMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangDistrictLayout.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj`

**Interfaces:**
- Consumes: `PohangMapTransform`, `PohangPlaceCatalog.places`, `opacityForDistrict`
- Produces: `ZoomablePohangMapView(transform:opacityForDistrict:onSelect:)`

- [ ] **Step 1: base/mask/pin이 동일 normalized space를 사용한다는 RED 테스트 작성**

```swift
func testEveryPinUsesNormalizedCoordinateSpace() {
    for place in PohangPlaceCatalog.places {
        XCTAssertTrue((0...1).contains(place.normalizedPoint.x))
        XCTAssertTrue((0...1).contains(place.normalizedPoint.y))
    }
}
```

- [ ] **Step 2: 기존 조립 지도 대신 완성 base를 렌더링**

```swift
Image("pohang-map-complete")
    .resizable()
    .aspectRatio(contentMode: .fit)
```

- [ ] **Step 3: 방문 누끼와 핀을 동일 container에 배치**

```swift
ZStack {
    completeMap
    PohangDistrictMapView(opacityForDistrict: opacityForDistrict)
    pinLayer
}
.scaleEffect(transform.scale)
.offset(transform.offset)
```

- [ ] **Step 4: `MagnifyGesture`와 `DragGesture`를 동시에 적용**

```swift
MagnifyGesture().onChanged { value in
    transform.scale = PohangMapTransform.clampedScale(startScale * value.magnification)
}
```

- [ ] **Step 5: Reduce Motion에서는 bounds correction만 즉시 적용**

- [ ] **Step 6: screenshot에서 base silhouette가 Keynote와 일치하는지 확인**

- [ ] **Step 7: focused test/build 후 커밋**

```bash
git commit -m "feat: add zoomable pohang map layers"
```

---

### Task 3: Apple 지도형 Persistent Profile Sheet

**Files:**
- Create: `ApplePie/Features/Profile/ProfileSheetRouteModel.swift`
- Modify: `ApplePie/App/RootView.swift`
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- Modify: `ApplePieTests/FeatureModelTests.swift`
- Modify: `ApplePieTests/ApplePieTests.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj`

**Interfaces:**
- Produces: `@Observable ProfileSheetRouteModel`, `selectedDetent`, `restoreCompact()`
- Preserves: `onSaveProfile`, `onStartQRExchange`

- [ ] **Step 1: dismiss/QR/editor 복귀 RED 테스트 작성**

```swift
func testProfileSheetRestoresCompactAfterChildFlow() {
    let route = ProfileSheetRouteModel()
    route.presentExpanded()
    route.restoreCompact()
    XCTAssertEqual(route.detent, .compact)
    XCTAssertTrue(route.isPresented)
}
```

- [ ] **Step 2: sheet route model 구현**

```swift
@MainActor @Observable
final class ProfileSheetRouteModel {
    enum Detent { case compact, expanded }
    var isPresented = true
    var detent: Detent = .compact
    func restoreCompact() { isPresented = true; detent = .compact }
}
```

- [ ] **Step 3: Root에서 항상 재표시 가능한 단일 route로 연결**

- [ ] **Step 4: interactive dismissal 차단 및 background interaction 설정**

```swift
.interactiveDismissDisabled()
.presentationBackgroundInteraction(.enabled(upThrough: compactDetent))
.presentationDragIndicator(.visible)
```

- [ ] **Step 5: QR·편집 종료 후 `restoreCompact()` 호출**

- [ ] **Step 6: focused test/build 후 커밋**

```bash
git commit -m "fix: keep profile sheet persistently available"
```

---

### Task 4: 내 카드 1개 + 친구 목록 구조

**Files:**
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePie/Features/Profile/ProfileCardListView.swift`
- Modify: `ApplePieTests/FeatureModelTests.swift`

**Interfaces:**
- Consumes: `LocalProfileDraft`, `[ProfileFriendCard]`
- Produces: `ProfileSheetComposition`, `ProfileCardListView(friendCards:)` — 내 프로필을 다시 받지 않는다.

- [ ] **Step 1: expanded composition RED 테스트 작성**

```swift
func testExpandedCompositionHasOneSelfCard() {
    let composition = ProfileSheetComposition(friendCount: 3)
    XCTAssertEqual(composition.selfCardCount, 1)
    XCTAssertEqual(composition.friendCardCount, 3)
}
```

- [ ] **Step 2: `ProfileCardListView`에서 중복 self card 제거**

```swift
struct ProfileCardListView: View {
    let friendCards: [ProfileFriendCard]
    var body: some View { friendList }
}
```

- [ ] **Step 3: sheet header를 유일한 self card로 사용**

- [ ] **Step 4: empty state와 friend row를 레퍼런스 간격으로 구성**

- [ ] **Step 5: 편집·QR 버튼을 44pt system control로 유지**

- [ ] **Step 6: focused test, compact/expanded screenshot, 커밋**

```bash
git commit -m "fix: show one self card above friends"
```

---

### Task 5: Map Pin, GPS Status, Touch Feedback

**Files:**
- Modify: `ApplePie/Features/MapFeature/PohangMapPinView.swift`
- Modify: `ApplePie/Features/MapFeature/LocationStatusCapsule.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Create: `ApplePie/Design/PressFeedbackButtonStyle.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj`

**Interfaces:**
- Produces: `PressFeedbackButtonStyle`, `LocationVisualPhase`, selected pin state

- [ ] **Step 1: GPS 상태→표현 policy RED 테스트 작성**

```swift
func testRequestingLocationUsesProgressPhase() {
    XCTAssertEqual(LocationVisualPhase(state: .requestingPermission), .checking)
}
```

- [ ] **Step 2: idle/checking/success/error capsule 상태 구현**

```swift
enum LocationVisualPhase: Equatable {
    case idle, checking, success, error
}
```

- [ ] **Step 3: 핀 선택 pulse는 한 번만 실행하고 무한 animation 제거**

- [ ] **Step 4: 공통 press style을 GPS·편집·QR·인증 버튼에 적용**

```swift
configuration.label
    .scaleEffect(configuration.isPressed ? 0.96 : 1)
    .opacity(configuration.isPressed ? 0.82 : 1)
```

- [ ] **Step 5: Reduce Motion 시 scale을 opacity로 대체**

- [ ] **Step 6: focused test/build 후 커밋**

```bash
git commit -m "feat: refine map interaction feedback"
```

---

### Task 6: Profile Editor Visual Fidelity

**Files:**
- Modify: `ApplePie/Features/Profile/ProfileEditorView.swift`
- Modify: `ApplePie/Features/Profile/EmojiAvatarView.swift`
- Modify: `ApplePie/Features/Profile/ProfilePresets.swift`
- Modify: `ApplePieTests/FeatureModelTests.swift`

**Interfaces:**
- Preserves: `ProfileEditorSession.cancel()`, `commit()`, `LocalProfileDraft`

- [ ] **Step 1: 선택 변경과 취소/확인 회귀 테스트 작성**

```swift
func testCancelRestoresAvatarAndIdentityColor() {
    let original = LocalProfileDraft.preview
    var session = ProfileEditorSession(saved: original)
    session.draft.avatarEmoji = "🐬"
    session.cancel()
    XCTAssertEqual(session.draft, original)
}
```

- [ ] **Step 2: Identity Color가 edge-to-edge background에 반영되도록 구성**

- [ ] **Step 3: 큰 원형 preview와 원형 suggestion grid를 레퍼런스에 정렬**

- [ ] **Step 4: 획득 reward만 대표 sticker로 선택 가능하게 유지**

- [ ] **Step 5: 선택 animation과 Reduce Motion 대체 구현**

- [ ] **Step 6: focused test/screenshot/build 후 커밋**

```bash
git commit -m "feat: match profile editor reference"
```

---

### Task 7: Place Detail, Reward, QR Visual Unification

**Files:**
- Modify: `ApplePie/Features/MapFeature/PlaceDetailSheet.swift`
- Modify: `ApplePie/Features/MapFeature/RewardAcquisitionOverlay.swift`
- Modify: `ApplePie/Features/QRExchange/QRExchangeView.swift`
- Modify: `ApplePie/Features/QRExchange/QRScannerView.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`
- Modify: `ApplePieTests/QRExchangeTests.swift`

**Interfaces:**
- Preserves: `recordVisit()`, `QRCardCodec`, save callback와 error types

- [ ] **Step 1: success가 저장 성공 뒤에만 노출되는 회귀 테스트 작성**

```swift
func testFailedVisitDoesNotQueueReward() {
    let presentation = RewardAcquisitionPresentationModel()
    presentation.detailSheetDidDismiss()
    XCTAssertNil(presentation.rewardPlace)
}
```

- [ ] **Step 2: 장소 상세를 레퍼런스의 image/title/category/action hierarchy로 재구성**

- [ ] **Step 3: reward overlay에 asset, checkmark, 단발 haptic 적용**

- [ ] **Step 4: QR 생성·스캔의 checking/success/error visual phase 구현**

- [ ] **Step 5: Liquid Glass를 주요 control에만 사용하고 content card에서 제거**

- [ ] **Step 6: focused Map/QR tests와 build 후 커밋**

```bash
git commit -m "feat: unify place and qr visual states"
```

---

### Task 8: 접근성, 전체 회귀, 실기기 E2E

**Files:**
- Modify: `ApplePieTests/ApplePieTests.swift`
- Modify: `docs/portfolio/raw/06-device-validation.md`
- Create: `docs/portfolio/raw/07-full-visual-redesign.md`

**Interfaces:**
- Consumes: Tasks 1–7의 public/internal interfaces

- [ ] **Step 1: full test suite 실행**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`

- [ ] **Step 2: Simulator build와 4개 reference screenshot 캡처**

- [ ] **Step 3: Dynamic Type, VoiceOver label, Reduce Motion 확인**

- [ ] **Step 4: 실기기 1에서 비행기 모드 GPS와 sheet gesture 검증**

- [ ] **Step 5: 실기기 2대로 QR 교환과 중복 갱신 검증**

- [ ] **Step 6: 검증 결과와 실패·해결 증거를 Day 6/후속 article raw 문서에 기록**

- [ ] **Step 7: 최종 독립 code review와 커밋**

```bash
git commit -m "test: validate full visual redesign"
```
