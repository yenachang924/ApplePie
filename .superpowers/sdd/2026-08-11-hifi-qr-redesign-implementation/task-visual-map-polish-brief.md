# Task: Keynote 기준 지도·핀 1차 시각 보정

## 목표
- `8.3.key`의 `slide-3-11284.jpeg`, `slide-6-11209.jpeg`를 기준으로 지도와 5개 핀을 최대한 유사하게 정렬한다.
- 프로필, QR, 저장소, GPS 권한 흐름은 수정하지 않는다.

## 범위
- `PohangDistrictLayout.swift`: 18개 누끼 frame만 조정 가능.
- `PohangPlaceCatalog.swift`: 5개 `normalizedPoint`만 조정 가능.
- `PohangMapPinView.swift`: 분홍색 핀의 크기·gradient·흰 테두리·그림자만 조정 가능.
- 필요한 MapFeature 테스트만 추가한다.

## 제약
- Keynote 원본: `/Users/appledeveloperacademy/Library/Mobile Documents/com~apple~Keynote/Documents/8.3.key`
- 기존 18개 투명 PNG와 방문 opacity 연결을 유지한다.
- iOS 26, offline, Reduce Motion, 44pt hit target을 유지한다.
- 새 프레임워크·네트워크·에셋 생성 금지.
- 사용자 수정값은 위 두 config 파일에 집중한다.

## 완료 조건
- 5개 핀이 각 매핑된 segment frame 내부에 위치한다.
- 18개 segment frame이 normalized canvas 내부에 있다.
- focused MapFeatureTests와 Simulator build가 성공한다.
- 변경을 하나의 커밋으로 만들고 self-review한다.
