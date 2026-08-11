# Task: Profile compact sheet 픽셀 보정

## 근거
- 현재 캡처: `/tmp/applepie-profile-baseline.png`
- Keynote: `/Users/appledeveloperacademy/Library/Mobile Documents/com~apple~Keynote/Documents/8.3.key`
- 기준 slide: `Data/slide-3-11284.jpeg`, `Data/slide-6-11209.jpeg`

## 목표
- compact sheet 자체가 프로필 카드처럼 보이게 하며 현재의 이중 rounded surface와 하단 빈 공간을 줄인다.
- 위로 drag하면 기존 expanded 친구 카드 목록이 유지된다.

## 범위
- `ProfileSheetView.swift`, 필요 시 Profile UI test만 수정.

## 요구사항
- compact detent는 avatar 76pt, 이름, 소개, reward row, 편집/QR 44pt 버튼을 자르지 않는다.
- 내부 `compactHeader`의 중복 surface를 제거하거나 expanded에만 적용한다.
- 좌우 padding과 vertical spacing은 Keynote와 유사하게 조정한다.
- expanded transition, 편집, QR callback, SwiftData 흐름은 그대로 유지한다.
- iOS 26 Liquid Glass와 Reduce Motion 유지.

## 금지
- Map, QR, model, repository, RootView, 새 framework/asset 변경 금지.

## 완료
- Profile focused tests와 Simulator build 성공.
- baseline 대비 compact screenshot에서 이중 surface/과도한 blank 감소.
- self-review 및 구현 커밋.
