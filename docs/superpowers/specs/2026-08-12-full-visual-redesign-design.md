# ApplePie Full Visual Redesign Design

## 1. 목표

최근 제공된 4장의 Hi-Fi 레퍼런스를 ApplePie의 최종 시각 기준으로 삼는다. 기존 `@Observable` FeatureModel, SwiftData repository, GPS 방문 판정, reward 저장, QR 친구 추가 기능 계약은 유지하고 SwiftUI 화면 계층만 전면 재구성한다.

## 2. 변경하지 않는 기능 계약

- 핵심 기능은 비행기 모드에서도 동작한다.
- GPS는 `CoreLocation`의 기기 위치와 로컬 장소 좌표만 비교한다.
- 방문 가능 반경은 장소 catalog의 100m 설정을 사용한다.
- 프로필과 방문 기록, 친구 카드는 SwiftData에 저장한다.
- QR payload 검증·중복 갱신·카메라 권한 흐름을 유지한다.
- 새로운 네트워크 API와 `MapKit` 온라인 지도 타일을 도입하지 않는다.

## 3. 화면 구조

### 3.1 Map Home

- 포항 완성 지도 이미지 한 장을 base layer로 사용한다.
- 행정구역 투명 누끼는 방문 농도 mask로만 겹친다.
- 핀 5개와 방문 mask는 base 이미지와 같은 normalized coordinate space를 사용한다.
- `MagnifyGesture`와 `DragGesture`로 1–3배 확대와 제한된 이동을 지원한다.
- 확대 종료 시 지도가 화면 밖으로 사라지지 않도록 offset을 clamp한다.
- 현재 위치 control은 우측 상단 44pt 이상의 Liquid Glass 원형 버튼이다.
- GPS 상태는 별도 페이지가 아니라 compact capsule로 표시한다.

### 3.2 Persistent Profile Sheet

- Apple 지도 앱의 하단 place-card 패턴을 따른다.
- 앱 실행 중 항상 최소 compact detent가 존재하며 배경 지도와 함께 작동하는 nonmodal sheet로 구성한다.
- 사용자가 아래로 내려도 dismiss되지 않고 compact 상태에 머문다.
- compact에는 avatar, 이름, 한 줄 소개, 대표 reward, 편집, QR 버튼을 표시한다.
- expanded 상단에는 compact와 동일한 내 정보 카드 1개만 표시한다.
- expanded의 내 정보 카드를 별도의 목록 item으로 다시 렌더링하지 않는다.
- 내 정보 아래에는 친구 카드만 세로 목록으로 나열한다.
- 친구가 없으면 내 카드 아래에 간결한 empty state를 표시한다.
- sheet가 compact일 때 지도 zoom, pan, pin 선택을 허용한다.
- 편집·QR 화면을 닫으면 profile sheet가 compact 상태로 복귀한다.

### 3.3 Place Detail

- 핀 선택 시 지도의 선택 핀을 유지하고 장소 상세 sheet를 표시한다.
- 내연산 12폭포의 이름·설명·reward asset·좌표는 `PohangPlaceCatalog`에서 수정한다.
- GPS 인증 버튼은 idle, checking, unavailable, outside, eligible, saved 상태를 구분한다.
- 인증 성공 시 장소 sheet를 닫고 reward acquisition overlay를 지도 위에 표시한다.

### 3.4 Profile Editor

- 레퍼런스의 따뜻한 Identity Color 배경과 큰 원형 avatar preview를 사용한다.
- avatar emoji, background color, 획득 reward sticker를 같은 draft에서 즉시 미리본다.
- 획득한 reward만 대표 sticker로 선택할 수 있다.
- 취소는 원본을 복원하고 확인은 SwiftData에 저장한다.

### 3.5 QR Exchange

- QR 생성과 스캔 기능·payload는 변경하지 않는다.
- 프로필 카드와 같은 avatar·Identity Color·reward 표현을 사용한다.
- 스캔 중, 검증 중, 저장 성공, 실패 상태를 화면 안에서 명확히 표시한다.

## 4. Interaction과 Animation

- 모든 custom `Button`은 44×44pt 이상의 hit region과 press state를 가진다.
- 버튼 press는 0.96 scale과 짧은 opacity 변화로 피드백한다.
- 핀 선택은 한 번의 spring scale과 pulse로 표시한다.
- sheet 이동은 system gesture와 detent animation을 사용한다.
- 지도 zoom은 손가락 gesture를 직접 추종하며 종료 시에만 bounds correction을 적용한다.
- GPS와 QR의 비동기 상태는 symbol replacement와 progress transition으로 전달한다.
- 저장·획득 성공은 짧은 spring, checkmark, 단발성 haptic을 사용한다.
- 반복·장식 목적의 무한 animation은 사용하지 않는다.
- `accessibilityReduceMotion`이 켜지면 scale·move를 opacity transition으로 대체한다.

## 5. Liquid Glass와 시각 규칙

- Liquid Glass는 GPS, 편집, QR, 주요 action과 navigation control에만 적용한다.
- 지도·프로필 내용·카드 body에는 solid color 또는 standard material을 사용한다.
- 시스템 색상, SF Symbols, Dynamic Type, VoiceOver label을 유지한다.
- 선택 상태는 색상만이 아니라 outline, checkmark, label로 함께 표현한다.
- 밝은 지도 위 control은 thin stroke 또는 shadow로 대비를 확보한다.

## 6. 상태와 데이터 흐름

```text
RootView
 ├─ MapFeatureModel → CoreLocation → proximity → MapVisitRepository
 ├─ ProfileSheetState → ProfileEditorSession → UserProfileRepository
 └─ QRExchangeViewModel → QRCardCodec → FriendCardRepository
```

- `RootView`는 modal routing과 profile sheet 복귀만 담당한다.
- map transform은 일시적인 UI state이며 저장하지 않는다.
- 선택한 place는 map과 detail sheet가 공유하는 단일 source of truth다.
- profile sheet detent와 표시 여부는 독립 상태로 관리한다.
- QR·GPS 오류는 저장 성공 상태로 변환하지 않는다.

## 7. 오류 처리

- 위치 권한 거부: 설정 이동을 강제하지 않고 설명과 재시도 경로를 제공한다.
- 위치 unavailable 또는 부정확: 인증을 저장하지 않고 현재 상태를 표시한다.
- 100m 밖: 거리와 이동 안내를 표시한다.
- SwiftData 저장 실패: 성공 animation과 reward 지급을 실행하지 않는다.
- QR 카메라 거부: 앱 설정 안내와 취소 경로를 제공한다.
- QR payload 오류·stale payload: 친구 카드를 저장하지 않고 오류를 구분한다.

## 8. 검증 기준

### 자동 테스트

- profile sheet dismiss 시 compact 복귀 상태
- expanded 상태에서 내 정보 카드가 정확히 1개이고 친구 카드만 뒤따르는지 검증
- 1–3배 zoom clamp와 offset bounds
- 핀·mask·base 이미지 coordinate 정합
- 99m, 100m, 101m 방문 경계
- 부정확·거부·unavailable 위치에서 저장되지 않음
- profile 취소·확인·재실행 persistence
- QR 정상·중복·stale·손상 payload
- Reduce Motion transition policy

### Simulator

- iPhone 17 Pro에서 4개 화면 reference screenshot 비교
- Dynamic Type와 Reduce Motion 조합
- GPX 또는 Custom Location으로 GPS 상태 전환

### 실기기

- 두 iPhone에서 QR 생성·스캔·중복 갱신
- 비행기 모드 GPS 위치 획득과 로컬 인증
- compact ↔ expanded sheet와 지도 gesture 충돌
- 햅틱, 카메라 권한, 앱 재실행 persistence

## 9. 구현 순서

1. Map base/mask coordinate 구조와 zoom/pan
2. Persistent profile sheet와 routing 복귀
3. Map·pin·GPS 상태 visual/animation
4. Profile compact/expanded/editor visual
5. Place detail·reward visual
6. QR visual state
7. 접근성·Reduce Motion·실기기 E2E

각 단계는 격리 worktree에서 TDD로 구현하고, 독립 spec·quality review를 통과한 뒤 main에 순차 병합한다.
