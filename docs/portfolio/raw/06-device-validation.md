# Day 6 — App Build on Device 검증 기록

## 자동 검증

- 대상: `장예나의 iPhone` (`00008110-0000788621FA401E`)
- Device signing build: exit 0 (`2026-08-12`)
- 실행 명령: `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'id=00008110-0000788621FA401E' -derivedDataPath /tmp/ApplePieTask8DeviceBuild`
- Device focused tests: `ApplePieTests`, `FeatureModelTests`, `MapFeatureTests`, `QRExchangeTests` — 98 tests, 0 failures, exit 0
- 실행 명령: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'id=00008110-0000788621FA401E' -only-testing:ApplePieTests/ApplePieTests -only-testing:ApplePieTests/FeatureModelTests -only-testing:ApplePieTests/MapFeatureTests -only-testing:ApplePieTests/QRExchangeTests -derivedDataPath /tmp/ApplePieTask8DeviceTests`
- 위 결과는 실제 기기에 test runner를 설치해 실행한 자동 XCTest 증적이며, 사람의 화면 조작·센서·카메라 결과는 포함하지 않는다.

## 트러블슈팅

직접 기기 제어가 잠금·서비스 상태에 영향을 받을 수 있으므로, build/test 명령 결과와 수동 조작 결과를 같은 증거로 취급하지 않았다. 이번 기록에서는 Xcode build/test가 exit 0으로 종료된 사실만 자동 검증으로 채택했다.

## 실기기 수동 체크리스트

- [ ] 최초 위치 권한을 허용하고 GPS 상태 capsule이 변경되는가?
- [ ] 핀 선택 후 100m 밖에서는 인증이 거절되는가?
- [ ] 테스트 장소 위치에서 인증하면 해당 행정구역 한 조각만 짙어지는가?
- [ ] reward overlay와 햅틱이 한 번 나타나는가?
- [ ] compact profile sheet를 위로 끌면 친구 카드 목록이 나타나는가?
- [ ] 캐릭터·배경색·대표 sticker를 바꾸고 확인하면 재실행 후 유지되는가?
- [ ] QR을 생성하고 두 번째 iPhone에서 스캔하면 친구 카드가 저장되는가?
- [ ] 비행기 모드에서도 지도·프로필·QR 핵심 흐름이 동작하는가?

## 현재 판정

App Build on Device와 focused test 배포는 확인했다. GPS 정확도, 햅틱, 카메라 QR 교환, profile sheet 드래그, 영속성은 실제 조작 증거가 필요하므로 아직 완료로 표시하지 않는다.
