# Guided Cinematic Map Design

## Goal

자유 지도 조작에서 발생한 튕김과 sheet 충돌을 제거하고, 포항 장소를 정해진 아름다운 구도에서 선택하는 안정적인 경험으로 전환한다.

## Approved Experience

- 첫 화면은 포항 전체 행정구역과 모든 장소 pin이 보이는 고정 fit 구도로 시작한다. 포항 silhouette의 중심은 화면 전체가 아니라 **104pt profile bar 위의 지도 가시 영역 중앙**에 놓아 위·아래 여백을 균형 있게 만든다. 현재보다 지도를 세로 방향으로 아래로 내린다.
- 사용자의 drag, pinch, double-tap 지도 gesture는 제거한다.
- 포항 지도 위치는 실행 중 고정한다. pin 선택, sheet 전환, profile 전환 때문에 지도 중심이나 scale을 다시 계산하지 않는다.
- pin을 선택하면 지도는 움직이지 않고 선택 pin만 0.30~0.38초 동안 짧게 커졌다 안정된다. 이 피드백이 끝난 뒤 large 장소 상세 sheet를 표시한다.
- Reduce Motion에서는 pin scale animation을 사용하지 않고 opacity로 선택 상태만 표현한다.
- 장소 정보의 중심 콘텐츠는 large sheet의 세로·가로 중앙 축에 배치하되, 긴 설명 문장은 읽기 위해 leading 정렬을 유지한다.
- 방문 누적은 행정구역 Liquid Glass 농도로 표현한다. 방문 횟수 badge나 추가 pin 장식은 만들지 않는다.

## Animated Background

- 기존 `PohangContextBackdrop`의 한반도 polygon, 해안선, 기하학 선을 렌더 트리에서 제거한다.
- 포항 행정구역 silhouette와 18개 방문 농도 mask는 유지한다. 외곽 지역만 제거하는 것이며 포항 asset을 제거하지 않는다.
- 포항 지도 뒤에는 청록–시안–파랑 계열 `3×3 MeshGradient`를 사용한다.
- 9개 mesh point 중 내부 5개만 작은 범위에서 천천히 움직여 Apple의 동적 배경화면처럼 일렁이는 인상을 만든다. 가장자리 점은 고정해 화면 경계가 들뜨지 않게 한다.
- `TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: ...))`로 최대 15fps만 갱신한다. 별도 blur, Canvas shader, Metal pipeline은 추가하지 않는다.
- Reduce Motion 또는 화면 비활성 상태에서는 timeline을 pause하고 초기 정적 gradient를 표시한다.
- animated background는 장식이며 hit testing과 accessibility tree에서 제외한다.
- 포항 silhouette에는 실제 iOS 26 `glassEffect`를 한 번만 적용한다. 방문 농도 mask와 지도 윤곽선을 중복된 사각 Glass surface로 감싸지 않는다.

## Pin Asset

- 사용자가 제공한 투명 PNG pin을 원본 비율 그대로 Asset Catalog에 등록해 사용한다. 현재 48pt 원형보다 조금 작은 42pt 기준으로 표시하고 44pt 이상의 별도 hit target을 유지한다.
- SF Symbol `mappin`, 별도 SwiftUI stem, ring/badge 조합은 제거한다.
- pin은 비선택/선택 모두 같은 PNG이며 선택 상태는 scale 또는 opacity만 달라진다.
- 이미지의 흰 외곽선과 아래 작은 점은 PNG 원본에 포함된 모습 그대로 유지한다.
- pin hit target은 시각 크기와 별도로 최소 44×44pt를 보장한다.

## Profile Sheet

- 104pt 최소 상태는 `아바타 + Pola + GPS + QR`을 한 행에 표시한다. 아바타 오른쪽에 이름을 배치한다.
- `Pola`는 `state.savedDraft.name`을 실제 `Text`로 렌더링하므로 학습자가 프로필을 수정하면 즉시 바뀐다.
- `ProfileSheetView` root에 현재 남아 있는 `.background(.white.opacity(0.18), in: Rectangle())`, `.glassEffect(in: Rectangle())`, `.presentationBackground(.clear)` 세 modifier를 실제 production code에서 제거한다.
- 시스템 sheet가 제공하는 하나의 연속 surface를 사용해 하단의 투명 직사각형, 내부 구분선, 이중 Glass 경계를 없앤다.
- 최소 profile sheet는 화면 밖으로 추방되거나 완전히 사라지지 않는다.
- 장소 상세 `X`는 항상 104pt profile sheet로 복귀한다.
- 확장 상태의 친구 카드는 `Color.white` 고정 배경을 사용하지 않는다. system material 또는 iOS 26 Glass와 semantic `primary`/`secondary` 색을 사용해 Light/Dark Mode에서 같은 위계를 유지한다.
- 확장 profile root와 하단 safe area는 동일한 시스템 sheet surface로 이어진다. 별도 footer, 흰 사각 카드, 하단 반투명 띠를 추가하지 않는다.
- profile 확장·축소, inline QR 표시, 친구 카드 삽입은 각각 짧은 유한 transition을 사용한다. Reduce Motion에서는 opacity 전환만 사용한다.

## State Flow

```text
launch fixed fit
  → pin tap
  → selecting(placeID)
  → finite pin-selection animation
  → large place detail
  → GPS verification / reward
  → detail close or reward completion
  → 104pt profile bar
```

pin feedback와 sheet presentation은 같은 순간에 시작하지 않는다. pin feedback completion 이후 장소 sheet를 열어 두 transition이 겹치지 않게 한다. 지도 transform은 이 흐름에서 변경되지 않는다.

## Constraints

- iOS 26+, SwiftUI, offline runtime.
- CoreLocation, SwiftData, QR 저장 및 4-screen 계약은 변경하지 않는다.
- 네트워크 API를 추가하지 않는다.
- 장소 좌표와 방문 판정 반경 100m는 유지한다.
- 화면을 다시 표시해도 이미 선택한 사용자 상태를 불필요하게 재설정하지 않는다.
- 배경 animation은 지도·sheet animation과 독립적이어야 하며 map state를 변경하지 않는다.
- 모든 motion은 상태 변화를 설명하는 유한 transition이어야 한다. 탐색·진행 상태가 아닌 무한 pulse, bounce, 자동 지도 이동은 사용하지 않는다.

## Place Coordinates

- GPS 인증용 `coordinate`는 공식 기관 주소와 공공데이터/지도 좌표를 교차검증한 WGS84 값을 사용한다.
- `normalizedPoint`는 공식 주소 및 교차검증 좌표를 기준으로 포항 누끼 위에서 한 번 보정한 offline display coordinate로 저장한다. GPS 판정은 이 표시 좌표가 아니라 WGS84 `coordinate`만 사용한다.
- 포항 누끼가 실제 지도 투영이 아닌 디자인 asset이므로 자동 bounding-box 투영을 정확한 위치라고 포장하지 않는다. 각 pin이 올바른 행정구역 mask 안에 들어가는지 육안과 test로 함께 검증한다.
- 내연산 12폭포는 여러 폭포가 이어진 선형 관광지이므로 공식 포항 관광 페이지에 명시된 진입 주소를 GPS 인증 기준점으로 사용한다. 특정 폭포 개별 인증으로 오해하지 않도록 detail 설명에 `12폭포 탐방 진입점 기준`을 표시한다.
- 출처와 검증일은 runtime UI가 아니라 `PohangPlaceCatalog` 인접 주석 및 개발 기록에 남긴다. 앱 실행 중 네트워크를 사용하지 않는다.

## Verification

- pin renderer가 PNG Asset 한 개만 사용하고 badge/ring을 사용하지 않는지 unit test.
- 첫 화면 fixed fit과 gesture 비활성 정책 test.
- compact 첫 화면에서 포항 silhouette의 vertical center가 profile bar 위 visible rect center와 일치하는지 test.
- pin tap 전후 map transform이 동일한지 test.
- pin feedback completion 전에는 place detail이 열리지 않고 completion 뒤 한 번만 열리는 state test.
- 104pt bar에 실제 nickname `Text`·GPS·QR가 존재하고 system sheet surface만 사용하는지 configuration 및 Simulator screenshot으로 검증한다.
- screenshot에서 profile sheet 내부에 별도 직사각형의 네 변 또는 수평 seam이 보이면 완료로 처리하지 않는다.
- Reduce Motion에서 transform/scale animation이 없고 opacity만 사용하는지 test.
- Simulator에서 `launch → pin tap → detail → X → 104pt bar → profile expand`를 Light/Dark Mode 화면 캡처로 검증.
- Dark Mode에서 friend card가 순백색 사각형으로 뜨지 않고 profile sheet 하단에 분리된 띠나 seam이 없는지 screenshot으로 검증한다.
- 전체 XCTest, Simulator build, generic arm64 iOS signed build를 다시 실행한다.
- animated background가 15fps 상한, Reduce Motion pause, hit-testing disabled 정책을 따르는지 test.
- 각 장소 좌표가 source-of-truth WGS84 값과 일치하고 projector 결과가 해당 행정구역 mask 안에 드는지 test.

## Out of Scope

- 실제 Apple Maps 타일이나 온라인 지도 도입.
- 사용자가 임의로 포항 밖을 탐색하는 기능.
- 새로운 화면 또는 새로운 저장 모델 추가.
