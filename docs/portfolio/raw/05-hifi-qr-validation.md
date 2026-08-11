# Task 5 — Hi-Fi QR 통합 검증 기록

## 1. 해결하려던 사용자 문제

지도에서 획득한 보상, 프로필 편집 결과, QR 기반 친구 카드 교환이 서로 끊기지 않고 하나의 오프라인 흐름으로 이어져야 했다. 사용자가 프로필에서 바꾼 캐릭터 구성이 즉시 카드 UI와 QR payload에 반영되고, 상대가 스캔한 친구 카드도 같은 캐릭터 구성을 재현해야 했다.

## 2. 이번 통합에서 확정한 정책

- `avatarEmoji`는 캐릭터 본체다.
- `backgroundColorHex`는 캐릭터의 Identity Color다.
- GPS 방문 보상은 캐릭터 본체를 바꾸지 않고 별도 sticker로 취급한다.
- 편집기는 획득한 reward 중 최대 1개만 featured sticker로 선택할 수 있다.
- compact / expanded / QR / friend card는 모두 캐릭터 오른쪽 위 작은 overlay sticker를 같은 정책으로 렌더링한다.
- QR은 `featuredRewardEmojiID`만 전송하고, GPS 좌표·방문 기록은 전송하지 않는다.
- QR schema v1 호환은 optional decode로 유지한다. 구버전 payload에는 featured sticker가 없어도 decode된다.

이 정책을 택한 이유는 “지도 보상 획득”과 “프로필 대표 캐릭터 선택”의 의미를 분리하기 위해서다. reward가 캐릭터 본체를 덮어쓰면 사용자가 직접 고른 프로필 정체성이 약해지고, 반대로 sticker로 분리하면 프로필 편집 자유도와 보상 표시를 함께 유지할 수 있다.

## 3. 최종 상태 흐름

```text
RootView 시작
  → SwiftData에서 현재 UserProfile fetch, 없으면 생성
  → UserProfile → LocalProfileDraft 매핑
  → Profile sheet / QR sheet / FriendCard list가 같은 draft·friend state 공유

프로필 편집
  → draft에서 avatarEmoji / backgroundColorHex / featuredRewardEmojiID 수정
  → 저장 확인 시 SwiftData UserProfile upsert
  → compact / expanded character 즉시 재렌더링
  → 취소 시 기존 저장 상태 유지

지도 보상 획득
  → rewardEmojiID를 UserProfile.earnedEmojiIDs에 union
  → 중복 없이 저장
  → 편집기 sticker 선택 후보와 획득 목록에 즉시 반영
  → featured sticker가 earned 목록 밖이면 자동 제거

QR 생성
  → 최신 LocalProfileDraft + profileID + updatedAt으로 QR payload 생성
  → avatarEmoji / backgroundColorHex / earnedEmojiIDs / featuredRewardEmojiID 포함
  → GPS/좌표/방문기록 제외

QR 스캔
  → payload decode + 유효성 검사
  → featured sticker가 known reward이며 earned 목록에 있는지 확인
  → friendProfileID 기준 upsert
  → 기존 카드보다 payload.updatedAt이 오래되면 저장 거부
  → 저장 후 friend card UI가 동일한 character + sticker 구성으로 렌더링
```

## 4. 구현 핵심

- `RootView`가 Profile / Map / QR을 직접 통합하고 SwiftData 저장 책임을 가진다.
- `RootView`의 QR 저장 경계는 stale payload를 `QRFriendCardSaveError.stalePayload`로 승격해, QR UI가 “저장 성공” 대신 명시적 거절 메시지를 보여준다.
- `SwiftDataUserProfileRepository.save(_:)`는 현재 사용자 프로필을 insert가 아니라 `id` 기준 upsert로 저장한다.
- `SwiftDataFriendCardRepository.save(_:)`는 `id` 또는 `(ownerProfileID, friendProfileID)` 기준으로 친구 카드를 upsert한다.
- `PohangMapView`는 reward 획득 시 `onRewardAcquired` callback으로 상위 통합 계층에 reward ID를 전달한다.
- `EmojiAvatarView`는 learner-editable token(`overlayScale`, `overlayOffsetX`, `overlayOffsetY`)으로 sticker overlay를 렌더링하고, QR preview도 같은 컴포넌트를 재사용한다.
- `Project.yml`과 `Info.plist`는 Camera + Location permission을 유지하고, Bonjour / Local Network permission을 제거했다.
- `PeerFeature` 소스는 Git에는 남기되 app/test target 소스 빌드 단계에서 제외했다.

## 5. RED → GREEN 검증 기록

### RED 1 — 통합 저장 계층 부재

초기에는 `RootView`가 프로필 저장, QR 저장, reward 반영을 연결하지 않아 통합 테스트가 실패했다. 현재 사용자 생성·프로필 저장·친구 카드 upsert·구버전 payload 보호를 검증하는 테스트를 먼저 추가했고, `RootViewPersistence`를 구현한 뒤 통과시켰다.

### RED 2 — character pivot 미반영

featured sticker field와 QR validation 규칙이 없던 상태에서 sticker 정책 테스트를 먼저 추가했다. 이후 `featuredRewardEmojiID`를 `UserProfile`, `FriendCard`, `LocalProfileDraft`, `QRCardPayload`에 additive field로 넣고, overlay rendering 및 validation을 구현해 GREEN으로 전환했다.

## 6. 자동 검증 결과

| 검증 항목 | 명령 / 근거 | 실제 결과 |
| --- | --- | --- |
| 통합 전 baseline | 전체 Simulator test | 62 tests, 0 failures |
| 집중 RED→GREEN 회귀 | `ApplePieTests`, `FeatureModelTests`, `QRExchangeTests` | 48 tests, 0 failures |
| 최종 전체 Simulator suite | `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'` | 68 tests, 0 failures |
| 최종 전체 build | `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'` | `** BUILD SUCCEEDED **` |
| iOS 26 적용 확인 | build 산출물 `Info.plist`의 `MinimumOSVersion`, SDK 정보 | `MinimumOSVersion = 26.0`, `DTSDKName = iphonesimulator26.5` |
| 권한 정적 검증 | build 산출물 `Info.plist` | `NSCameraUsageDescription`, `NSLocationWhenInUseUsageDescription` 존재, `NSBonjourServices`/`NSLocalNetworkUsageDescription` 없음 |
| Peer 소스 컴파일 제외 | `project.pbxproj` source build phase 검색 | `PeerExchangeView.swift in Sources` 등 매치 없음 |
| 통합 UI 계층 네트워크 의존 제거 | `ApplePie/App`, `Features/Profile`, `Features/QRExchange`, `Features/MapFeature` 검색 | `import Network` 및 Peer UI 진입점 매치 없음 |
| compiled binary 링크 점검 | app binary 링크 검색 | `Network`, `Multipeer`, `Bonjour` 매치 없음 |

## 7. 추가한 테스트 포인트

- 현재 사용자가 없을 때 `UserProfile`을 생성한다.
- 프로필 저장 시 현재 사용자 레코드를 중복 생성하지 않는다.
- QR 스캔 결과는 `friendProfileID` 기준으로 upsert되고 duplicate를 만들지 않는다.
- 기존 친구 카드보다 오래된 `updatedAt` payload는 저장하지 않는다.
- Root 경계는 stale QR을 bool 성공처럼 삼키지 않고 typed error로 바꿔 UI에 전달한다.
- QR view model은 stale 저장 거절 시 success를 세우지 않고 비성공 메시지를 유지한다.
- 지도 reward는 `earnedEmojiIDs`에 union되며 중복되지 않는다.
- earned 목록 밖 sticker는 featured로 유지되지 않는다.
- 구버전 QR payload는 featured sticker 없이도 decode된다.
- featured sticker가 earned 목록 밖이면 QR decode 단계에서 거부된다.

## 8. 남은 수동 검증 범위

아래 항목은 2026년 8월 11일 기준 아직 실행하지 않았다. 실제 두 대의 iPhone이 필요하며, 이 문서에서는 성공 결과를 주장하지 않는다.

- [ ] iPhone A에서 프로필 편집 후 저장하면 compact / expanded profile character가 즉시 갱신되는지 확인
- [ ] iPhone A에서 편집 취소 시 저장 전 상태가 그대로 유지되는지 확인
- [ ] iPhone A에서 지도 reward 획득 후 편집기 sticker 후보에 즉시 나타나는지 확인
- [ ] iPhone A에서 earned 밖 sticker는 선택되지 않는지 확인
- [ ] iPhone A에서 featured sticker를 선택한 뒤 QR 생성 화면 preview가 같은 구성을 보여주는지 확인
- [ ] iPhone B가 A의 QR을 스캔했을 때 friend card에 같은 avatar / color / sticker 조합이 재현되는지 확인
- [ ] 같은 친구를 다시 스캔했을 때 duplicate 대신 기존 card가 갱신되는지 확인
- [ ] 더 오래된 QR을 다시 스캔했을 때 기존 최신 friend card가 유지되는지 확인
- [ ] 앱 권한 화면에 Camera / Location만 보이고 Local Network 권한이 노출되지 않는지 확인
- [ ] 오프라인 상태에서도 QR 교환과 기존 friend card 표시가 동작하는지 확인

## 9. 현재 blocker

자동 검증은 완료됐지만, 실제 두 대의 iPhone을 이용한 수동 QR 스캔·카메라 권한·오프라인 현장 검증은 아직 수행하지 못했다. 따라서 “실기기 검증 완료”는 주장할 수 없고, 현재 blocker는 실기기 2대와 수동 검증 시간 확보뿐이다.

## 10. 면접에서 설명할 핵심 3문장

1. 이번 통합에서는 프로필 정체성(`avatarEmoji`, `backgroundColorHex`)과 지도 보상(`featuredRewardEmojiID`)의 의미를 분리해, 캐릭터 본체는 유지하면서 reward를 overlay sticker로만 표현했습니다.
2. `RootView`가 SwiftData upsert와 QR merge 보호를 직접 통합하도록 바꿔, 프로필 저장·reward 획득·QR 스캔이 모두 하나의 로컬 상태 흐름으로 이어지게 했습니다.
3. 최종 빌드에서는 iOS 26 target, Camera + Location permission 유지, Bonjour/Local Network 제거, PeerFeature 비컴파일, 68개 테스트 통과까지 자동 근거를 확보했지만, 두 대의 iPhone 수동 검증은 아직 체크하지 않았습니다.
