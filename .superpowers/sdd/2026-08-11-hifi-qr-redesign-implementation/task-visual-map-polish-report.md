# 지도·핀 1차 시각 보정 보고서

작성일: 2026-08-12
브랜치: `map-pin-polish`

## 변경

- Keynote `slide-3-11284.jpeg`, `slide-6-11209.jpeg`의 지도 실루엣·핀 배치를 기준으로 5개 `normalizedPoint`를 조정했다.
- 호미곶, 죽도시장, 포항운하 핀이 각각 `district-15`, `district-13`, `district-20` frame 안에 들어오도록 보정했다.
- 핀 본체를 흰 테두리 32pt / 분홍 원 26pt로 축소하고, 전체 View는 44pt frame을 유지해 hit target을 보존했다. gradient는 유지하고 shadow를 0.18 opacity, radius 3, y 2로 완화했다.
- 프로필·QR·저장소·GPS 흐름과 18개 asset/frame은 변경하지 않았다.

## TDD / 검증

- RED: `testEveryCatalogPinSitsInsideItsMappedDistrictFrame`를 먼저 추가했다. 초기 좌표상 3개 핀이 frame 밖이라는 요구를 고정했다.
- GREEN: 좌표·핀 스타일을 최소 수정했다.
- focused `MapFeatureTests`: **18 tests, 0 failures** (`** TEST SUCCEEDED **`)
- Simulator build: **`** BUILD SUCCEEDED **`** (iPhone 17 Pro destination, iOS 26.5 SDK)
- `git diff --check`: 통과

## Self-review / 우려

- 실제 Keynote와 앱의 동일 해상도 스크린샷 pixel diff는 수행하지 못했다. 현재 보정은 원본 슬라이드의 상대 위치와 mapped frame containment을 기준으로 한다.
- 핀의 시각 본체는 축소했지만 Button 영역은 44pt로 유지했다.
