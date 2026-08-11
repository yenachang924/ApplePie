# Task 8 Report — 접근성·전체 회귀·실기기 E2E 기록

## 변경

- `ApplePieTests/ApplePieTests.swift`: 반경 내부이면서 표시값이 100m인 GPS 방문 허용 회귀를 추가했다.
- `docs/portfolio/raw/06-device-validation.md`: 2026-08-12 실제 iPhone 13 Pro build/focused XCTest 증적과 수동 미검증 범위를 갱신했다.
- `docs/portfolio/raw/07-full-visual-redesign.md`: 전체 통합 자동 증적, 권한·서명 확인, 수동 체크리스트를 작성했다.
- Production feature source는 변경하지 않았다.

## 검증

- Simulator iPhone 17 Pro: 전체 XCTest 109 tests, 0 failures, exit 0.
- Simulator iPhone 17 Pro: app build exit 0; launch screenshot `/tmp/ApplePieTask8-simulator-launch.png`.
- Device iPhone 13 Pro: signed build exit 0.
- Device iPhone 13 Pro: focused XCTest 98 tests, 0 failures, exit 0.
- 전체 diff의 공백 검사와 Task 8 diff scope 검토를 통과했다.

## 발견 사항

- 초기 100m fixture (`latitude 36.00090`)는 실제 약 100.1m라 반경 밖이면서 반올림 표시만 100m였다. evaluator는 원시 거리 `<= 100`으로 올바르게 판정한다. 반경 안의 `36.000899` fixture로 바꿔 표시 100m/eligible 계약을 검증했다.
- GPS 현장 정확도, 햅틱, 실제 카메라 QR, profile gesture·영속성, 오프라인 동작은 수동 증거가 없어 미검증으로 남겼다.
