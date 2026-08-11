# Task 5 Report — Map Pin, GPS Status, Touch Feedback

## 구현

- `LocationVisualPhase`가 현재 위치 권한 상태와 100m 근접 평가를 `idle`, `checking`, `success`, `error`로 순수하게 매핑한다.
- GPS 상태 캡슐은 위상에 따라 위치/성공/오류 심볼, 안내 문구, 확인 중 `ProgressView`를 전환하며 화면 이동은 만들지 않는다.
- 선택된 핀은 한 번의 420ms spring pulse 후 `resting`으로 돌아가고, Reduce Motion에서는 pulse를 만들지 않는다.
- `PressFeedbackButtonStyle`은 눌림 시 0.96 축소와 0.82 불투명도를 제공한다. GPS, 44pt 핀, 방문 인증 버튼에 적용했다.
- iOS 26 Liquid Glass는 부동 GPS 제어에만 유지했고, Reduce Motion은 위치 이동/확대를 쓰지 않고 opacity 피드백만 사용한다.

## TDD

- RED: `LocationVisualPhase`와 `MapPinSelectionFeedbackState`를 참조한 신규 테스트가 미정의 심볼로 컴파일 실패하는 것을 확인했다.
- GREEN: 최소 상태 매핑과 유한 핀 피드백 상태를 구현한 뒤 focused `MapFeatureTests` 28개가 통과했다.
- 회귀 테스트는 권한/근접 상태별 시각 위상과 pulse 시작·종료 및 Reduce Motion 비활성화를 검증한다.

## 검증

- `xcodebuild test -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieTask5FinalTest`
  - 통과. 기존 `FeatureModelTests` actor-isolation 경고 및 `QRExchangeTests` 불필요한 `try` 경고만 남아 있다.
- `xcodebuild build -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieTask5FinalBuild`
  - 통과.
- `git diff --check`
  - 통과.
- 부팅된 iPhone 17 Pro에서 `/tmp/ApplePieTask5-final-map.png`로 GPS 상태 캡슐, 44pt 부동 GPS 제어, 지도 핀 배치를 스크린샷 점검했다.

## 자체 검토

- GPS 권한 요청·실시간 위치 시작, 100m 평가, 방문 저장/보상 전달, 확대·이동 제스처 및 시트 라우팅을 변경하지 않았다.
- Map 이외의 Profile/QR 계약은 건드리지 않았다.
- 선택 강조는 white ring으로만 유지하고 pulse는 종료 상태를 가지므로 무한 애니메이션을 만들지 않는다.
