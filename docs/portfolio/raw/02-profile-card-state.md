# 프로필 카드 sheet의 로컬 상태 전이 설계

## 1. 해결하려던 사용자 문제

지도 화면을 가리지 않으면서 현재 프로필을 빠르게 확인하고, 필요할 때 같은 sheet를 확장해 개인 카드 목록을 볼 수 있어야 했다. 사용자는 닉네임·한 줄 소개와 아바타 구성을 한 화면에서 바꿀 수 있어야 한다.

## 2. 기술적 제약

- 앱의 배포 대상은 iOS 17이지만 iOS 26의 Liquid Glass를 우선 사용해야 했다.
- `Models/**`, 앱 진입점, project 설정은 이 작업의 소유 범위가 아니었다.
- 프로필 화면의 샘플 데이터와 아바타 구성은 네트워크나 이미지 asset 없이 로컬에서 제공해야 했다.
- 기존 영속 프로필은 `UserProfile`과 `UserProfileRepository`를 통해 다루며, 친구 관계 카드는 별도 `FriendCard` 모델/저장소로 이미 분리되어 있었다.

## 3. 최초 가설

`PresentationDetent` 선택 값을 상태로 두고, 축소 detent에서는 요약 헤더만, 확장 detent에서는 카드 목록까지 그리면 하나의 sheet에서 자연스러운 상태 전이가 가능하다고 보았다. 편집 중 값은 feature 소유의 값 타입 draft로 관리하면 UI 표현과 영속 모델을 결합하지 않을 수 있다고 가정했다.

## 4. 실제로 발견한 문제

- 앱 진입점 `RootView`는 공통 소유 파일이고 현재는 단순 텍스트만 표시한다. 따라서 feature 코드만으로는 앱 시작 시 sheet를 실제로 붙일 수 없었다.
- sheet host와 내부 view 양쪽에 detent selection을 설정하면, host의 고정 binding이 드래그에 의한 확장 전이를 막을 수 있었다. host에서는 표시 여부만 관리하고 detent 상태는 `ProfileSheetView` 한 곳에서 관리하도록 정리했다.
- iOS 26 전용 `.glassProminent` 버튼 스타일은 iOS 17 배포 대상에서 availability guard 없이는 컴파일되지 않았다.

## 5. 고려한 대안과 trade-off

1. `UserProfile` 모델에 아바타 파츠와 편집 상태를 추가한다.
   - 장점: 저장 모델과 UI가 바로 연결된다.
   - 단점: 모델 소유 범위를 침범하고, UI 실험용 세부 표현이 영속 스키마에 섞인다.
2. 아바타 조합을 이미지 파일 조합으로 저장한다.
   - 장점: 복잡한 일러스트 표현에 유리하다.
   - 단점: asset 관리와 경로/버전 호환이 필요하며, 현재 요구한 로컬 선택값 UI에는 과하다.
3. feature 내부 `LocalProfileDraft`와 `ProfileAvatar` 값 타입으로 화면 상태를 분리한다.
   - 장점: 테스트가 간단하고, 아바타의 각 파츠가 독립된 선택값으로 바뀐다.
   - 단점: 현재는 앱 재실행 후 변경을 보존하지 않는다.

## 6. 최종 선택과 근거

세 번째 방식을 선택했다. `LocalProfileDraft`는 이름, 소개, `ProfileAvatar`를 갖고, `ProfileAvatar`는 `ProfileHair`, `ProfileHeadband`, `ProfileCardColor`, 이모지 문자열을 가진다. 아바타는 `ComposedAvatarView`가 SwiftUI shape와 텍스트로 렌더링하므로 외부 이미지 asset이나 URL이 필요 없다.

`ProfileSheetView`는 `selectedDetent`를 직접 보유한다. 초기값은 `.height(ProfileSheetPresentation.compactHeight)`이고, 확장 높이와 같아질 때만 `LocalProfileCard.samples`를 표시한다. `.presentationBackgroundInteraction(.enabled(upThrough: ...))`로 축소 상태에서 뒤의 지도 상호작용을 허용한다.

Liquid Glass는 `profileGlassCard()`와 `ProfileEditButton`에만 적용했다. iOS 26에서는 `glassEffect()`/`.glassProminent`, 이전 OS에서는 material/`.borderedProminent`를 사용한다. 따라서 데이터 상태와 OS별 표면 스타일은 서로 의존하지 않는다.

## 7. 핵심 데이터 흐름

1. 통합 계층이 `ProfileSheetHost`로 지도 view를 감싼다.
2. `ProfileSheetHost.isPresented`의 초기값이 `true`여서 sheet를 표시한다.
3. `ProfileSheetView.selectedDetent`가 축소 또는 확장 높이를 선택한다.
4. 확장 상태면 feature 로컬 `LocalProfileCard.samples`가 렌더링된다.
5. 편집 버튼은 `isEditing`을 바꾸고 `ProfileEditorView`에 `$draft` binding을 전달한다.
6. Picker/TextField가 `LocalProfileDraft`의 값만 갱신하고, `ComposedAvatarView`와 헤더가 해당 값을 즉시 다시 그린다.

기존 `ProfileFeatureModel`은 별도의 데이터 흐름이다. `@Observable` 모델이 `UserProfileRepository.fetch(id:)`로 `UserProfile`을 읽어 `profile`에 보관한다. 현재 새 sheet UI는 이 모델을 주입받지 않는다. 또한 `FriendCard`는 친구 관계를 위한 별도 모델로 남아 있으며, sheet의 `LocalProfileCard`는 포트폴리오용 로컬 표시 데이터일 뿐 `FriendCard`를 대체하거나 저장하지 않는다.

## 8. 중요한 코드 위치와 symbol

- `ApplePie/Features/Profile/ProfileFeatureModel.swift`
  - `ProfileFeatureModel`: `@Observable` 기반의 영속 프로필 조회 상태.
  - `LocalProfileDraft`, `ProfileAvatar`: 편집 가능한 화면 전용 값 상태.
  - `ProfileSheetPresentation`: `compactHeight`, `expandedHeight` 디자인 상수.
  - `ProfileSheetHost`, `ProfileSheetView`: sheet 표시와 detent 상태 전이.
  - `ProfileEditorView`: 닉네임·소개·아바타 파츠 편집 binding.
  - `ComposedAvatarView`: 선택값을 shape와 emoji로 조합하는 로컬 렌더러.
  - `profileGlassCard()`, `ProfileEditButton`: iOS 26 glass와 하위 OS fallback.
- `ApplePieTests/FeatureModelTests.swift`
  - `testLocalProfileDraftStartsWithComposableAvatarChoices`
  - `testAvatarChoiceUpdatesOnlyTheSelectedPart`
  - `testSheetStartsInCompactPresentation`

## 9. 실패 사례와 해결 과정

첫 컴파일에서 iOS 26 전용 `.glassProminent`를 일반 view body에서 직접 사용해 availability 오류가 발생했다. `ProfileEditButton` 내부에서 `if #available(iOS 26.0, *)`로 분기해 해결했다.

아바타 머리 모양을 `@ViewBuilder private var hair: some Shape`로 반환하려 했지만, 조건부 result builder가 만든 `_ConditionalContent`는 `Shape`를 만족하지 않아 컴파일에 실패했다. `Group` 안에서 shape를 선택하고 공통 색상·크기 modifier를 `View`에 적용하는 `hairLayer`로 바꿨다.

초기에는 host에도 고정된 detent selection을 두었다. 이 방식은 확장 상태로의 사용자 드래그를 고정할 수 있으므로 제거했다. detent는 `ProfileSheetView`의 `@State selectedDetent` 하나가 소유한다.

## 10. 검증 방법과 실제 결과

- `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests`
  - 통과. 기존 repository 기반 profile load test와 새 로컬 draft/파츠 독립성/축소 높이 상태 테스트가 실행됐다.
- `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator'`
  - 통과.
- `git diff --check`
  - 통과.

UI 자동화로 실제 드래그 제스처를 수행한 테스트는 추가하지 않았다. 검증한 상태 전이는 detent 초기 상태와 선택값 변경이 다른 아바타 선택값을 보존하는 단위 테스트 범위다.

## 11. 아직 남은 한계

- `RootView` 통합 전에는 앱 실행 시 실제 sheet가 표시되지 않는다. 통합 담당자가 지도 view를 `ProfileSheetHost`로 감싸야 한다.
- `LocalProfileDraft`는 메모리 상태다. 완료 버튼은 sheet를 닫을 뿐 repository 저장을 호출하지 않는다.
- 명시적인 취소 버튼, 편집 전 snapshot, 저장 실패 시 복원 흐름은 구현하지 않았다. 현재 sheet를 닫아도 binding으로 수정한 draft가 해당 `ProfileSheetView` 수명 동안 남는다.
- `@Observable ProfileFeatureModel`은 구현돼 있지만 새 sheet UI에 주입되지 않았다. 실제 저장 연동 시에는 draft를 영속 프로필로 매핑하는 별도 통합 계층이 필요하다.
- 실제 지도와 sheet의 크기/여백은 `TODO(Learner)` 상수를 통해 후속 조정이 필요하다.

## 12. Apple 공식 참고 자료

- [PresentationDetent](https://developer.apple.com/documentation/swiftui/presentationdetent)
- [PresentationBackgroundInteraction](https://developer.apple.com/documentation/swiftui/presentationbackgroundinteraction)
- [enabled(upThrough:)](https://developer.apple.com/documentation/swiftui/presentationbackgroundinteraction/enabled)
- [Managing model data in your app](https://developer.apple.com/documentation/swiftui/managing-model-data-in-your-app)
- [Observable()](https://developer.apple.com/documentation/observation/observable())

## 13. 면접에서 설명할 핵심 3문장

1. 하나의 sheet에서 detent 선택을 단일 상태로 소유해 축소 요약과 확장 카드 목록을 전환하고, 축소 상태에서만 지도 상호작용을 허용했습니다.
2. 영속 `UserProfile`/친구 관계 `FriendCard`와 화면 전용 `LocalProfileDraft`를 분리해, UI 실험용 아바타 파츠가 저장 모델을 오염시키지 않게 했습니다.
3. iOS 26 Liquid Glass는 availability 분기로 표면 스타일에만 적용하고, 상태·편집·아바타 조합 로직은 iOS 버전과 독립적으로 유지했습니다.
