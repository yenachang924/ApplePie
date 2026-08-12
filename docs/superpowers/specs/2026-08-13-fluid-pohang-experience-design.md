# Fluid Pohang Experience Design

Date: 2026-08-13
Status: Approved design, implementation not started

## 1. Goal

ApplePie의 기존 오프라인 방문 기록, SwiftData 저장, QR 카드 교환을 유지하면서 지도 탐색부터 방문 보상과 프로필 공유까지 한 흐름처럼 이어지게 만든다.

이번 개선의 성공 기준은 다음과 같다.

- 첫 화면에서 사용자가 `지도 이동`, `핀 선택`, `프로필 펼치기` 중 다음 행동을 이해한다.
- profile sheet를 내리면 포항 지도가 확대되고 주변 지형이 나타난다.
- 핀 선택, 장소 상세, GPS 인증, 보상 획득, 지도 농도 변화가 끊기지 않는다.
- QR은 profile surface 안에 통합되어 화면 수가 최대 4개를 넘지 않는다.
- 모든 핵심 기능은 네트워크 연결 없이 동작한다.
- Reduce Motion, Increase Contrast, Reduce Transparency를 존중한다.

## 2. Constraints

- Target: iOS 26+, iPhone.
- Runtime network request를 추가하지 않는다.
- 장소 정보와 좌표, 지도 asset은 앱 번들에 저장한다.
- 기존 `CoreLocation`, `MapVisitRepository`, `SwiftData`, `QRCardCodec` 계약을 유지한다.
- 새로운 장소를 추가해도 기존 방문 기록의 `placeID`와 `districtID`가 바뀌지 않아야 한다.
- Liquid Glass는 조작과 navigation 계층에만 사용한다. 지도 지형 자체는 content layer로 표현한다.

## 3. Four-screen Contract

HIG의 Push, Tab, Modal 기준으로 다음 네 화면만 사용한다.

1. **Map + persistent profile sheet**
   - `mapFocused`, `compact`, `expanded`는 같은 sheet의 detent 변화다.
   - expanded 상태 안에서 나의 카드, 친구 목록, inline QR을 보여 준다.
2. **Place detail sheet**
   - compact와 expanded detent를 갖는 하나의 장소 Modal이다.
3. **Profile editor**
   - 아바타, 배경색, 대표 이모지, 획득 보상, 텍스트를 편집하는 Modal이다.
4. **QR scanner**
   - 카메라 스캔이 필요할 때만 profile surface 위에 표시한다.
   - 내 QR 생성과 공유는 1번 화면 안에서 처리한다.

`QRExchangeView` 전체를 별도 sheet로 띄우는 현재 방식은 제거한다. QR payload 생성, 검증, SwiftData 저장 기능은 재사용한다.

## 4. Experience State

여러 View가 제각각 animation을 시작하지 않도록 `AppExperiencePhase`를 단일 전환 기준으로 둔다.

```text
launching
→ browsingMap(mapFocused | compact | expanded)
→ selectingPlace(placeID)
→ viewingPlace(placeID)
→ verifyingVisit(placeID)
→ presentingReward(placeID)
→ browsingMap(compact)
```

profile editing과 QR scanner는 지도 phase 위에 올라가는 명시적 route로 관리한다. 동시에 둘 이상의 Modal이 활성화되지 않는다.

상태 변경은 저장 성공보다 먼저 성공 UI를 보이지 않는다. 방문 성공 순서는 반드시 다음과 같다.

1. 정확한 위치 수신
2. 100m 판정
3. `VisitRecord` 저장
4. reward profile 저장
5. 장소 sheet 축소 또는 dismissal
6. reward overlay 표시
7. 행정구역 opacity와 pin visit count 갱신

## 5. Map Composition

### 5.1 Layer order

1. 저채도 한반도 동남부 지형 silhouette
2. 포항 주변의 얕은 등고선 또는 기하학적 경계
3. 현재 `pohang-map-complete` base map
4. 방문 district opacity masks
5. 장소 pins
6. GPS, onboarding hint, sheet controls

주변 지형은 실제 위치 맥락을 제공하는 content이므로 Liquid Glass를 적용하지 않는다. `.opacity`, 색 대비, blur depth로 포항보다 뒤에 있는 것처럼 보이게 한다. 포항, pins, controls만 높은 대비를 갖는다.

### 5.2 Map focus behavior

- initial `compact`: 전체 포항이 sheet 위에서 읽히는 scale.
- sheet를 `mapFocused`로 내림: 0.45~0.55초 spring으로 포항을 확대하고 map center를 safe visible rect로 이동.
- 사용자가 pinch/drag 시작: 자동 focus animation을 즉시 취소하고 gesture가 주도한다.
- 새 pin 선택: 현재 gesture transform을 잃지 않고 선택 pin이 sheet 위 safe rect 중앙에 오도록 최소한만 pan한다.
- 장소 sheet dismissal: 이전 map transform을 보존한다.
- double tap: 선택 pin focus 또는 전체 포항 fit으로 toggle한다.

지도 transform과 sheet detent를 서로 다른 animation으로 따로 시작하지 않는다. 동일한 phase 변화에서 파생한다.

### 5.3 Bounds

기존 1~3배 zoom clamp는 유지하되, 새 background canvas는 viewport보다 넓게 둔다. 포항 완성 지도는 background canvas 내부의 local rect에 배치한다. drag clamp는 포항 PNG가 아니라 전체 background canvas를 기준으로 계산해 주변 지역을 탐색할 수 있게 한다.

## 6. Pin Fidelity and Selection

핀은 제공 레퍼런스의 silhouette를 따른다.

- 54pt 원형 head
- white outer ring 3pt
- pink-to-red vertical gradient
- 중앙의 흰 원과 짧은 세로 stem
- 원 아래 5~7pt 간격의 작은 anchor dot
- 방문 횟수는 pin 오른쪽 위 badge가 아니라 outer halo/ring의 농도로 표현
- VoiceOver label에는 횟수를 포함

선택 animation은 무한 반복하지 않는다.

```text
touch down: 0.96 scale
selection: 8pt lift + 1.06 scale, spring
map focus: selected pin remains visually anchored
sheet presented: 1.0 scale, stronger white ring
```

Reduce Motion에서는 lift/pan 대신 opacity와 ring 강조만 사용한다.

## 7. Place Detail and Visit Reward

장소 sheet는 Image #1의 정보 위계를 따른다.

- compact: 이름, category, reward visual, 한 줄 소개, 거리 상태, CTA
- expanded: 큰 이름과 reward, 전체 소개, 인증 상태, CTA
- close control 44pt 이상
- 콘텐츠는 standard material, close/CTA 같은 control만 Liquid Glass

CTA 상태:

- 위치 미요청: `방문 위치 확인하기`
- 확인 중: progress + `현재 위치를 확인하고 있어요`
- 100m 밖: `100m 안으로 이동해 주세요`
- 정확도 부족: `조금 더 열린 곳에서 다시 시도해 주세요`
- 인증 가능: `방문 인증하고 이모지 받기`
- 저장 중: disabled progress

보상 성공은 sheet 위에 먼저 띄우지 않는다. sheet가 자연스럽게 낮아진 뒤 지도 위 중앙에 reward visual이 scale/fade되고, 해당 district mask와 pin halo가 이어서 짙어진다.

## 8. Apple Developer Academy @ POSTECH Place

로컬 catalog에 여섯 번째 장소로 추가한다.

- Name: `Apple Developer Academy @ POSTECH`
- Category: `배움과 창작`
- Address source: `경상북도 포항시 남구 지곡로 80, POSTECH C5`
- Coordinate candidate: `36.01435, 129.32575`
- Verification radius: 100m
- Short copy: `Challenge Based Learning으로 실제 문제를 발견하고 앱으로 해결하는 곳. 이 앱의 시작점이 된 장소입니다.`
- Reward ID: `academy-apple-symbol`
- District mapping: C5가 속한 map segment를 asset 좌표와 대조해 지정한다.

주소와 C5 위치는 Academy/POSTECH 공식 자료를 우선한다. 좌표는 OSM 기반 자료와 실기기 현장 GPS를 함께 확인한 뒤 고정한다. 좌표 확정 전 테스트 fixture에는 `candidate`임을 드러낸다.

Apple 로고나 공식 아이콘을 직접 변형해 새 asset으로 만들지 않는다. 사용 가능한 SF Symbol 또는 공식 제공 asset의 라이선스/상표 조건을 확인하기 전까지 reward UI는 임시 Academy token으로 둔다.

## 9. Profile, Editor, and Inline QR

### 9.1 Persistent profile sheet

- sheet 시작점은 떠 있는 rounded compact surface다.
- expanded로 올라올수록 system presentation corner가 화면 상단과 자연스럽게 결합한다.
- custom mask로 모서리를 강제로 square로 바꾸지 않는다.
- `mapFocused`에서는 avatar, GPS, QR의 44pt controls만 남긴다.
- 첫 사용자는 한 번만 `지도를 움직이거나 핀을 눌러 장소를 살펴보세요` hint를 본다. 확인 여부는 `UserDefaults`에 저장한다.

### 9.2 Profile editor

- 상단 control bar 뒤에 색상 overlay 대신 system material blur를 둔다.
- 콘텐츠가 상단으로 스크롤될 때 blur 아래로 자연스럽게 지나간다.
- avatar preview와 편집 값은 계속 보이지만 title, cancel, confirm 가독성이 유지된다.
- 기존 SwiftData save/cancel session 경계는 유지한다.

### 9.3 Inline QR

- expanded profile의 `QR 카드`를 누르면 self header 아래 QR card가 insertion transition으로 펼쳐진다.
- `내 QR`, `스캔` 두 action을 같은 surface에서 제공한다.
- 내 QR 생성에는 새 Modal을 만들지 않는다.
- 스캔만 4번째 camera Modal로 이동한다.
- `QRCardCodec`, stale/duplicate validation, friend upsert는 변경하지 않는다.

## 10. Animation Policy

모든 요소에 animation을 붙이는 대신 의미 있는 상태 변화에만 사용한다.

| Event | Animation | Duration |
| --- | --- | --- |
| sheet detent ↔ map focus | spring/snappy | 0.45~0.55s |
| pin selection | spring lift | 0.28~0.36s |
| selected pin auto-pan | easeInOut | 0.35~0.45s |
| place content compact ↔ expanded | matched fade/scale | 0.30~0.40s |
| GPS status | content transition | 0.20~0.30s |
| reward acquisition | spring scale + fade | 0.45~0.65s |
| inline QR insertion | move + opacity | 0.30~0.40s |
| profile editor top blur | material remains fixed; content scrolls | system-driven |

한 event에서 여러 독립 `withAnimation`을 연쇄 호출하지 않는다. animation 값은 `AppExperiencePhase` 또는 단일 presentation state에서 파생한다. 진행 중인 continuous animation은 GPS checking처럼 실제 작업이 진행될 때만 허용한다.

## 11. Offline Data Flow

- Location: `CLLocationUpdate.liveUpdates()`; 인터넷 불필요.
- Map and geography: bundled assets; 인터넷 불필요.
- Place catalog: Swift source/config; 인터넷 불필요.
- Visits/profile/friends: SwiftData; 인터넷 불필요.
- QR generation/validation: local payload; 인터넷 불필요.
- QR scan: camera only; 인터넷 불필요.

웹 조사는 개발 시점의 reference validation에만 사용한다. 앱 런타임에는 호출하지 않는다.

## 12. Error Handling

- location denied: Settings 이동 action과 이유 제공.
- location inaccurate: 저장하지 않고 재시도 guidance 제공.
- visit/reward persistence failure: reward animation을 시작하지 않는다.
- QR generation failure: inline QR card 안에서 재시도.
- QR scan/save failure: scanner Modal에서 오류를 보여 주고 profile sheet로 복귀 가능.
- missing background/reward asset: debug assertion과 사용자용 fallback symbol.

## 13. Test Strategy

### Unit tests

- 6개 place identity와 district mapping이 고유한가?
- Academy candidate coordinate와 100m radius가 catalog에 있는가?
- map focus phase별 target scale/offset이 결정적인가?
- drag 시작 시 pending auto focus가 취소되는가?
- pin halo가 visit count에서 파생되는가?
- reward는 두 저장이 끝난 뒤에만 표시되는가?
- profile inline QR은 별도 sheet route를 만들지 않는가?
- 동시에 활성화되는 Modal이 최대 하나인가?
- 화면 계약이 Map/Profile, Place, Editor, Scanner 네 종류인가?

### UI/manual tests

- compact → mapFocused → pinch/pan → compact가 끊기지 않는가?
- pin tap 후 auto-pan과 place sheet가 한 흐름처럼 보이는가?
- GPS outside/eligible/persisting/success가 올바른가?
- 방문 횟수 증가가 pin halo와 district opacity에 나타나는가?
- profile editor 상단 blur의 가독성이 유지되는가?
- inline QR 생성과 두 iPhone camera scan이 오프라인에서 동작하는가?
- Reduce Motion/Transparency/Contrast 설정에서 정보가 손실되지 않는가?

## 14. Development Order

1. four-screen route와 inline QR contract
2. map background canvas와 focus transform
3. reference pin과 selection state
4. place detail/visit/reward transition
5. Academy catalog와 local reward asset
6. profile editor top blur와 onboarding hint
7. integration tests, Simulator capture, iPhone manual pass
8. ACT journal과 발표 Before/After 업데이트

## 15. Presentation Evidence

각 작업은 다음 증거 세트로 남긴다.

1. Before screenshot
2. 사용자가 겪은 문제 한 문장
3. 원인 코드 또는 상태 흐름
4. 선택한 해결과 포기한 대안
5. After screenshot
6. 자동 test/build 결과
7. 수동 확인이 남은 항목
8. 내가 배운 점

이 구조는 발표의 `Foundation 전 → 목표 → 디자인 결과물 → 디자인하며 배운 것 → 코딩 결과물 → 코딩하며 배운 것 → Foundation 후`에 그대로 연결한다.

## Sources

- Apple, Liquid Glass: https://developer.apple.com/documentation/TechnologyOverviews/liquid-glass
- Apple HIG, Materials: https://developer.apple.com/design/human-interface-guidelines/materials
- Apple Developer Academy @ POSTECH overview: https://developeracademy.postech.ac.kr/overview
- POSTECH, Apple Developer Academy: https://www.postech.ac.kr/kor/innovation/postech-apple.do
- POSTECH C5 coordinate cross-check (OSM-derived): https://mapcarta.com/W397201294
