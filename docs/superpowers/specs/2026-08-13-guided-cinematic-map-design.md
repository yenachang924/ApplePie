# Guided Cinematic Map Design

## Goal

자유 지도 조작에서 발생한 튕김과 sheet 충돌을 제거하고, 포항 장소를 정해진 아름다운 구도에서 선택하는 안정적인 경험으로 전환한다.

## Approved Experience

- 첫 화면은 포항 전체 행정구역과 모든 장소 pin이 보이는 고정 fit 구도로 시작한다. 포항 silhouette의 중심은 화면 전체가 아니라 **104pt profile bar 위의 지도 가시 영역 중앙**에 놓아 위·아래 여백을 균형 있게 만든다. 현재보다 지도를 세로 방향으로 아래로 내린다.
- 사용자의 drag, pinch, double-tap 지도 gesture는 제거한다.
- pin을 선택하면 지도 canvas가 해당 pin을 **현재 profile sheet 위 지도 가시 영역의 가로·세로 중앙**으로 이동시킨다.
- 일반 Motion에서는 0.35~0.45초의 유한한 ease/spring으로 이동하고, 선택 pin은 짧게 확대된 뒤 큰 상태를 유지한다.
- Reduce Motion에서는 지도 위치·pin scale animation을 사용하지 않고 opacity로 선택 상태만 표현한다.
- focus가 끝난 뒤 large 장소 상세 sheet를 표시한다. 장소 정보의 중심 콘텐츠는 중앙 축에 배치하되, 긴 설명 문장은 읽기 위해 leading 정렬을 유지한다.
- 방문 누적은 행정구역 Liquid Glass 농도로 표현한다. 방문 횟수 badge나 추가 pin 장식은 만들지 않는다.

## Pin Asset

- 사용자가 제공한 투명 PNG pin을 원본 비율 그대로 Asset Catalog에 등록해 사용한다. 현재 48pt 원형보다 조금 작은 42pt 기준으로 표시하고 44pt 이상의 별도 hit target을 유지한다.
- SF Symbol `mappin`, 별도 SwiftUI stem, ring/badge 조합은 제거한다.
- pin은 비선택/선택 모두 같은 PNG이며 선택 상태는 scale 또는 opacity만 달라진다.
- 이미지의 흰 외곽선과 아래 작은 점은 PNG 원본에 포함된 모습 그대로 유지한다.
- pin hit target은 시각 크기와 별도로 최소 44×44pt를 보장한다.

## Profile Sheet

- 104pt 최소 상태는 `아바타 + Pola + GPS + QR`을 한 행에 표시한다. 아바타 오른쪽에 이름을 배치한다.
- `Pola`는 `state.savedDraft.displayName`을 실제 `Text`로 렌더링하므로 학습자가 프로필을 수정하면 즉시 바뀐다.
- `ProfileSheetView` root에 현재 남아 있는 `.background(.white.opacity(0.18), in: Rectangle())`, `.glassEffect(in: Rectangle())`, `.presentationBackground(.clear)` 세 modifier를 실제 production code에서 제거한다.
- 시스템 sheet가 제공하는 하나의 연속 surface를 사용해 하단의 투명 직사각형, 내부 구분선, 이중 Glass 경계를 없앤다.
- 최소 profile sheet는 화면 밖으로 추방되거나 완전히 사라지지 않는다.
- 장소 상세 `X`는 항상 104pt profile sheet로 복귀한다.

## State Flow

```text
launch fixed fit
  → pin tap
  → selecting(placeID)
  → finite center-focus animation
  → large place detail
  → GPS verification / reward
  → detail close or reward completion
  → 104pt profile bar
```

지도 focus와 sheet presentation은 같은 순간에 시작하지 않는다. focus completion 이후 장소 sheet를 열어 화면 이동과 modal transition이 서로 transform을 덮어쓰지 않게 한다.

## Constraints

- iOS 26+, SwiftUI, offline runtime.
- CoreLocation, SwiftData, QR 저장 및 4-screen 계약은 변경하지 않는다.
- 네트워크 API를 추가하지 않는다.
- 장소 좌표와 방문 판정 반경 100m는 유지한다.
- 화면을 다시 표시해도 이미 선택한 사용자 상태를 불필요하게 재설정하지 않는다.

## Verification

- pin renderer가 PNG Asset 한 개만 사용하고 badge/ring을 사용하지 않는지 unit test.
- 첫 화면 fixed fit과 gesture 비활성 정책 test.
- pin 선택 target이 현재 sheet 가시 영역 중앙인지 geometry test.
- focus completion 전에는 place detail이 열리지 않고 completion 뒤 한 번만 열리는 state test.
- 104pt bar에 실제 nickname `Text`·GPS·QR가 존재하고 system sheet surface만 사용하는지 configuration 및 Simulator screenshot으로 검증한다.
- screenshot에서 profile sheet 내부에 별도 직사각형의 네 변 또는 수평 seam이 보이면 완료로 처리하지 않는다.
- Reduce Motion에서 transform/scale animation이 없고 opacity만 사용하는지 test.
- Simulator에서 `launch → pin tap → focus → detail → X → 104pt bar`를 화면 캡처로 검증.
- 전체 XCTest, Simulator build, generic arm64 iOS signed build를 다시 실행한다.

## Out of Scope

- 실제 Apple Maps 타일이나 온라인 지도 도입.
- 사용자가 임의로 포항 밖을 탐색하는 기능.
- 새로운 화면 또는 새로운 저장 모델 추가.
