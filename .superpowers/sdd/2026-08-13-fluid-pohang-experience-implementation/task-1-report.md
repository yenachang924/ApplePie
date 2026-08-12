# Task 1 보고서 — Four-screen coordinator and inline QR

## 문제

- 기존 QR 교환은 프로필 시트를 닫은 뒤 별도 `QRExchangeView` 시트를 여는 흐름이어서, 내 QR 표시와 친구 QR 스캔이 한 화면에 섞여 있었습니다.
- 유동적 UX의 화면 계약(지도/프로필, 장소 상세, 프로필 편집, QR 스캐너)과 inline QR 요구사항을 명시적으로 나타내는 coordinator가 없었습니다.

## 원인

- `RootView`가 `isQRExchangePresented`와 `pendingQRDraft`로 QR 교환 시트를 직접 제어했고, `ProfileSheetRouteModel`이 QR 전환 큐까지 소유했습니다.
- QR 생성 표시와 스캐너 상태가 모두 `QRExchangeView` 안에 있어 profile 내부 표시와 scanner 전용 모달로 재사용할 수 없었습니다.

## RED

- `AppExperienceCoordinatorTests`를 ApplePieTests target에 먼저 등록하고 실행했습니다.
- 예상대로 `AppExperienceCoordinator` 및 `AppScreen`이 없어 컴파일이 실패했습니다 (`cannot find 'AppExperienceCoordinator' in scope`).

## GREEN

- `@MainActor @Observable AppExperienceCoordinator`를 추가했습니다. inline QR는 다섯 번째 화면이 아니라 `isInlineQRPresented` 상태이고, QR 스캐너만 `.qrScanner` 화면으로 전환됩니다.
- `RootView`는 기존 QR 교환 sheet와 pending draft를 제거하고, coordinator의 `.qrScanner` 상태 하나에만 `QRScannerSheet`를 바인딩합니다.
- `ProfileInlineQRView`가 로컬 `QRCardPayload`로 QR를 렌더링하고 스캐너 진입을 제공합니다.
- `QRScannerSheet`는 기존 `QRExchangeViewModel.handleScannedValue` 경로(실제 API는 `handleScanResult(_:)`)와 저장 콜백을 이용해 중복/오래된 payload 보호 및 `RootViewPersistence.saveScannedFriendCardForQRExchange` 계약을 유지합니다.
- 프로필 편집 및 map detent는 coordinator에 각각 profile editor / browse mode 상태를 반영합니다.
- 기존 route-model 테스트 두 개는 삭제된 QR sheet 큐 API를 검증하던 내용이라, 계획 의도에 맞게 inline QR가 profile sheet를 닫지 않는 회귀 테스트로 최소 변경했습니다.

## 변경 파일

- `ApplePie/App/AppExperienceCoordinator.swift` (신규)
- `ApplePie/App/RootView.swift`
- `ApplePie/Features/Profile/ProfileInlineQRView.swift` (신규)
- `ApplePie/Features/Profile/ProfileSheetRouteModel.swift`
- `ApplePie/Features/Profile/ProfileSheetView.swift`
- `ApplePie/Features/QRExchange/QRScannerSheet.swift` (신규)
- `ApplePie/Features/QRExchange/QRExchangeView.swift`
- `ApplePieTests/AppExperienceCoordinatorTests.swift` (신규)
- `ApplePieTests/ApplePieTests.swift`
- `ApplePieTests/FeatureModelTests.swift`
- `ApplePieTests/QRExchangeTests.swift`
- `ApplePie.xcodeproj/project.pbxproj` (새 source/test files만 target 등록, signing 설정 변경 없음)

## 검증

- RED: 지정 coordinator focused test 명령에서 의도한 missing-type 컴파일 실패를 확인했습니다.
- GREEN: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/AppExperienceCoordinatorTests -only-testing:ApplePieTests/FeatureModelTests -only-testing:ApplePieTests/QRExchangeTests`
- GREEN 결과: 74 tests, 0 failures.
- Build: `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'` 성공.
- `git diff --check` 성공.

## 남은 우려

- iOS Simulator의 카메라/`DataScannerViewController` 실스캔은 하드웨어 권한 및 런타임 가용성에 의존하므로, 실제 기기에서 권한 거부·재허용 및 실제 QR 스캔을 한 번 확인하는 것이 좋습니다.
- 기존 `QRExchangeView` 타입은 QR codec/view-model API 호환성을 위해 소스에 남아 있지만 RootView 경로에서는 더 이상 표시하지 않습니다.

## PPT 캡처 후보

- 프로필 compact 화면에서 `QR 카드`를 눌러 profile 안에 QR와 `친구 QR 스캔` 버튼이 표시된 장면.
- map-focused action bar의 QR 아이콘에서 inline QR를 여는 장면.
- QR scanner sheet에서 친구 카드 미리보기와 `친구로 추가` 직전 장면.
- 스캔 완료 후 profile friend row가 갱신된 expanded profile 장면.

## Fix round 1

### RED

- `AppExperienceCoordinatorTests`에 profile sheet dismissal 뒤 scanner를 여는 통합 전환 및 place-detail screen 전환 회귀 테스트를 추가했습니다.
- `FeatureModelTests`에 map-focused QR가 compact profile로 돌아오는 테스트를, `QRExchangeTests`에 profile payload 교체 시 inline QR state가 새 payload를 쓰는 테스트를 추가했습니다.
- focused test 실행은 새 `ProfileSheetRouteModel` scanner queue API, place coordinator API, `ProfileInlineQRState`가 없어 의도한 컴파일 실패를 냈습니다.

### GREEN

- scanner 요청은 `ProfileSheetRouteModel.beginQRScanner()`가 profile sheet를 먼저 닫고 queue합니다. RootView는 해당 sheet의 `onDismiss`에서만 `coordinator.presentQRScanner()`를 호출하고, scanner sheet의 `onDismiss`에서 compact profile을 복원합니다.
- map-focused QR action은 route를 compact으로 바꾼 뒤 `presentInlineQR()`를 호출하므로 inline QR가 렌더 가능한 profile content 안에 나타납니다.
- map pin 선택은 `coordinator.presentPlaceDetail(place.id)`를 호출하고 place detail sheet dismiss는 `dismissPlaceDetail()`로 `.mapProfile`에 복귀합니다.
- `ProfileInlineQRState`가 새 `QRCardPayload`마다 새로운 `QRExchangeViewModel`을 만들고 View의 `onChange`가 즉시 QR를 재생성합니다.

### 검증

- focused: `AppExperienceCoordinatorTests`, `FeatureModelTests`, `QRExchangeTests` 78 tests, 0 failures.
- Simulator build: iPhone 17 Pro destination으로 `xcodebuild build` 성공.
- `QRCardCodec`, QR save callback, SwiftData persistence 및 CoreLocation 호출부는 변경하지 않았습니다.
