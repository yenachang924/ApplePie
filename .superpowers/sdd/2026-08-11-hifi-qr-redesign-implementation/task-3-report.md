# Task 3 프로필 구현 보고서

작성일: 2026-08-11
브랜치: `feature/hifi-profile`

## 구현 요약

- Profile 로컬 draft를 hair/headband 조합형에서 `emoji + backgroundColorHex + earnedEmojiIDs` 구조로 교체했습니다.
- compact / expanded 프로필 시트, 친구 카드 목록, full-screen 편집기를 Profile 전용 파일로 분리했습니다.
- 파란 액션은 `onStartQRExchange` 콜백만 호출하도록 유지했고 QR 구현은 추가하지 않았습니다.
- peer 교환 호환성을 위해 `PeerCardPayload` 변환 시 hair/headband는 `ProfilePresets`의 compatibility 상수로만 채웁니다.

## RED → GREEN 기록

### 초기 RED

`FeatureModelTests`를 아래 요구로 먼저 변경했습니다.

- emoji 변경 시 색상은 유지된다.
- 취소 시 저장값은 바뀌지 않는다.
- 확인 시 편집값이 저장된다.
- 기본 draft는 learner-editable preset 값을 사용한다.

첫 테스트 실행에서는 아래 이유로 실패했습니다.

- `LocalProfileDraft.avatarEmoji`, `backgroundColorHex`, `earnedEmojiIDs` 미존재
- `ProfileEditorSession` 미존재
- `ProfilePresets.defaultAvatarEmoji` 등 새 preset 상수 미존재

### 초기 GREEN

- `LocalProfileDraft`를 새 identity 구조로 교체
- `ProfileEditorSession` 추가
- `ProfilePresets`에 기본값/샘플/호환 상수 집중
- `EmojiAvatarView`, `ProfileSheetView`, `ProfileCardListView`, `ProfileEditorView` 추가
- compact / expanded / empty / editor preview 추가

### Round 1 RED

리뷰 반영을 위해 아래 테스트를 먼저 추가했습니다.

- confirm 시 save callback이 정확히 1회 호출된다.
- cancel은 save callback을 호출하지 않는다.
- 편집 중이 아닐 때 외부 profile 변경이 즉시 동기화된다.
- 편집 중 외부 profile 변경은 draft를 덮어쓰지 않고 편집 종료 후 반영된다.

첫 실행에서는 `ProfileSheetState`가 없어 실패했습니다.

### Round 1 GREEN

- `ProfileSheetState`를 추가해 저장/편집/외부 입력 동기화 정책을 view 밖에서 고정했습니다.
- `ProfileSheetView`는 `profile` 입력과 `onSaveProfile` callback을 명시적으로 받도록 바꿨습니다.
- confirm에서는 `onSaveProfile`을 정확히 1회 호출하고 cancel에서는 호출하지 않습니다.
- 편집 중 외부 변경은 defer하고, 편집 중이 아닐 때만 즉시 동기화합니다.
- 보고서를 요구 경로로 옮기고 repo root 보고서는 제거했습니다.

## 동기화 정책

- 부모가 주는 `profile`이 바뀌고 현재 편집 중이 아니면 `savedDraft`, `editorSession.saved`, `editorSession.draft`를 즉시 새 값으로 동기화합니다.
- 현재 편집 중이면 외부 변경을 `deferredExternalDraft`로 보관하고 현재 draft는 유지합니다.
- 편집 중 cancel하면 보관된 외부 변경을 적용합니다.
- 편집 중 confirm하면 로컬 편집 결과를 우선 저장 callback으로 올리고, 보관된 외부 변경은 버립니다. 이후 실제 source of truth는 부모가 다시 내려주는 `profile` 값으로 재동기화됩니다.

## 검증

### Focused test

명령:

`xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests`

결과:

- 12 tests executed
- 0 failures
- `** TEST SUCCEEDED **`

### Simulator build

명령:

`xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`

결과:

- `** BUILD SUCCEEDED **`

## 수정 파일

- `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- `ApplePie/Features/Profile/ProfilePresets.swift`
- `ApplePie/Features/Profile/EmojiAvatarView.swift`
- `ApplePie/Features/Profile/ProfileCardListView.swift`
- `ApplePie/Features/Profile/ProfileEditorView.swift`
- `ApplePie/Features/Profile/ProfileSheetView.swift`
- `ApplePieTests/FeatureModelTests.swift`
- `ApplePie.xcodeproj/project.pbxproj`
- `.superpowers/sdd/2026-08-11-hifi-qr-redesign-implementation/task-3-report.md`

## Learner가 바로 수정할 위치

- 프로필 기본 이름/소개/이모지/배경색/샘플 친구 카드:
  `ApplePie/Features/Profile/ProfilePresets.swift`
- 시트 높이, 저장/동기화 정책:
  `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- 간격/반경/애니메이션 공통 토큰:
  `ApplePie/Design/AppDesignTokens.swift`

## 셀프 리뷰

- 새 UI에서는 visible hair/headband를 완전히 제거했습니다.
- 저장은 `확인`에서만 일어나고 `취소`는 save callback을 호출하지 않습니다.
- `ProfileSheetView`는 통합 시 `profile`과 `onSaveProfile`을 명시적으로 주입할 수 있습니다.
- Reduce Motion에서는 expanded 전환을 `opacity` 위주로 제한했습니다.
- Dynamic Type 대응을 위해 시스템 폰트와 multiline/fixedSize 기반 레이아웃을 사용했습니다.

## 남은 확인 사항

- 실제 Hi-Fi 스크린샷 대조는 이 보고서 범위에서 수행하지 않았습니다.
- 기존 `PeerExchangeService.swift`의 non-Sendable warning은 이번 Task 3 범위 밖이라 건드리지 않았습니다.
