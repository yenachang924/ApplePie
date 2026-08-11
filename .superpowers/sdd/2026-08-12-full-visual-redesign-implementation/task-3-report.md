# Task 3 Report — Persistent Profile Sheet

## 구현

- `ProfileSheetRouteModel`이 표시 상태와 compact/expanded 의미 라우트를 소유한다.
- 프로필 sheet는 항상 compact에서 시작하고, drag indicator·system detent·compact 배경 지도 상호작용을 유지하며 interactive dismissal을 막는다.
- 일반 sheet 닫힘은 compact 상태로 즉시 복구한다. QR 전환은 한 번만 큐잉해 sheet가 내려간 뒤 표시하며, QR 종료 후 compact로 복귀한다.
- 프로필 편집의 취소·확인·시스템 dismissal 모두 compact 복귀를 요청한다.
- 기존 SwiftData 저장, QR 친구 카드 교환, 지도 상태 및 QR payload에는 변경이 없다.

## TDD 및 검증

- RED: `ProfileSheetRouteModel` 미구현 상태에서 focused tests가 `ProfileSheetRouteModel` 미해결 오류로 실패하는 것을 확인했다.
- GREEN: `xcodebuild test -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests -only-testing:ApplePieTests/ApplePieTests -derivedDataPath /tmp/ApplePiePersistentSheetFinalTests` 종료 코드 0.
- Build: `xcodebuild build -quiet -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePiePersistentSheetFinalBuild` 종료 코드 0.
- 시각 검토: iPhone 17 Pro에서 compact 화면을 캡처·검토했다. `/tmp/applepie-persistent-sheet-final-compact.png`.
- expanded 스크린샷은 `simctl`이 drag 제스처 주입을 제공하지 않아 자동 캡처하지 못했다.

## Self-review

- `git diff --check` 통과.
- 변경 파일 목록에 지도 렌더링 파일 및 QR payload/codec 파일이 없다.
- QR 전환 큐는 QR 버튼 경로에서만 설정되며, 일반 dismiss 복구 테스트로 회귀를 방지한다.
