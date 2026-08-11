# Task 4 Report — 내 카드 1개 + 친구 목록

## 구현

- 확장 프로필 시트의 공통 헤더를 유일한 자기 프로필 카드로 유지했다.
- `ProfileCardListView`의 자기 프로필 입력과 렌더링을 제거하고 친구 카드 배열만 받도록 변경했다.
- 확장 콘텐츠는 `self header → 친구 → 친구 행 또는 빈 상태` 순서로 구성했다.
- 친구 행의 아바타, 이름, 소개, 획득 스티커를 유지하고 최소 높이를 44pt로 보장했다.
- 편집/QR 콜백, detent, 라우팅 및 SwiftData 데이터 흐름은 변경하지 않았다.

## TDD

- RED: `ProfileSheetExpandedContent`를 참조하는 신규 테스트가 미정의 심볼로 컴파일 실패하는 것을 확인했다.
- GREEN: 최소 콘텐츠 모델과 친구 전용 목록을 구현한 뒤 `FeatureModelTests` 22개가 통과했다.
- 회귀 테스트는 자기 카드 1개, 입력 친구 배열과 동일한 친구 행, 친구가 없을 때 헤더 아래의 단일 빈 상태를 검증한다.

## 검증

- `xcodebuild test -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieTask4FullTest`
  - 통과
- `xcodebuild build -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieTask4BuildVerified`
  - 통과
- `git diff --check`
  - 통과
- 부팅된 iPhone 17 Pro에서 프로필 compact 시트를 스크린샷으로 확인했다. 소스의 `Profile Expanded` 미리보기가 확장 상태도 제공한다.

## 자체 검토

- 변경 범위는 `ProfileSheetView.swift`, `ProfileCardListView.swift`, `FeatureModelTests.swift`와 본 보고서로 한정했다.
- Map, QR 및 모델 지속성 코드는 수정하지 않았다.

## Round 1 리뷰 수정

- 리터럴 `selfProfileCardCount` 및 입력 전달 전용 모델을 제거했다.
- `ProfileSheetExpandedComposition`은 실제 렌더링 순서인 `selfHeader → friendList`를 행 배열로 표현하며, `ProfileSheetView`가 해당 행을 직접 순회해 렌더링한다.
- `ProfileFriendList`는 친구 배열과 행/빈 상태를 의미적으로 표현한다. `ProfileCardListView`는 이 친구 전용 계약만 받아 자기 프로필을 받을 수 없고, 내부에서 친구 카드만 렌더링한다.
- 회귀 테스트는 자기 헤더 단일 항목이 친구 목록보다 앞서는 순서, 친구 ID 순서 보존, 빈 친구 목록의 빈 상태를 검증한다.
- focused `FeatureModelTests`, 전체 테스트 및 iPhone 17 Pro 빌드를 다시 통과했다.
