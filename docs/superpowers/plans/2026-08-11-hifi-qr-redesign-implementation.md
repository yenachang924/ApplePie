# ApplePie Hi-Fi QR Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reproduce the approved Hi-Fi while keeping the app fully offline and replacing peer networking with real QR profile-card exchange.

**Architecture:** Preserve CoreLocation proximity evaluation and SwiftData repositories. Add editable design/catalog files, feature-owned views, and a QRExchangeFeature that encodes validated local profile data with CoreImage and scans it with VisionKit. Only the foundation/integration worker may modify shared models, project settings, `Info.plist`, and `RootView`.

**Tech Stack:** Swift 6, SwiftUI, Observation, SwiftData, CoreLocation, CoreImage, VisionKit, CoreHaptics, XCTest, iOS 26.

## Global Constraints

- All core behavior must work without internet or local networking.
- Deployment target is iOS 26.0 and device family is iPhone.
- Do not use MultipeerConnectivity, Network, remote APIs, or deprecated observation/navigation APIs.
- Preserve the learner's uncommitted Development Team change in `project.pbxproj`.
- Put learner-editable copy, coordinates, colors, spacing, radii, and animation durations in dedicated configuration files.
- Do not send GPS coordinates or visit history in QR payloads.
- Keep each worker inside its owned files and commit only verified changes.

---

## File Ownership

### Foundation worker only

- Create: `ApplePie/Design/AppDesignTokens.swift`
- Create: `ApplePie/Features/MapFeature/PohangPlaceCatalog.swift`
- Create: `ApplePie/Features/Profile/ProfilePresets.swift`
- Modify: `ApplePie/Models/UserProfile.swift`
- Modify: `ApplePie/Models/FriendCard.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj` only to register the three new Swift source files in the ApplePie target
- Test: `ApplePieTests/ModelDefaultsTests.swift`

### Map worker only

- Modify: `ApplePie/Features/MapFeature/MapDomain.swift`
- Modify: `ApplePie/Features/MapFeature/MapFeatureModel.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Create: `ApplePie/Features/MapFeature/PohangMapPinView.swift`
- Create: `ApplePie/Features/MapFeature/PlaceDetailSheet.swift`
- Create: `ApplePie/Features/MapFeature/LocationStatusCapsule.swift`
- Create: `ApplePie/Features/MapFeature/RewardAcquisitionOverlay.swift`
- Test: `ApplePieTests/MapFeature/MapFeatureTests.swift`

### Profile worker only

- Split/modify: `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- Create: `ApplePie/Features/Profile/EmojiAvatarView.swift`
- Create: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Create: `ApplePie/Features/Profile/ProfileEditorView.swift`
- Create: `ApplePie/Features/Profile/ProfileCardListView.swift`
- Test: `ApplePieTests/FeatureModelTests.swift`

### QR worker only

- Create: `ApplePie/Features/QRExchange/QRCardPayload.swift`
- Create: `ApplePie/Features/QRExchange/QRCardCodec.swift`
- Create: `ApplePie/Features/QRExchange/QRCodeImageGenerator.swift`
- Create: `ApplePie/Features/QRExchange/QRScannerView.swift`
- Create: `ApplePie/Features/QRExchange/QRExchangeView.swift`
- Test: `ApplePieTests/QRExchangeTests.swift`

### Integration worker only

- Modify: `ApplePie/App/RootView.swift`
- Modify: `ApplePie/Info.plist`
- Modify: `ApplePie/Persistence/SwiftData/SwiftDataUserProfileRepository.swift`
- Modify: `ApplePie/Persistence/SwiftData/SwiftDataFriendCardRepository.swift`
- Modify: `ApplePie.xcodeproj/project.pbxproj`
- Remove from target, but don't delete until verification: `ApplePie/Features/PeerFeature/*`
- Test: all tests

---

### Task 0: Preserve the learner's Xcode signing change

**Files:**
- Modify: `ApplePie.xcodeproj/project.pbxproj`

- [ ] **Step 1: Inspect the existing change**

Run `git diff -- ApplePie.xcodeproj/project.pbxproj` and verify it contains the learner's `DEVELOPMENT_TEAM = M63YMWAA5V;` setting plus Xcode's file-reference normalization, with no source deletion.

- [ ] **Step 2: Verify the current baseline build**

Run the full Simulator build. Expected: `BUILD SUCCEEDED` before feature work starts.

- [ ] **Step 3: Commit only the project file**

```bash
git add ApplePie.xcodeproj/project.pbxproj
git commit -m "chore: preserve xcode signing configuration"
```

Create all feature worktrees from this commit.

### Task 1: Editable foundation and additive SwiftData fields

**Interfaces:**
- Produces: `AppDesignTokens`, `PohangPlaceCatalog.places`, `ProfilePresets`, new profile/card properties.
- Consumes: existing SwiftData schema and learner Development Team setting.

- [ ] **Step 1: Add failing model-default tests**

```swift
func testUserProfileDefaultsToEditableEmojiIdentity() {
    let profile = UserProfile(displayName: "Pola")
    XCTAssertEqual(profile.avatarEmoji, "🐢")
    XCTAssertEqual(profile.backgroundColorHex, "#FFD43B")
    XCTAssertEqual(profile.earnedEmojiIDs, [])
}

func testFriendCardStoresQRIdentity() {
    let card = FriendCard(ownerProfileID: UUID(), friendProfileID: UUID())
    XCTAssertEqual(card.avatarEmoji, "🐢")
    XCTAssertEqual(card.backgroundColorHex, "#FFD43B")
}
```

- [ ] **Step 2: Run the focused tests and confirm failure**

Run:
```bash
xcodebuild -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/ModelDefaultsTests test
```
Expected: compile failure because the new properties do not exist.

- [ ] **Step 3: Add additive model fields**

Add nonoptional fields with defaults to both model initializers:

```swift
var avatarEmoji: String
var backgroundColorHex: String
var earnedEmojiIDs: [String]
```

Use defaults `"🐢"`, `"#FFD43B"`, and `[]`. Keep all existing fields for schema compatibility.

- [ ] **Step 4: Add learner-editable configuration types**

`PohangPlaceCatalog.PlaceDefinition` must contain:

```swift
let id: UUID
let districtID: String
let name: String
let category: String
let description: String
let coordinate: MapCoordinate
let normalizedPoint: CGPoint
let rewardAssetName: String
let rewardEmojiID: String
let verificationRadiusMeters: Double
```

Create five deterministic UUID entries. The first entry is `내연산 12폭포`; the other four use complete Korean demo names, categories, and descriptions that the learner can edit in one file.

- [ ] **Step 5: Run model tests and full build**

Expected: focused tests pass and `BUILD SUCCEEDED`.

- [ ] **Step 6: Commit owned files**

```bash
git commit -m "feat: add editable hifi foundation"
```

### Task 2: Hi-Fi map, five pins, GPS state, and reward acquisition

**Interfaces:**
- Consumes: `PohangPlaceCatalog.places`, `AppDesignTokens`, existing `VisitProximityEvaluator`, `MapVisitRepository`.
- Produces: selected place flow, `PlaceDetailSheet`, location capsule, reward overlay.

- [ ] **Step 1: Add failing map-domain tests**

```swift
func testCatalogProvidesFiveUniquePins() {
    XCTAssertEqual(Set(PohangPlaceCatalog.places.map(\.id)).count, 5)
}

func testFirstPlaceIsNaeyeonsanTwelveFalls() {
    XCTAssertEqual(PohangPlaceCatalog.places.first?.name, "내연산 12폭포")
    XCTAssertEqual(PohangPlaceCatalog.places.first?.verificationRadiusMeters, 100)
}
```

- [ ] **Step 2: Run focused tests and confirm failure**

Expected: catalog or five-pin behavior is missing.

- [ ] **Step 3: Change `MapPin` identity without changing proximity math**

Use `placeID` as `id`; retain `districtID` separately. Map every catalog entry to one `MapPin`.

- [ ] **Step 4: Build the Hi-Fi map composition**

Render `pohang-local-map` full-screen, use normalized points for five `PohangMapPinView` buttons, and place a 44×44 pt Liquid Glass GPS button at the trailing safe-area edge using `location.fill`.

- [ ] **Step 5: Replace the existing temporary detail view with `PlaceDetailSheet`**

The sheet shows name, category, description, reward Asset, and `방문 인증 하고 이모지 획득하기`. Only this button calls `recordVisit()`.

- [ ] **Step 6: Add non-page progress and success feedback**

Map `MapLocationState` to `LocationStatusCapsule`; show `RewardAcquisitionOverlay` only after repository save succeeds. Use system detent animation and Reduce Motion-aware opacity fallback.

- [ ] **Step 7: Run map tests and Simulator build**

Expected: 99/100/101m tests, five-pin tests, and prior visit-count tests pass.

- [ ] **Step 8: Commit owned files**

```bash
git commit -m "feat: rebuild pohang reward map"
```

### Task 3: Emoji profile, card list, and editor

**Interfaces:**
- Consumes: `ProfilePresets`, `UserProfile`, `FriendCard`, repository protocols.
- Produces: updated `LocalProfileDraft`, compact/expanded sheet, editor callbacks, QR launch callback.

- [ ] **Step 1: Replace hair/headband tests with identity-editing tests**

```swift
func testEditingEmojiChangesOnlyEmoji() {
    var draft = LocalProfileDraft.preview
    let color = draft.backgroundColorHex
    draft.avatarEmoji = "🌊"
    XCTAssertEqual(draft.backgroundColorHex, color)
    XCTAssertEqual(draft.avatarEmoji, "🌊")
}

func testCancelKeepsSavedProfileValue() {
    let original = LocalProfileDraft.preview
    var editing = original
    editing.name = "Changed"
    XCTAssertNotEqual(editing, original)
}
```

- [ ] **Step 2: Run focused tests and confirm failure**

Expected: new draft properties do not exist.

- [ ] **Step 3: Refactor the draft to emoji identity**

`LocalProfileDraft` contains `name`, `introduction`, `avatarEmoji`, `backgroundColorHex`, and `earnedEmojiIDs`. Hair/headband types remain in persistence compatibility code only and disappear from new views.

- [ ] **Step 4: Build the compact and expanded sheet**

Compact state matches the supplied Pola composition. Expanded state shows the current profile then rounded friend cards. Keep the blue trailing action as `onStartQRExchange`.

- [ ] **Step 5: Build the full-screen editor**

Use a large `EmojiAvatarView`, preset background grid, earned emoji grid, name and introduction fields, cancel, and confirm. Save only on confirm.

- [ ] **Step 6: Verify long copy, empty cards, Dynamic Type, and Reduce Motion**

Run focused tests and use iPhone 17 Pro previews for compact, expanded, editor, and empty-list states.

- [ ] **Step 7: Commit owned files**

```bash
git commit -m "feat: add emoji profile identity"
```

### Task 4: Offline QR payload, image generation, scanner, and preview

**Interfaces:**
- Consumes: profile identity values and a save callback `(QRCardPayload) throws -> Void`.
- Produces: `QRCardCodec.encode`, `QRCardCodec.decode`, QR image, VisionKit scanner, exchange sheet.

- [ ] **Step 1: Add payload validation tests**

```swift
private func makePayload(color: String = "#FFD43B") -> QRCardPayload {
    QRCardPayload(
        schemaVersion: 1,
        profileID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        nickname: "Pola",
        introduction: "대전에서 온 폴라입니다.",
        avatarEmoji: "🐢",
        backgroundColorHex: color,
        earnedEmojiIDs: ["naeyeonsan-12-falls"],
        updatedAt: Date(timeIntervalSince1970: 0)
    )
}

func testPayloadRoundTrip() throws {
    let payload = makePayload()
    XCTAssertEqual(try QRCardCodec.decode(QRCardCodec.encode(payload)), payload)
}

func testRejectsForeignPrefix() {
    XCTAssertThrowsError(try QRCardCodec.decode("https://example.com"))
}

func testRejectsInvalidColor() {
    XCTAssertThrowsError(try QRCardCodec.validate(makePayload(color: "red")))
}
```

- [ ] **Step 2: Run focused tests and confirm failure**

Expected: QR types do not exist.

- [ ] **Step 3: Implement a compact versioned codec**

Define `QRCardPayload` as a mutable `Codable, Equatable, Sendable` struct with the exact fields used by `makePayload`. Encode JSON with a literal `applepie-card-v1:` prefix followed by Base64URL data. Enforce a 2,048-byte encoded limit, nickname ≤ 30 characters, introduction ≤ 120 characters, `#[0-9A-Fa-f]{6}`, and reward IDs from the catalog allow-list.

- [ ] **Step 4: Generate the QR image with CoreImage**

Use `CIFilter.qrCodeGenerator()`, correction level `M`, nearest-neighbor scaling, and a quiet-zone background. Throw instead of force-unwrapping filter output.

- [ ] **Step 5: Implement VisionKit scanning**

Wrap `DataScannerViewController` with `UIViewControllerRepresentable`. Recognize QR codes only, check `isSupported` and `isAvailable`, request camera access through the system, stop scanning after the first valid ApplePie payload, and return validation errors without saving.

- [ ] **Step 6: Build `QRExchangeView`**

Provide `내 QR` and `친구 QR 스캔` modes. After scanning, show a card preview and require `친구로 추가`. Show success only after the save callback returns.

- [ ] **Step 7: Run QR tests and build**

Expected: codec tests pass and Simulator build succeeds. Camera scanning remains an explicit device test.

- [ ] **Step 8: Commit owned files**

```bash
git commit -m "feat: add offline qr card exchange"
```

### Task 5: Integrate, remove network permissions, and verify on devices

**Interfaces:**
- Consumes: map/profile/QR feature commits.
- Produces: one iOS 26 app with SwiftData persistence and no network dependency.

- [ ] **Step 1: Merge feature branches one at a time**

After each merge run the full test target. Stop on the first failure and attribute it to that merge.

- [ ] **Step 2: Wire repositories and QR callbacks in `RootView`**

The profile blue action opens `QRExchangeView`. Scanned cards map to `FriendCard` by `friendProfileID`; update an existing record rather than duplicate it.

- [ ] **Step 3: Update permissions**

Add:
```xml
<key>NSCameraUsageDescription</key>
<string>친구의 ApplePie 프로필 QR 카드를 스캔합니다.</string>
```

Remove `NSBonjourServices` and `NSLocalNetworkUsageDescription`. Keep location permission.

- [ ] **Step 4: Remove PeerFeature from the app target**

Keep the files in Git for one verification cycle, but ensure the compiled app does not import Network and no UI reaches `PeerExchangeView`.

- [ ] **Step 5: Run the full Simulator suite**

Run:
```bash
xcodebuild -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieQRDerivedData test
```
Expected: `TEST SUCCEEDED`, zero failures, and no new Swift concurrency warnings.

- [ ] **Step 6: Perform two-iPhone offline validation**

On both phones enable Airplane Mode, then manually keep Wi-Fi and Bluetooth off. Launch the app, display Phone A QR, scan on Phone B, save, reverse directions, terminate both apps, relaunch, and confirm both friend cards persist. Also verify camera denial, invalid QR, duplicate profile update, GPS permission, reward acquisition, and haptics.

- [ ] **Step 7: Capture evidence**

Save iPhone screenshots for map, place detail, profile editor, QR display, scanner preview, and saved friend card. Record exact device/OS versions and test result counts in `docs/portfolio/raw/05-hifi-qr-validation.md`.

- [ ] **Step 8: Commit integration**

```bash
git commit -m "feat: integrate offline hifi qr experience"
```

---

## Copy-Paste Agent Prompts

### Foundation Agent — `gpt-5.6-terra / medium`

```text
Read docs/superpowers/specs/2026-08-11-hifi-qr-redesign.md and Task 1 of docs/superpowers/plans/2026-08-11-hifi-qr-redesign-implementation.md. Work only in a dedicated feature/hifi-foundation worktree created after Task 0 is committed. Follow TDD exactly, modify only Task 1 owned files, run focused tests and a full build, commit verified changes, and return branch, SHA, changed files, test/build evidence, and integration notes. You may edit project.pbxproj only to register AppDesignTokens.swift, PohangPlaceCatalog.swift, and ProfilePresets.swift in the ApplePie target; preserve all signing settings and make no other project-setting changes. Do not implement UI or QR scanning.
```

### Map Agent — `gpt-5.6-terra / medium`

```text
Read the approved spec and Task 2 of the implementation plan. Start only after the foundation commit is merged into this worktree. Modify only Map worker files. Reproduce the supplied Hi-Fi map, five pins, GPS status capsule, editable Naeyeonsan detail sheet, 100m verification, reward overlay, animation, and tests. Reuse existing CoreLocation and SwiftData protocols. Do not modify shared models, RootView, Info.plist, project settings, Profile, or QR files. Commit only after focused tests and Simulator build pass. Return branch, SHA, evidence, remaining Asset mismatches, and exact learner-editable values.
```

### Profile Agent — `gpt-5.6-luna / medium`

```text
Read the approved spec and Task 3 of the implementation plan. Start after the foundation commit. Modify only Profile worker files and FeatureModelTests. Replace the visible hair/headband avatar with the Hi-Fi emoji plus gradient identity, compact/expanded profile sheet, friend cards, and full-screen editor. Keep copy, emoji, colors, spacing, and animation constants easy for the learner to edit. Do not modify persistence models, RootView, Map, QR, Info.plist, or project settings. Run tests and an iPhone 17 Pro build, commit verified changes, and return SHA, evidence, screenshot mismatches, and editable file locations.
```

### QR Agent — `gpt-5.6-terra / medium`

```text
Read the approved spec and Task 4 of the implementation plan. Work in a dedicated feature/qr-exchange worktree after foundation is merged. Create QRExchangeFeature only. Implement versioned validated payload, CoreImage QR generation, VisionKit QR-only scanning, camera availability states, card preview, explicit save confirmation, and tests. No Network, MultipeerConnectivity, internet, GPS payload, shared model edits, RootView edits, or Info.plist edits. Run QR tests and Simulator build, commit verified changes, and return SHA, validation rules, device-only checklist, and evidence.
```

### Integration Agent — `gpt-5.6-terra / high`

```text
Read the approved spec and Task 5 of the implementation plan. Work on main only after foundation, map, profile, and QR branches report verified commits. Review each diff, merge one branch at a time, and run tests after every merge. You alone may edit shared SwiftData models/repositories, RootView, Info.plist, and project settings. Preserve the learner's Development Team setting, set iOS 26.0, remove local-network/Bonjour permissions, add camera usage text, disconnect PeerFeature, wire QR duplicate-update persistence, run the full Simulator suite, and provide the exact two-iPhone Airplane Mode checklist. Do not claim device success without the learner's recorded evidence. Commit only verified integration changes.
```
