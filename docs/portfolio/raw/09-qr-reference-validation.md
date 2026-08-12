# QR reference rebuild validation

- QR 생성·스캔·검증·저장·실패 상태를 각각 status capsule로 표시하고 VoiceOver에 상태를 함께 전달한다.
- 내 QR은 단일 흰 카드와 충분한 quiet zone으로, 스캔은 권한 실패·미지원 상태를 사실대로 표시하는 Apple-style 흐름으로 정리했다.
- `QRCardCodec`, payload 검증, 중복·stale 저장 거절, SwiftData 저장 callback 경계는 변경하지 않았다.
- focused `QRExchangeTests`와 Simulator build를 실행해 확인했다. 실기기 카메라 스캔은 별도 수동 검증 범위다.
# 2026-08-12 통합 배치 검증 추가

- 지도 이동 범위는 실제 full-screen content size를 기준으로 계산하도록 변경했다.
- 장소 sheet 기본 높이는 320pt, 지도 pin hit/visual 영역은 64pt로 조정했다.
- 프로필 편집은 320pt avatar와 4열 추천 emoji 구조로 조정했다.
- 전체 XCTest: exit 0 (`/tmp/ApplePieBatchFinalTests`)
- iPhone 17 Pro Simulator 전체 build: exit 0 (`/tmp/ApplePieBatchFinalBuild`)
- 최신 변경의 실제 iPhone signed build, GPS 현장 이동, 카메라 QR, 햅틱은 아직 수동 검증 전이다.

## 실제 화면 증거 보정

- 최신 iPhone 13 Pro signed build: exit 0 (`/tmp/ApplePieFinalDeviceBuild`).
- Simulator 최초 캡처에서 portrait fill 때문에 포항 외곽과 왼쪽 pin이 잘리는 현상을 발견했다.
- 초기 지도는 전체 포항이 보이는 aspect-fit으로 되돌리고, 확대 뒤 실제 콘텐츠 경계 안에서 pan하도록 유지했다.
- 장소 sheet 기본 detent는 고정 320pt 대신 화면 높이의 40%로 변경했다.
- 캡처 증거: `/tmp/ApplePie-current-map-delayed.png`.
- GPS 현장 판정·카메라 QR·햅틱은 사람이 실제 기기에서 조작해야 하므로 아직 미검증이다.

## Final reference fidelity pass

- profile sheet를 한 surface로 통합하고 friend section chrome을 제거했다.
- featured reward는 avatar overlay에서 제거하고 badge/collection에서만 표시한다.
- avatar editor는 mode pill 없이 하나의 연속 ScrollView로 변경했다.
- pin은 분홍 원형+짧은 stem, 방문 횟수 ring/count, finite lift/wiggle을 사용한다.
- `/tmp/ApplePie-final-fidelity-delayed.png`의 첫 캡처에서 pin silhouette 회귀를 발견했고 즉시 보정했다.
- offline GPS/SwiftData/QR payload 경계는 변경하지 않았다.
