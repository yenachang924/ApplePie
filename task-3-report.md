# Task 3 프로필 구현 보고서

작성일: 2026-08-11
브랜치: `feature/hifi-profile`

## 구현 요약

- Profile 로컬 draft를 hair/headband 조합형에서 `emoji + backgroundColorHex + earnedEmojiIDs` 구조로 교체했습니다.
- compact / expanded 프로필 시트, 친구 카드 목록, full-screen 편집기를 Profile 전용 파일로 분리했습니다.
- 파란 액션은 `onStartQRExchange` 콜백만 호출하도록 유지했고 QR 구현은 추가하지 않았습니다.
- peer 교환 호환성을 위해 `PeerCardPayload` 변환 시 hair/headband는 `ProfilePresets`의 compatibility 상수로만 채웁니다.

## RED → GREEN 기록

### RED

`FeatureModelTests`를 아래 요구로 먼저 변경했습니다.

- emoji 변경 시 색상은 유지된다.
- 취소 시 저장값은 바뀌지 않는다.
- 확인 시 편집값이 저장된다.
- 기본 draft는 learner-editable preset 값을 사용한다.

첫 테스트 실행에서는 아래 이유로 실패했습니다.

- `LocalProfileDraft.avatarEmoji`, `backgroundColorHex`, `earnedEmojiIDs` 미존재
- `ProfileEditorSession` 미존재
- `ProfilePresets.defaultAvatarEmoji` 등 새 preset 상수 미존재

### GREEN

- `LocalProfileDraft`를 새 identity 구조로 교체
- `ProfileEditorSession` 추가
- `ProfilePresets`에 기본값/샘플/호환 상수 집중
- `EmojiAvatarView`, `ProfileSheetView`, `ProfileCardListView`, `ProfileEditorView` 추가
- compact / expanded / empty / editor preview 추가

## 검증

### Focused test

명령:

`xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests`

결과:

- 8 tests executed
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

## Learner가 바로 수정할 위치

- 프로필 기본 이름/소개/이모지/배경색/샘플 친구 카드:
  `ApplePie/Features/Profile/ProfilePresets.swift`
- 시트 높이:
  `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- 간격/반경/애니메이션 공통 토큰:
  `ApplePie/Design/AppDesignTokens.swift`

## 셀프 리뷰

- 새 UI에서는 visible hair/headband를 완전히 제거했습니다.
- 저장은 `확인`에서만 일어나고 `취소`는 draft를 saved 값으로 되돌립니다.
- Reduce Motion에서는 expanded 전환을 `opacity` 위주로 제한했습니다.
- Dynamic Type 대응을 위해 시스템 폰트와 multiline/fixedSize 기반 레이아웃을 사용했습니다.

## 남은 확인 사항

- 실제 Hi-Fi 스크린샷 대조는 이 보고서 범위에서 수행하지 않았습니다.
- 기존 `PeerExchangeService.swift`의 non-Sendable warning은 이번 Task 3 범위 밖이라 건드리지 않았습니다.
