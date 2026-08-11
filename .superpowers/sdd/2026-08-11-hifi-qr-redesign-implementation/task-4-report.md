# Task 4 오프라인 QR 교환 구현 보고서

작성일: 2026-08-11
브랜치: `feature/hifi-qr`

## 구현 요약

- `QRCardPayload`와 `QRCardCodec`을 추가해 `applepie-card-v1:` prefix + Base64URL 기반 오프라인 QR payload를 구현했습니다.
- payload는 schema version, UUID, 닉네임/소개 길이, 아바타 emoji, HEX 색상, 보상 ID allow-list를 검증합니다.
- `QRCodeImageGenerator`에서 CoreImage `qrCodeGenerator`와 correction level `M`을 사용해 QR 이미지를 생성합니다.
- `QRScannerView`는 VisionKit `DataScannerViewController`를 QR 전용으로 감싸고 unsupported / unavailable / permission denied / invalid payload 상태를 분리합니다.
- `QRExchangeView`는 `내 QR` / `친구 QR 스캔` 모드, 스캔 후 미리보기, `친구로 추가` 명시 저장, 저장 성공 후 체크 메시지 흐름을 제공합니다.

## RED → GREEN 기록

### 초기 RED

먼저 `ApplePieTests/QRExchangeTests.swift`를 추가하고 아래 요구를 테스트로 고정했습니다.

- payload round-trip encode/decode
- foreign prefix 거부
- invalid color 거부
- unknown reward ID 거부
- unsupported avatar emoji 거부
- 스캔 직후 자동 저장되지 않고 explicit confirm이 필요함
- save callback이 반환된 뒤에만 성공 상태가 켜짐

첫 focused test 실행에서는 아래 이유로 실패했습니다.

- `QRCardPayload` 타입 없음
- `QRCardCodec` 없음
- `QRExchangeViewModel` 없음

즉, 기대한 “QR 타입 부재” RED를 확인했습니다.

### 초기 GREEN

- `QRCardPayload`를 `Codable`, `Equatable`, `Sendable` struct로 추가
- `QRCardCodec.encode/decode/validate` 구현
- Base64URL 변환 helper 구현
- reward allow-list를 `PohangPlaceCatalog` 기반으로 검증
- avatar emoji allow-list를 `ProfilePresets.avatarEmojis` 기반으로 검증
- `QRExchangeViewModel`에서 스캔 결과 보관과 explicit save 흐름 구현

focused QR test 재실행 결과 7개 테스트가 모두 통과했습니다.

### Round 1 GREEN

기능 요구를 채우기 위해 아래 UI/플랫폼 파일을 추가했습니다.

- `QRCodeImageGenerator`
- `QRScannerView`
- `QRExchangeView`

구현 포인트는 다음과 같습니다.

- QR 이미지는 correction level `M`, nearest-neighbor scale, white quiet zone 배경을 사용합니다.
- 스캐너는 QR 코드만 인식하고 첫 valid ApplePie payload에서 scanning을 멈춥니다.
- invalid QR는 저장하지 않고 오류 메시지만 반환합니다.
- 권한 거부와 unsupported/unavailable 상태는 각각 별도 메시지로 처리합니다.
- 저장 성공 check message는 `onSaveFriendCard` callback이 성공적으로 반환된 뒤에만 노출됩니다.

## 검증 규칙

현재 구현의 validation rule은 아래와 같습니다.

- prefix: `applepie-card-v1:`
- schema version: `1`만 허용
- 최대 길이: encoded 문자열 전체가 2048 bytes 이하
- nickname: trim 후 비어 있지 않고 30자 이하
- introduction: 120자 이하
- avatar emoji: `ProfilePresets.avatarEmojis` allow-list만 허용
- background color: `#[0-9A-Fa-f]{6}`
- earned reward IDs: `PohangPlaceCatalog.places.map(\\.rewardEmojiID)` allow-list만 허용
- duplicate reward ID: 허용하지 않음
- payload에는 GPS 좌표와 visit history가 없음

## 검증

### Focused QR tests

명령:

`xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/QRExchangeTests -derivedDataPath /tmp/ApplePieQRGreenTests`

결과:

- 7 tests executed
- 0 failures
- `** TEST SUCCEEDED **`

### Simulator build

명령:

`xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieQRBuild`

결과:

- `** BUILD SUCCEEDED **`

## 수정 파일

- `ApplePie/Features/QRExchange/QRCardPayload.swift`
- `ApplePie/Features/QRExchange/QRCardCodec.swift`
- `ApplePie/Features/QRExchange/QRCodeImageGenerator.swift`
- `ApplePie/Features/QRExchange/QRScannerView.swift`
- `ApplePie/Features/QRExchange/QRExchangeView.swift`
- `ApplePieTests/QRExchangeTests.swift`
- `ApplePie.xcodeproj/project.pbxproj`
- `.superpowers/sdd/2026-08-11-hifi-qr-redesign-implementation/task-4-report.md`

## Learner가 바로 수정할 위치

- QR 교환 copy / success message / 버튼 문구:
  `ApplePie/Features/QRExchange/QRExchangeView.swift`
- payload schema와 validation 한도:
  `ApplePie/Features/QRExchange/QRCardCodec.swift`
- QR 이미지 크기와 quiet zone:
  `ApplePie/Features/QRExchange/QRCodeImageGenerator.swift`

## 셀프 리뷰

- Task 4 범위 밖인 `RootView`, shared model, persistence model, `Info.plist`는 수정하지 않았습니다.
- QR payload에는 profile identity만 넣고 GPS 좌표나 방문 이력은 포함하지 않았습니다.
- Scanner는 네트워크나 MultipeerConnectivity 없이 동작하도록 분리했습니다.
- invalid QR를 스캔해도 저장 callback은 호출되지 않습니다.
- Simulator에서는 VisionKit compile/build까지만 검증했고, 실제 camera scan 성공은 device checklist로 남깁니다.

## Device-only 확인 필요 항목

- 실제 iPhone에서 `DataScannerViewController` 지원 여부와 카메라 프리뷰 정상 표시
- 카메라 권한 최초 요청 / 거부 / 재허용 흐름
- 다른 기기의 ApplePie QR를 실제로 스캔했을 때 첫 valid payload에서 scanning 정지
- invalid QR 또는 일반 웹 URL QR 스캔 시 오류 메시지 노출 후 미저장 유지
- 두 기기 모두 Airplane Mode + Wi-Fi/Bluetooth off 상태에서 상호 교환 가능 여부
- 저장 후 앱 재실행 시 friend card persistence는 Task 5 통합 이후 실기기 재검증 필요

---

## Round 1 수정 보고

### 리뷰 지적의 root cause

- Base64URL decode가 “복원 가능”만 검사하고 canonical form 자체는 검사하지 않아 `=` padding이나 비정규 입력 alias를 막지 못했습니다.
- `updatedAt`은 단순 decode 대상이기만 했고, 지원 가능한 하한/미래 허용 범위가 정의되지 않아 merge 기준으로 쓰기 어려웠습니다.
- camera denied 화면에 설정 이동 action이 없어 사용자가 권한 복구 경로를 바로 밟을 수 없었습니다.
- quiet zone이 고정 point padding이라 QR module 기준 4-module 보장을 하지 못했습니다.
- save throw, duplicate reward, schema/version, 2048 boundary, scanner state 경계 테스트가 부족했습니다.

### Round 1 GREEN

- `QRCardValidationPolicy`를 추가해 deterministic한 `updatedAt` 정책을 중앙화했습니다.
  - 하한: `2020-01-01T00:00:00Z`
  - 미래 허용치: reference date 기준 30일
- `QRCardCodec.decode(_:referenceDate:)` / `validate(_:referenceDate:)`를 추가했습니다.
- decode 전 `[A-Za-z0-9_-]+`만 허용하고 `+`, `/`, `=`는 즉시 거부합니다.
- decode 후 다시 Base64URL로 re-encode해 원문과 완전 일치하는지 비교하여 canonical encoding만 허용합니다.
- `shouldAcceptIncomingUpdate(_:replacingExistingUpdatedAt:referenceDate:)`를 추가해 통합 시 merge 보호 기준을 재사용 가능하게 만들었습니다.
- `QRCodeImageGenerator`는 CI output extent의 module count를 기준으로 quiet zone 4 modules를 먼저 추가한 뒤 nearest-neighbor scaling 하도록 변경했습니다.
- `QRScannerScreenState`를 분리하고 denied / unavailable / unsupported 상태를 pure state로 테스트할 수 있게 했습니다.
- denied 화면에는 SwiftUI `openURL` 기반 `설정 열기` 버튼과 `취소` 버튼을 추가했습니다.
- save callback throw 시 success가 켜지지 않는 테스트를 추가하고 유지했습니다.

### Round 1 검증

Focused QR tests:

`xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/QRExchangeTests -derivedDataPath /tmp/ApplePieQRRound1Green`

결과:

- 22 tests executed
- 0 failures
- `** TEST SUCCEEDED **`

Simulator build:

`xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieQRRound1Build`

결과:

- `** BUILD SUCCEEDED **`

### Round 1 셀프 리뷰

- canonical Base64URL 검사는 decode 전 문자 집합과 decode 후 re-encode equality를 둘 다 사용해 우회 입력을 막습니다.
- `updatedAt` 정책은 reference date 주입형이라 테스트와 오프라인 판정이 모두 deterministic합니다.
- Settings 이동은 `UIApplication.shared` 직접 호출 대신 `openURL` environment를 사용합니다.
- quiet zone은 더 이상 point padding이 아니라 module 기반 4칸 보장입니다.
- Task 4 범위를 넘는 Root/Profile/Persistence/Info 변경은 하지 않았습니다.

---

## Round 2 수정 보고

### 리뷰 지적의 root cause

- `QRExchangeView`가 scanner의 `onCancel`을 연결하지 않아 denied / unavailable / unsupported fallback에서 취소 버튼이 no-op이었습니다.
- `DataScannerViewController.startScanning()` 실패는 error result만 올리고, 화면 상태는 여전히 `.ready`에 머물러 fallback UI가 보이지 않았습니다.
- 2048 boundary 테스트는 “유효한 ApplePie payload 한계”가 아니라 임의 문자열 guard 순서만 확인하고 있어 정책 설명이 부정확했습니다.

### Round 2 GREEN

- `QRExchangeViewModel`이 `scannerScreenState`를 직접 소유하도록 바꿔 scanner lifecycle의 단일 source of truth를 만들었습니다.
- `QRExchangeView`는 `QRScannerView(screenState:onResult:onCancel:)`로 상태 binding과 실제 취소 callback을 전달합니다.
- scanner 취소 시 `cancelScanner()`가 실행되어 scanner 상태를 초기화하고 모드를 `내 QR`로 되돌립니다.
- `QRScannerView`의 내부 `@State`를 제거하고 상위 binding 상태만 사용하도록 정리했습니다.
- VisionKit runtime 시작 실패와 unsupported / unavailable 분기는 하위 camera layer에서 상위 `screenState`를 갱신하게 바꿨고, 그 결과 parent fallback UI가 바로 렌더링됩니다.
- boundary 테스트는 “정확히 2048인 임의 문자열” 대신, 현재 필드 한도 내에서 구성 가능한 가장 큰 유효 payload가 `<= 2048 bytes`로 encode됨을 검증하도록 교체했습니다.

### Round 2 검증

RED:

`xcodebuild test -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/hifi-qr/ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/QRExchangeTests -derivedDataPath /tmp/ApplePieQRRound2Red`

결과:

- build failed as expected
- missing members:
  - `handleScannerScreenState`
  - `cancelScanner`
  - `scannerScreenState`

Focused GREEN:

`xcodebuild test -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/hifi-qr/ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/QRExchangeTests -derivedDataPath /tmp/ApplePieQRRound2Green`

결과:

- 24 tests executed
- 0 failures
- `** TEST SUCCEEDED **`

Simulator build:

`xcodebuild build -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/hifi-qr/ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/ApplePieQRRound2Build`

결과:

- `** BUILD SUCCEEDED **`

### Round 2 셀프 리뷰

- scanner fallback 상태는 이제 parent와 child가 따로 들고 있지 않고, 상위 view model state 하나만 갱신합니다.
- cancel 동작은 실제 UI dismiss 대신 현재 구조에서 scanner presentation 역할인 segmented mode 전환을 닫는 방식으로 결정적으로 연결했습니다.
- runtime failure는 단순 에러 배너만 띄우는 대신 fallback view 렌더링으로 이어지도록 고쳤습니다.
- boundary 테스트 명세는 “정확히 2048인 유효 payload 보장”이 아니라 “현재 허용 가능한 최대 유효 payload가 한도 이하이며, 2049는 preflight reject”라는 실제 정책에 맞춰 정리했습니다.
## Fix Round 3 — 테스트 주장 범위 정정

- `testLargestSupportedPayloadStillEncodesWithinByteLimit`를 `testRepresentativeLongPayloadStillEncodesWithinByteLimit`로 바꿔, 단일 표본이 전체 최댓값을 증명한다는 과장된 표현을 제거했다.
- byte-heavy Unicode payload가 2,048-byte 제한을 넘으면 `.encodedPayloadTooLarge`로 거부되는 테스트를 추가했다.
- Focused QR tests: 25개, 실패 0, `TEST SUCCEEDED`.
- iPhone 17 Pro Simulator build: 성공. 기존 `PeerExchangeService` Sendable warning은 Task 4 범위 밖이며 Task 5에서 제거 대상이다.
