# Full Visual Redesign — 통합 검증 기록

## 결론 범위

Task 1–7 통합본은 iPhone 17 Pro Simulator와 iPhone 13 Pro에서 빌드·자동 테스트를 통과했다. 이 문서는 자동화된 계약 검증과 수동 실기기 확인을 분리한다. GPS 현장 정확도, 햅틱, 실제 카메라 QR 교환은 증적이 없으므로 완료라고 주장하지 않는다.

## 자동 증적

| 대상 | 명령/결과 |
| --- | --- |
| iPhone 17 Pro Simulator (iOS 26.5) 전체 XCTest | `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,id=EBF43B4D-CFEE-4A7C-A111-27B5047FABD5' -derivedDataPath /tmp/ApplePieTask8SimulatorFinalTest` — 109 tests, 0 failures, exit 0 |
| iPhone 17 Pro Simulator build | `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,id=EBF43B4D-CFEE-4A7C-A111-27B5047FABD5' -derivedDataPath /tmp/ApplePieTask8SimulatorBuild` — exit 0 |
| Simulator launch capture | `/tmp/ApplePieTask8-simulator-launch.png` — build artifact installed and `academy.applepie` process launched; this is launch evidence, not a manual interaction pass |
| iPhone 13 Pro device build | `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'id=00008110-0000788621FA401E' -derivedDataPath /tmp/ApplePieTask8DeviceBuild` — signing build exit 0 |
| iPhone 13 Pro focused XCTest | `ApplePieTests`, `FeatureModelTests`, `MapFeatureTests`, `QRExchangeTests` — 98 tests, 0 failures, exit 0; result: `/tmp/ApplePieTask8DeviceTests/Logs/Test/Test-ApplePie-2026.08.12_07-10-16-+0900.xcresult` |

## 자동 회귀 범위

| 요구 계약 | 증적 테스트 |
| --- | --- |
| profile/place route 동시 표시 금지 | `FeatureModelTests.testProfileAndPlaceDetailAreNeverPresentedAtTheSameTime` |
| self card는 한 번만, friend list보다 먼저 표시 | `FeatureModelTests.testExpandedProfileCompositionRendersTheSelfHeaderBeforeTheFriendList` |
| 지도 1–3배 zoom clamp | `MapFeatureTests.testMapTransformClampsScaleToOneThroughThree` |
| 완전 포항 지도 asset | `MapFeatureTests.testCompletePohangMapAssetLoadsFromTheAppBundle` |
| GPS 99m/100m/101m 경계 | 기존 99m·101m evaluator 테스트와 `ApplePieTests.testVisitEligibilityAllowsAnInsideLocationThatRoundsToOneHundredMeters` |
| QR stale/duplicate 보호 | `ApplePieTests.testRootViewPersistenceThrowsStaleSaveErrorAtQRBoundary`, `ApplePieTests.testRootViewPersistenceUpsertsFriendCardByFriendProfileID`, `QRExchangeTests.testMergeProtectionRejectsOlderIncomingPayload` |
| Reduce Motion 정책 | `MapFeatureTests.testSelectedPinFeedbackPulsesOnceThenReturnsToRest` |

100m 회귀는 실제 거리로 판정하고 표시값만 반올림하는 정책을 따른다. 약 100.1m 좌표는 표시상 100m여도 반경 밖이므로, 반경 안이면서 100m로 표시되는 좌표를 fixture로 사용했다.

## 프로젝트·권한 점검

- Task 8 변경 범위는 `ApplePieTests/ApplePieTests.swift`와 검증 문서뿐이며 production feature source는 변경하지 않았다.
- 서명 설정은 ApplePie target의 `DEVELOPMENT_TEAM=M63YMWAA5V`, bundle ID `academy.applepie`로 확인했다.
- `Info.plist`에는 카메라와 사용 중 위치 권한 설명만 있다.
- `CODE_SIGN_ENTITLEMENTS` 설정, `NSLocalNetworkUsageDescription`, `NSBonjourServices` 및 Network/Bonjour entitlement는 없다. device build의 generated entitlements도 application identifier, team identifier, `get-task-allow`뿐이다.
- 정적 검색상 기존 `Features/PeerFeature`에는 Network/Bonjour 구현 파일이 남아 있다. 이 기록은 entitlement가 없다는 확인이지, 해당 legacy source를 삭제하거나 기능적으로 검증했다는 뜻은 아니다.

## 남은 수동 실기기 체크리스트

- [ ] 위치 권한 허용 후 GPS status capsule 변화 확인
- [ ] 현장 좌표에서 100m 안/밖 방문 인증 및 district segment 변화 확인
- [ ] reward overlay가 한 번만 보이고 햅틱이 한 번만 발생하는지 확인
- [ ] compact profile sheet를 위로 끌어 friend list 전환 확인
- [ ] profile 편집 후 재실행 영속성 확인
- [ ] 두 iPhone의 실제 카메라 QR 스캔, duplicate upsert, stale QR 거절 확인
- [ ] 비행기 모드에서 map/profile/QR 핵심 흐름 확인

수동 항목은 사람이 기기를 조작하고 화면·센서·카메라 결과를 별도로 기록할 때만 체크한다.
