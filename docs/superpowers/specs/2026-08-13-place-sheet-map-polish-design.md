# Place Sheet and Map Polish Design

## Goal

장소 pin 선택·장소 상세·프로필 최소 sheet·지도 조작이 서로의 상태를 뒤집지 않으며, 레퍼런스와 가까운 Apple Maps 형태로 연결되게 한다.

## Approved Behavior

- 첫 진입은 포항 전체 행정구역과 모든 pin을 보여 주는 fit transform이다.
- 지도 drag·pinch는 사용자 transform만 변경하며 중앙 정렬이나 sheet detent를 자동 변경하지 않는다.
- pin을 누르면 선택 pin이 짧게 pulse한 뒤 비선택 pin보다 큰 상태를 유지한다.
- 장소 상세는 첫 표시부터 large detent로 열리고, 중앙 정렬 제목·category·reward visual·설명·GPS 상태·action을 보여 준다.
- 장소 상세 시트 바닥에 별도의 흰색 사각형·선·fade layer를 추가하지 않는다. 하나의 edge-to-edge glass surface로 보이게 한다.
- 장소 상세 `X`는 프로필 최소 sheet(104pt)로 복귀한다.
- 프로필 sheet의 `X`는 시트를 없애지 않고 104pt 최소 sheet로 보낸다.
- Academy reward는 `graduationcap.fill` 대신 비변형 SF Symbol `apple.logo`를 사용한다.
- 포항 지도의 18개 조각 마스크는 방문 농도를 유지하고, 전체 포항 silhouette 위에 단일 유리 highlight/texture를 올려 하나의 지도로 보이게 한다.
- Reduce Motion에서는 이동·pulse 대신 opacity 변화만 사용한다.

## Constraints

- iOS 26+, SwiftUI, offline runtime.
- 기존 CoreLocation·SwiftData·QR 규칙과 4-screen 제한을 변경하지 않는다.
- Apple logo SF Symbol은 색·path·형태를 custom logo로 변형하지 않는다.

## Verification

- Route/model unit tests: pin selection, detail dismissal, minimum profile sheet, initial large place detent.
- Map tests: fit transform, gesture transform preservation, selected pin scale policy, glass texture configuration.
- Simulator full tests, signed iPhone build, manual sequence capture.
