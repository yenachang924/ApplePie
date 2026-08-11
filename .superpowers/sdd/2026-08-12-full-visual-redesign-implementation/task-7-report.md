# Task 7 Report — Place Detail, Reward, QR

## 구현

- 장소 상세를 보상 에셋 → 카테고리/제목 → 설명 → 단일 GPS 인증 액션 순서로 재구성했다.
- GPS 인증 상태(`idle`, `checking`, `outside`, `eligible`, `saving`, `saved`, `error`)를 명시적으로 모델링하고 저장 실패 시 보상 성공 상태로 전환하지 않도록 했다.
- 기존 프로필 compact → 장소 상세 sheet 경로와 저장 성공 후 sheet dismiss → 보상 overlay 순서를 유지했다.
- 보상 overlay는 카탈로그 에셋·체크 표시·1회 성공 햅틱·유한 scale/opacity 전환을 사용하며 Reduce Motion에서는 opacity 전환을 사용한다.
- QR 생성/스캔의 checking/success/error 상태를 상태 캡슐로 구분했다. 기존 payload codec, 카메라 권한, stale/duplicate 검증, 친구 카드 저장 오류 처리는 변경하지 않았다.
- 모든 신규 주요 버튼은 44pt 이상이며 공통 press feedback과 VoiceOver 레이블을 적용했다.

## TDD 및 검증

- RED: `MapFeatureTests`와 `QRExchangeTests`에 GPS 상태/저장 실패, QR 생성 실패, QR 스캔 상태 전환 테스트를 먼저 추가했고 미구현 API로 실패함을 확인했다.
- GREEN: 대상 테스트 통과.
  - `xcodebuild test -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/MapFeatureTests -only-testing:ApplePieTests/QRExchangeTests -derivedDataPath /tmp/ApplePieTask7Green`
- 전체 빌드 통과.
  - `xcodebuild build -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieTask7Build`
- 시뮬레이터 런치 화면 캡처: `/tmp/applepie-task7-launch.png`. 지도·상태 캡슐의 기본 배치와 버튼 크기를 확인했다.

## 자체 검토

- 저장 실패는 `records`에 append되지 않고 `error` 상태로만 남아 reward presentation을 호출하지 않는다.
- QR 저장 실패와 stale payload는 기존대로 pending 친구 카드를 유지하고 success 메시지를 비운다.
- Liquid Glass 계열 material은 상태 capsule/주요 컨트롤에만 사용했고 내용 카드/overlay 본문은 표준 surface를 사용했다.

## Round 1 수정

- 위치 권한 거부, 위치 불가, 위치 조회 실패를 저장 실패와 분리했다. 이 상태에서는 방문 저장 primary action이 비활성이고, 별도 위치 재확인 또는 설정 열기 action이 `LiveLocationProvider`/앱 설정 route로 연결된다.
- QR 생성은 view model 초기화 시 `.checking`으로 시작하고 화면 task에서 실제 생성 후 `.success` 또는 `.error`로 전환한다. checking 중에는 loading UI를 표시한다.
- QR 친구 저장, 카메라 설정, 취소 버튼에 공통 press feedback과 44pt 이상 hit target을 적용했다.
- 검증: focused Map/QR tests, full tests, simulator build 통과.

## Final touch

- QR 스캐너 취소 버튼의 hit target을 가로·세로 모두 최소 44pt로 보완했다.
