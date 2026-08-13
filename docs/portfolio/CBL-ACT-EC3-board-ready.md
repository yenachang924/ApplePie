# ACT EC3 Development — 보드 붙여넣기용 기록

> 이 기록은 **작업일 기준 6일(Day 7~Day 12)**로 정리했다. Git commit은 8/10부터 본격적으로 남아 있어, Day 7~10은 당시 디자인 시안·학습 질문과 최종 코드에서 확인되는 문제 해결 순서를 대조해 재구성했다. 날짜가 확인되지 않는 작업을 특정 commit처럼 꾸미지는 않았다. Day 13~15는 완료 기록이 아니라 다음 마일스톤 계획이다.

## Challenge Response

아카데미 러너들이 약속을 잡고 모임을 만들지 않아도, 포항에서 보낸 여가 시간과 자신의 취향을 자연스럽게 공유하며 서로 가까워질 수 있도록 돕는 앱을 만들었다. 포항의 장소를 직접 방문하면 지역이 채워지고 이모지를 획득한다. 프로필 카드와 QR을 통해 내가 어떤 장소를 좋아하는지 오프라인에서도 친구에게 전달할 수 있다.

---

# Day 7 (8/4) — 디자인을 코드의 위계로 바꾸기

## Guiding Question

내가 Figma에서 만든 화면을 SwiftUI 앱으로 옮기려면, 화면을 어떤 단위로 나누어야 할까?

## Additional Guiding Question

지도, 하단 모달, 프로필 카드가 한 화면에 같이 있을 때 무엇이 부모 View이고 무엇이 재사용할 Component일까?

## Guiding Activities & Resources

- GA: Hello, Xcode
- GA: SwiftUI Layout
- `VStack`, `HStack`, `ZStack`, `ScrollView`, `sheet`를 작은 예제로 직접 배치했다.
- Apple Maps와 Messages의 화면을 보며 지도는 배경, sheet는 정보 계층, 버튼은 행동이라는 위계를 적어 보았다.
- 처음부터 모든 기능을 넣지 않고 지도 배경, 핀, 축소 프로필 카드만 있는 화면부터 만들었다.

## 내가 실제로 한 일

처음에는 Figma에서 보이는 화면을 그대로 하나의 큰 `body`에 넣으려고 했다. 그런데 코드가 길어질수록 어디를 고쳐야 하는지 찾기 어려웠다. 특히 지도 위에 핀을 놓고 그 위에 다시 모달을 올리다 보니 `ZStack`의 순서 하나만 바뀌어도 화면 전체가 달라졌다.

그래서 화면을 `지도 → 핀 → floating control → sheet` 순서로 나누었다. 프로필 안에서도 아바타, 이름, 소개, 버튼을 별도 단위로 생각했다. 이때 처음으로 “Component를 구성할 때 코드 간 위계 차이가 크다”는 말을 이해했다.

## 막혔던 부분

- Preview에서는 얼추 맞았지만 실제 iPhone 비율에서는 여백이 달랐다.
- 디자인의 사각형 크기를 그대로 넣으면 Dynamic Island와 safe area가 고려되지 않았다.
- sheet를 화면 하나로 생각해서 지도와의 관계가 불분명했다.

## Synthesis — What did we learn?

예쁜 화면을 그대로 복사하는 것보다 먼저 정보의 위계를 정해야 했다. SwiftUI는 좌표를 찍어 그리는 도구라기보다, 작은 View를 조합하고 상태에 따라 다시 그리는 방식에 가까웠다. 오늘은 코드를 많이 완성하지는 못했지만, 어떤 파일과 Component가 필요한지 처음으로 보였다.

## 보드용 짧은 문장

> Figma 화면을 한 번에 코드로 옮기려다 구조가 엉켰다. 지도, 핀, sheet, 카드의 위계를 나누고 나서야 SwiftUI Layout이 보이기 시작했다.

## 첨부하면 좋은 결과물

1. 초기 Figma/Keynote의 지도 + 하단 카드 화면
2. Xcode Navigator에서 `Features/MapFeature`, `Features/Profile`로 나눈 모습
3. 첫 SwiftUI Preview 화면

---

# Day 8 (8/5) — 화면에 보이는 값과 저장되는 값 분리하기

## Guiding Question

어떻게 하면 내 앱에서 데이터를 보여주고 조작할 수 있을까?

## Additional Guiding Question

프로필을 수정하거나 방문을 기록했을 때 앱을 다시 열어도 값이 남게 하려면 무엇이 필요할까?

## Guiding Activities & Resources

- GA: State Management in SwiftUI
- `@State`, `@Binding`, `@Observable`의 역할을 비교했다.
- 화면 상태와 영구 저장 데이터를 같은 타입에 넣었을 때 생기는 문제를 정리했다.
- `SwiftData`, `@Model`, `ModelContext`, repository protocol을 학습했다.

## 내가 실제로 한 일

프로필 이름과 아바타를 `@State`로만 두면 끝이라고 생각했다. 화면에서는 바로 바뀌었지만 앱을 다시 실행하면 초기값으로 돌아왔다. 반대로 View에서 `ModelContext`를 직접 호출하면 빠르게 저장할 수 있었지만, 어떤 버튼이 어떤 데이터를 바꾸는지 점점 추적하기 어려워졌다.

그래서 `@Observable FeatureModel → Repository protocol → SwiftData 구현체` 순서로 경계를 만들었다. UI는 “저장해 달라”고 요청하고, 실제 저장 방식은 repository가 담당하게 했다. Preview와 테스트에서는 in-memory 저장소를 넣을 수 있게 했다.

## 고려했던 방법

- View에서 `ModelContext` 직접 사용: 빠르지만 UI와 저장소가 강하게 결합됐다.
- `UserDefaults`: 간단하지만 방문·친구 카드와 SwiftData가 서로 다른 데이터 원천이 될 수 있었다.
- Repository protocol + SwiftData: 파일 수는 늘었지만 테스트와 기능 분리가 가능했다.

## Synthesis — What did we learn?

`@State`는 화면의 잠깐 변하는 값이고, SwiftData는 앱의 다음 실행에도 남아야 하는 값이었다. 둘을 한곳에서 처리하면 처음에는 편하지만 기능이 늘어날수록 수정하기 어려웠다. 데이터 구조를 먼저 세운 덕분에 이후 지도, 프로필, QR 기능을 나누어 구현할 수 있었다.

## 보드용 짧은 문장

> 화면에서 바뀌는 것과 실제로 저장되는 것은 달랐다. `@Observable` Feature와 repository 경계를 만들면서 UI와 SwiftData의 역할을 분리했다.

## 첨부하면 좋은 결과물

1. [ApplePieApp.swift](/Users/appledeveloperacademy/orca/ApplePie/ApplePie/App/ApplePieApp.swift) `ModelContainer` 부분
2. `UserProfile`, `FriendCard`, `VisitRecord` 모델 파일
3. `SwiftDataRepositoryTests`의 in-memory 저장 테스트

---

# Day 9 (8/6) — 오프라인 GPS 방문 판정 설계

## Guiding Question

네트워크 없이도 사용자가 실제 장소를 방문했다는 것을 어떻게 판정할 수 있을까?

## Additional Guiding Question

GPS 좌표가 부정확할 때도 방문 성공으로 처리해도 될까?

## Guiding Activities & Resources

- `CoreLocation`의 When In Use 권한 흐름을 학습했다.
- `CLLocationUpdate.liveUpdates()`와 위치 상태를 확인했다.
- 두 좌표 사이 거리를 계산하는 Haversine 공식을 작은 함수로 분리했다.
- 99m, 100m, 101m 입력을 만들어 경계값을 비교했다.

## 내가 실제로 한 일

핀과 현재 위치의 거리만 100m 이하이면 방문이라고 생각했다. 그러다 Simulator 좌표와 실제 GPS에는 `horizontalAccuracy`가 있다는 것을 알게 됐다. 정확도가 200m인 좌표가 핀 바로 옆으로 들어오면 코드상 성공하지만 실제 방문이라고 믿기 어려웠다.

그래서 거리 판정 전에 위치 정확도를 먼저 검사했다. 정확도가 유효하지 않거나 100m보다 크면 `.locationInaccurate`로 처리하고 저장하지 않았다. 위치 권한 허용, 위치 수신 성공, 100m 방문 성공을 서로 다른 상태로 나누었다.

## 트러블슈팅

`CLLocationUpdate.liveUpdates()`를 처음에는 `for await`로 읽었는데 컴파일 오류가 발생했다. 이 stream은 오류를 던질 수 있는 `AsyncSequence`라 `for try await`와 `do/catch`가 필요했다. 오류를 숨기지 않고 `.failed` 상태로 UI까지 전달했다.

## 핵심 코드

- [VisitProximityEvaluator.swift](/Users/appledeveloperacademy/orca/ApplePie/ApplePie/Features/MapFeature/VisitProximityEvaluator.swift:3)
- `visitRadiusMeters = 100`
- `maximumHorizontalAccuracyMeters = 100`
- 실제 거리 `<= 100m`만 `.eligible`

## Synthesis — What did we learn?

권한이 허용됐다는 것과 정확한 위치를 얻었다는 것, 장소에 도착했다는 것은 모두 다른 상태였다. GPS 기능을 구현한다는 것은 좌표 하나를 받는 일이 아니라, 신뢰할 수 없는 입력과 실패 상태를 함께 설계하는 일이었다.

## 보드용 짧은 문장

> 100m 거리만 확인하면 된다고 생각했지만 GPS 정확도가 낮으면 잘못된 방문이 저장될 수 있었다. 정확도를 먼저 검사하고 권한·수신·방문 성공을 별도 상태로 나눴다.

## 첨부하면 좋은 결과물

1. `VisitProximityEvaluator`의 정확도/거리 판정 코드
2. `MapFeatureTests`의 99m·100m·101m 테스트
3. Simulator Custom Location 설정 화면

---

# Day 10 (8/7) — 포항 지도를 하나의 경험으로 만들기

## Guiding Question

방문 기록을 사용자가 한눈에 이해할 수 있는 지도 경험으로 어떻게 바꿀 수 있을까?

## Additional Guiding Question

행정구역이 방문할수록 짙어지는 표현과 pin 위치를 같은 좌표계에서 어떻게 맞출까?

## Guiding Activities & Resources

- GA: SwiftUI Layout 결과물을 실제 지도 화면에 적용했다.
- Keynote의 포항 지도 누끼 asset과 각 행정구역 mask를 분석했다.
- `GeometryReader`, normalized coordinate, `MagnificationGesture`, `DragGesture`를 학습했다.
- 방문 횟수에서 opacity를 파생하는 방식을 구현했다.

## 내가 실제로 한 일

초기에는 행정구역 조각 18개를 화면 크기에 맞춰 조립했다. 그런데 기기 비율이 달라질 때마다 지도가 찌그러졌고, pin과 mask가 조금씩 어긋났다. 북구와 남구 두 그룹으로만 묶었더니 한 장소를 방문했을 때 여러 행정구역이 한꺼번에 짙어지는 문제도 생겼다.

결국 Keynote 원본의 완성 포항 지도 한 장을 base asset으로 사용하고, 방문 색상만 구역별 mask로 겹쳤다. pin, mask, base image가 모두 같은 `PohangMapCanvas` 좌표계를 사용하도록 했다. PNG의 실제 투명 여백이 수학적인 중앙값과 다르다는 것도 발견했다. 중앙값 `(32.5, 22.5)` 대신 실제 alpha 시작점 `(34, 15)`를 사용하자 확대했을 때의 어긋남이 줄었다.

## 트러블슈팅

1. 지도 조각이 뭉개짐 → 완성 지도 asset을 안정적인 base로 사용
2. pin과 mask가 어긋남 → normalized point와 공통 canvas 도입
3. 방문 시 여러 구역이 동시에 짙어짐 → 18개 segment에 개별 `districtID` 부여
4. 확대하면 경계가 미세하게 어긋남 → PNG 실제 alpha inset 측정
5. `aspect-fill`을 적용하자 포항 외곽과 왼쪽 pin이 잘림 → 초기 화면은 `aspect-fit`, 확대 후 pan으로 변경

## 핵심 코드

- [PohangDistrictLayout.swift](/Users/appledeveloperacademy/orca/ApplePie/ApplePie/Features/MapFeature/PohangDistrictLayout.swift)
- [ZoomablePohangMapView.swift](/Users/appledeveloperacademy/orca/ApplePie/ApplePie/Features/MapFeature/ZoomablePohangMapView.swift)
- [MapFeatureModel.swift](/Users/appledeveloperacademy/orca/ApplePie/ApplePie/Features/MapFeature/MapFeatureModel.swift:111)

방문 횟수에 따른 opacity:

```text
0회 → 0.10
1~2회 → 0.22
3~5회 → 0.36
6회 이상 → 0.52
```

## Synthesis — What did we learn?

디자인 asset과 SwiftUI 좌표가 같은 기준을 사용하지 않으면 화면을 아무리 미세 조정해도 다시 어긋났다. 숫자를 감으로 바꾸는 대신 원본 이미지의 실제 크기와 투명 여백을 측정하고, 하나의 좌표계로 통일해야 했다.

## 보드용 짧은 문장

> 지도 조각을 화면에 맞추는 방식은 기기마다 무너졌다. 완성 지도와 mask·pin을 하나의 좌표계로 통일하고 실제 PNG 여백까지 측정하면서 정합 문제를 해결했다.

## 첨부하면 좋은 결과물

1. 조립형 지도가 찌그러진 Before 화면
2. 완성 포항 지도 asset이 적용된 After 화면
3. `PohangMapCanvas.contentRect` 코드
4. 지도 확대·이동 Simulator 캡처

---

# Day 11 (8/10) — 지도, 프로필, QR 흐름 연결

## Guiding Question

지도에서 발견한 경험과 나의 정체성을 친구에게 자연스럽게 어떻게 전달할까?

## Additional Guiding Question

오프라인 제약을 지키면서 두 기기 사이에 프로필 카드를 어떻게 옮길까?

## Guiding Activities & Resources

- Apple Maps의 persistent sheet와 Messages의 프로필 편집 구조를 관찰했다.
- `PresentationDetent`, `fullScreenCover`, route state를 학습했다.
- 네트워크 기반 Multipeer 방식 대신 QR payload 방식으로 pivot했다.
- QR encode/decode, 크기 제한, duplicate/stale payload 정책을 테스트했다.

## 내가 실제로 한 일

처음 profile sheet는 한 번 내리면 다시 나타나지 않았고, 확장하면 내 카드가 두 번 보였다. 장소 sheet와 profile sheet가 동시에 표시될 가능성도 있었다. 이를 `ProfileSheetRouteModel` 하나에서 compact, expanded, place detail, profile editing, QR exchange 순서로 관리했다.

친구 추가는 처음에 AirDrop 같은 경험을 생각해 `MultipeerConnectivity`와 Network/Bonjour 방식을 검토했다. 하지만 이 프로젝트에서는 Local Network 권한을 승인받을 수 없다는 제약이 가장 분명했다. 그래서 네트워크 연결을 전제로 하지 않는 QR 방식으로 pivot했다.

QR에는 닉네임, 소개, 아바타 이모지, 배경색, 획득 보상 ID만 넣었다. 불필요한 위치 노출을 줄이기 위해 GPS 좌표와 방문 시간은 보내지 않기로 했다. 같은 친구를 다시 스캔하면 새 카드를 추가하는 대신 `profileID` 기준으로 갱신하고, 기존 카드보다 오래된 QR은 거절하도록 했다.

## 트러블슈팅

- self card가 두 번 표시됨 → expanded composition을 `selfHeader 1개 + friend rows`로 고정
- sheet를 닫으면 복구되지 않음 → route model에서 detent와 다음 modal을 관리
- 두 sheet가 동시에 열릴 수 있음 → 현재 sheet dismiss 후 queued route 실행
- QR 저장이 실패해도 성공처럼 보임 → `throws` 경계를 Root까지 전달하고 success UI를 저장 뒤에만 표시
- payload가 너무 크거나 변조됨 → prefix, 2,048 byte 제한, canonical Base64URL, schema validation 추가

## 핵심 코드

- [ProfileSheetView.swift](/Users/appledeveloperacademy/orca/ApplePie/ApplePie/Features/Profile/ProfileSheetView.swift:56)
- [ProfileSheetRouteModel.swift](/Users/appledeveloperacademy/orca/ApplePie/ApplePie/Features/Profile/ProfileSheetRouteModel.swift)
- [QRCardCodec.swift](/Users/appledeveloperacademy/orca/ApplePie/ApplePie/Features/QRExchange/QRCardCodec.swift:8)

## Synthesis — What did we learn?

화면 전환 문제는 각 sheet를 따로 고치는 것으로 해결되지 않았다. 사용자가 지금 어느 흐름에 있는지 하나의 상태로 관리해야 했다. 기술적으로 멋있어 보이는 방식보다 Challenge의 제약을 지키는 방식이 더 중요했고, QR pivot은 기능 축소가 아니라 더 명확한 선택이었다.

## 보드용 짧은 문장

> 네트워크 권한 없는 오프라인 경험을 지키기 위해 근거리 통신에서 QR로 pivot했다. 화면 전환도 개별 Bool이 아니라 하나의 route 상태로 관리해 겹치는 modal 문제를 줄였다.

## 첨부하면 좋은 결과물

1. self card가 중복된 Before 화면과 수정된 친구 목록
2. `ProfileSheetRouteModel` 상태 전환 코드
3. QR 생성·스캔 화면
4. `QRCardCodec` validation 코드

---

# Day 12 (8/11) — 실제 기기에서 보이는 것까지 검증하기

## Guiding Question

코드가 빌드되는 것과 내가 의도한 사용자 경험이 구현된 것은 같은 의미일까?

## Additional Guiding Question

자동 테스트로 확인할 수 없는 시각적 문제를 어떻게 발견하고 기록할까?

## Guiding Activities & Resources

- Milestone: App Build on Device
- iPhone 13 Pro signed build와 device XCTest를 실행했다.
- Simulator 화면을 캡처해 Keynote 레퍼런스와 나란히 비교했다.
- Apple Maps/Movies/Messages의 sheet, control, motion을 다시 분석했다.
- Reduce Motion과 44pt hit target을 확인했다.

## 내가 실제로 한 일

전체 테스트와 빌드가 통과해서 거의 끝났다고 생각했다. 그런데 실기기 캡처를 레퍼런스 옆에 놓자 문제가 바로 보였다. 지도는 일부가 잘렸고, profile header와 친구 목록은 별도 카드처럼 갈라져 있었다. 파도 보상 이모지가 거북이 위에 sticker처럼 올라갔고, pin은 크기와 모양이 레퍼런스와 달랐다.

더 당황스러웠던 것은 pin을 Apple Maps처럼 바꾸려고 만든 첫 Shape가 주황색 역삼각형처럼 보였다는 점이다. 코드도 컴파일됐고 테스트도 통과했지만 화면은 틀렸다. 결국 화면 캡처를 다시 보고 분홍 원형과 짧은 stem으로 재구성했다.

Profile editor도 크기만 계속 키우면 비슷해질 줄 알았지만 구조가 달랐다. mode pill과 격리된 section을 제거하고 하나의 연속 ScrollView로 만들었다. 대표 reward는 avatar 위에 붙이지 않고 별도 획득 목록에만 남겼다.

## 자동 검증 결과

- iPhone 17 Pro Simulator 전체 XCTest: 109 tests, 0 failures, exit 0
- iPhone 13 Pro signed build: exit 0
- iPhone 13 Pro device focused XCTest: 98 tests, 0 failures, exit 0
- 실행 명령과 결과 경로: [Full Visual Redesign 검증 기록](./raw/07-full-visual-redesign.md)
- 실기기 자동/수동 증거 구분: [App Build on Device 검증 기록](./raw/06-device-validation.md)
- GPS 정확도·카메라 QR·햅틱은 수동 증거가 아직 없어 완료라고 표시하지 않았다.

## Synthesis — What did we learn?

컴파일 성공, 테스트 성공, 사용자 경험 성공은 서로 다른 검증이었다. 상태와 저장은 XCTest로 확인할 수 있었지만 spacing, 연결감, pin silhouette, animation은 실제 화면을 봐야 했다. “완료했다”는 말보다 무엇을 어떤 방법으로 검증했는지 구분해서 기록하는 태도를 배웠다.

## 보드용 짧은 문장

> 테스트가 모두 통과했지만 실제 화면은 레퍼런스와 달랐다. 자동 테스트는 상태를, 캡처 비교는 시각 경험을 검증한다는 것을 배우고 두 증거를 분리해 기록했다.

## 첨부하면 좋은 결과물

1. `/tmp/ApplePie-final-fidelity-delayed.png`의 잘못된 역삼각형 pin 화면
2. 분홍 원형+짧은 stem으로 수정한 pin 화면
3. iPhone 13 Pro build destination과 `BUILD SUCCEEDED`
4. Test Navigator의 전체 테스트 성공 화면
5. 최종 네 화면: 지도, place detail, profile expanded, profile editor/QR

---

# Day 13~15 — 다음 마일스톤 계획

> 아래 세 날짜는 **예정된 활동**이다. 실제로 실행한 뒤 캡처와 관찰 결과를 추가하고, 실행 전에는 성공했다고 쓰지 않는다.

## Day 13 (8/12) — App Build on Device 최종 수동 검증

> 아래는 8/12 이후 실제로 실행하고 체크할 계획이다. 실행 전에는 성공으로 표시하지 않는다.

### 8/13 개발 기록 — 화면을 더 만드는 대신 흐름을 다시 설계

실기기 화면과 레퍼런스를 다시 비교하면서 문제를 spacing 몇 개로 설명하기 어렵다는 것을 알게 됐다. 지도는 포항 PNG 하나만 움직여서 확대해도 주변 맥락이 없었고, 핀을 누르면 profile sheet를 닫은 뒤 장소 sheet를 다시 여는 구조라 애니메이션이 중간에서 끊겨 보였다. QR도 별도 sheet라 화면 네 개 제한을 넘길 위험이 있었다.

이번에는 애니메이션을 모든 View에 무작정 붙이는 대신 `지도 탐색 → 핀 선택 → 장소 확인 → GPS 인증 → 보상 획득`을 하나의 experience phase로 묶었다. 처음에는 주변 한반도 지형을 추가했지만 작은 화면에서 선이 겹쳐 오히려 포항이 흐려졌다. 최종적으로 외부 지형은 제거하고, 포항과 조작 control만 높은 대비와 Liquid Glass를 사용했다.

또한 `Apple Developer Academy @ POSTECH`를 여섯 번째 장소로 추가하기 위해 공식 사이트에서 위치가 POSTECH C5, 주소가 경북 포항시 남구 지곡로 80임을 확인했다. 처음에는 OSM 후보로만 기록했지만, POSTECH 공식 C5 안내 페이지도 WGS84 `36.01435, 129.32575`를 직접 제공해 같은 값임을 확인했다.

QR은 삭제하지 않고 profile expanded surface 안에서 펼쳐지게 한다. 내 QR 생성은 같은 화면에서 처리하고 카메라 scanner만 네 번째 Modal로 남기면 기존 payload 검증과 SwiftData 친구 저장 기능을 유지하면서 화면 수를 지킬 수 있다.

**오늘의 결과:** 코드를 급하게 고치기보다 4화면 계약, animation 상태, offline 데이터, 저장 성공 순서를 먼저 설계 문서로 고정했다. 기능을 지키면서 자연스러운 흐름을 만들려면 animation duration보다 상태 경계가 먼저라는 것을 배웠다.

**근거 문서:** [Fluid Pohang Experience Design](../superpowers/specs/2026-08-13-fluid-pohang-experience-design.md)

## Guiding Question

실제 환경에서도 핵심 기능이 네트워크 없이 믿을 수 있게 동작하는가?

## What else do we need to understand?

- GPS 오차가 큰 실내와 실외에서 상태 문구가 적절한가?
- 100m 경계 안/밖에서 저장 결과가 달라지는가?
- 비행기 모드에서도 지도·프로필·QR 생성이 동작하는가?
- 두 iPhone에서 QR을 다시 스캔했을 때 중복 대신 갱신되는가?

## 실행할 활동

1. 위치 권한을 초기화하고 최초 허용/거절 두 흐름을 녹화한다.
2. GPX 또는 실제 장소에서 99m/101m 방문 결과를 비교한다.
3. 동일 장소를 반복 인증해 pin count와 행정구역 농도 누적을 확인한다.
4. iPhone A의 QR을 iPhone B로 스캔한다.
5. 같은 QR 재스캔, 오래된 QR, 잘못된 QR을 비교한다.
6. 비행기 모드에서 핵심 흐름을 다시 실행한다.
7. 성공 햅틱이 한 번만 발생하는지 확인한다.

## Synthesis 작성 문장

> 자동 테스트에서 보장한 경계값을 실제 기기 환경에서 다시 확인했다. 성공 장면만 남기지 않고 권한 거절, 부정확한 GPS, 잘못된 QR처럼 실패했을 때 사용자가 다음 행동을 알 수 있는지도 함께 기록했다.

---

## Day 14 (8/13) — Final Presentation 준비

### 발표 직전 마지막 통합 검증

지도에 `Apple Developer Academy @ POSTECH` 장소를 추가한 뒤, 개별 Map 테스트와 build는 통과했지만 전체 테스트에서 QR 경계 테스트 2개가 실패했다. 원인은 새 보상 ID `academy-postech-cbl`가 지도 catalog에는 있지만 QR 검증 allow-list에는 없었기 때문이었다. 지도 화면에서 장소가 보인다고 기능이 완성된 것은 아니었다.

allow-list에 Academy 보상을 추가하고, 해당 보상을 담은 프로필이 QR로 encode·decode되는 round-trip test를 추가했다. 수정 후 iPhone 17 Pro Simulator의 전체 `174 tests / 0 failures`와 iPhone 13 Pro signed build를 통과했다. 여기서 발표 직전의 안전성은 “화면이 보인다”가 아니라 서로 다른 Feature의 규칙이 함께 맞는지 검증하는 것이라는 걸 다시 확인했다.

또한 사용자가 끊긴다고 느낄 수 있는 다섯 지점—장소 시트 확장, GPS 상태, inline QR, QR scanner 준비 상태, 스캔 결과—에 유한 animation을 추가했다. Reduce Motion이 켜진 경우에는 이동·확대 대신 opacity만 사용하도록 나눠, 자연스러움과 접근성을 같은 기준으로 다뤄야 했다.

### 실기기 조작에서만 드러난 Sheet·Map 회귀

실제로 지도를 드래그해 보니 시트가 104pt까지 내려가고, 그 상태에서 pin을 눌러도 장소 정보가 열리지 않았다. 원인은 지도 gesture 시작을 “시트 최저화”와 연결한 것, 그리고 이미 숨은 시트의 `onDismiss`가 다시 호출될 것이라고 가정한 route queue였다. 상태 전환의 시작 조건이 잘못된 경우였다.

gesture는 compact sheet를 유지한 채 자동 focus만 중단하고, profile sheet가 이미 숨어 있으면 place detail을 즉시 열도록 바꾸었다. 사용자가 명시적으로 숨긴 profile이 place detail을 닫은 뒤 자동으로 다시 나오지 않는 것도 별도 test로 고정했다. 프로필 편집 본문은 light appearance와 검정 전경색을 명시해 material header 아래 글자가 흰색으로 바뀌는 대비 문제를 없앤다. 수정 후 iPhone 17 Pro Simulator에서 `178 tests / 0 failures`, iPhone 13 Pro signed build를 통과했다.

### 8/13 추가 개선 — 테스트 성공 뒤에도 다시 드러난 ‘연결감’ 문제

장소 sheet와 지도 동작을 다시 실기기 기준으로 비교하니, 기능이 동작하는 것과 Apple Maps처럼 자연스럽게 이어지는 것은 달랐다. 장소 상세가 작은 detent에서 시작했고, 닫은 뒤 profile이 사라지거나 반대로 큰 profile로 돌아오는 상태가 섞였다. 지도도 첫 등장 때 중앙으로 spring 이동하고, 손을 뗄 때 다시 보정되며 ‘내가 움직인 지도를 앱이 빼앗는’ 느낌을 만들었다.

이번 수정에서는 장소 상세를 처음부터 large sheet 하나로 열고 `장소명 → 분류 → 보상 → 설명 → GPS 상태 → 행동` 순서로 다시 구성했다. 장소와 profile의 `X`는 모두 지도를 넓게 보여 주는 104pt 최소 profile sheet로 돌아가게 했다. 지도는 첫 프레임부터 포항 전체와 여섯 pin이 보이는 고정 fit으로 시작하며, drag·pinch·double-tap과 자동 중앙 정렬을 모두 제거했다. pin을 누르면 지도는 움직이지 않고 pin만 짧게 반응한 뒤 상세 sheet가 열린다.

리뷰 과정에서도 중요한 문제가 남아 있었다. 104pt sheet를 만들었지만 지도 가시 영역 계산은 여전히 예전 458pt를 사용했고, ‘하단 선을 없앴다’는 테스트 상수만 추가했을 뿐 실제 렌더링은 바뀌지 않았다. Reduce Motion에서도 선택 pin을 확대하는 모순도 있었다. 독립 리뷰에서 이 세 가지를 찾아 실제 geometry·sheet renderer·pin scale 정책을 고치고 회귀 테스트로 남겼다. 이 경험을 통해 테스트 이름이나 상수가 요구사항을 말하는 것만으로는 부족하고, 실제 렌더링 경로에 그 결정이 연결되어야 한다는 것을 배웠다.

### 8/13 최종 고정 지도와 profile surface 재검증

실기기 피드백을 다시 반영하면서 자유로운 지도 조작을 유지하는 것이 오히려 목표와 맞지 않는다고 판단했다. drag·pinch·double-tap을 제거하고 포항 전체와 여섯 pin이 104pt profile bar 위에 항상 보이는 구도로 고정했다. 주변 한반도 polygon도 포항의 윤곽을 흐리게 만들어 렌더 트리에서 제외했다. 배경은 별도 shader 대신 3×3 `MeshGradient`를 최대 15fps로만 움직이고, Reduce Motion과 inactive 상태에서는 멈추도록 했다.

pin은 직접 조합한 SF Symbol·stem·ring·badge를 모두 제거하고 제공받은 188×258 RGBA PNG 하나로 교체했다. 시각 높이는 42pt로 줄이되 터치 영역은 44pt를 유지했다. 선택되면 지도는 움직이지 않고 pin만 0.34초 동안 반응한 뒤 장소 sheet가 열린다. 이 순서를 나눈 이유는 sheet가 먼저 올라와 pin animation을 가리는 문제를 막기 위해서다.

profile에서 보이던 투명 사각형과 하단 띠는 system sheet 위에 Rectangle `background`, Rectangle `glassEffect`, clear presentation background를 다시 겹친 것이 원인이었다. 세 modifier를 root에서 제거하고 시스템 sheet 한 장만 surface로 사용했다. 친구 카드도 `Color.white` 고정 배경을 제거해 Dark Mode에서 유난히 하얗게 뜨지 않도록 했다. 104pt 상태에는 실제 저장된 이름, GPS, QR을 한 행에 배치했다.

최종 fresh 검증은 iPhone 17 Pro / iOS 26.5 Simulator에서 XCTest **197개 통과, 실패 0개**였다. Simulator build와 `-allowProvisioningUpdates`를 사용한 generic iOS arm64 signed build도 성공했다. Light Mode의 첫 화면·장소 상세·104pt 이름 bar와 Dark Mode의 최소 profile surface를 캡처했다. Dark Mode expanded friend rows는 자동화 클릭이 Simulator 창 배율에 따라 불안정해 실제 iPhone의 마지막 수동 체크 항목으로 남겼다.

검증 캡처 원본:

- `/tmp/applepie-fixed-pohang-light.png`
- `/tmp/applepie-fixed-pohang-minimum3.png`
- `/tmp/applepie-fixed-pohang-dark-compact.png`
- `/tmp/applepie-fixed-pohang-dark-profile-final.png`

**이번 작업의 코드 근거:** `ProfileSheetPresentation.mapFocusedHeight`, `PohangGeographicContext.visibleRect`, `MapInteractionModel.initializeTransform`, `PlaceDetailSheetPresentation`, `MapPinSelectionFeedbackState`.

## Guiding Question

다른 사람들에게 결과 화면뿐 아니라 내가 어떤 판단을 하며 문제를 해결했는지 어떻게 보여줄까?

## Getting Ready for the Final Presentation

발표는 기능을 나열하기보다 아래 흐름으로 구성한다.

1. **문제**: 러너 사이에 친밀감 니즈는 있지만 여가 시간에 작위적인 모임을 시작하지 않는다.
2. **관찰**: 사람은 자신이 다녀온 장소와 취향을 이야기할 때 자연스럽게 대화를 시작한다.
3. **응답**: 포항 방문 경험을 지도와 이모지로 남기고 QR 프로필 카드로 공유한다.
4. **핵심 Demo**: 지도 pin 선택 → GPS 방문 인증 → 지역 농도 증가/이모지 획득 → 프로필 반영 → QR 친구 추가.
5. **중요한 Pivot**: 네트워크 승인을 요구하는 근거리 통신 대신 offline QR을 선택했다.
6. **문제 해결**: 지도 좌표계, modal route, GPS 정확도, 저장 실패, 실제 캡처 회귀를 어떻게 해결했는지 보여준다.
7. **한계**: 실제 현장 GPS·카메라·햅틱 검증 결과를 사실대로 제시한다.

## 발표용 한 문장

> 저는 사용자가 약속을 만들지 않아도 포항에서 보낸 시간과 자신의 취향을 보여 주는 순간, 자연스러운 대화가 시작될 수 있다고 생각했습니다.

## 첨부할 자료

- 초기 Hi-Fi와 최종 앱 Before/After
- 100m 판정 코드와 테스트
- Network → QR pivot 결정표
- 잘못된 pin 캡처와 최종 수정 화면
- 실제 두 iPhone QR 교환 영상

---

## Day 15 (8/14) — Final Presentation & Challenge Evaluation

## Final Presentation

### 3분 발표 흐름

**0:00~0:30 — 문제**

아카데미 안에서 친해지고 싶은 마음은 있지만, 쉬는 시간마다 모임을 제안하는 것은 부담스럽다는 관찰에서 시작했다.

**0:30~1:20 — 앱 경험**

사용자는 포항 지도에서 장소를 발견하고 실제 방문을 인증한다. 방문한 구역은 점점 짙어지고 장소의 이모지를 얻는다. 이 경험은 프로필에 쌓이며 QR을 통해 옆 사람과 오프라인으로 교환할 수 있다.

**1:20~2:20 — 개발 과정**

지도 조각이 찌그러지는 문제를 하나의 좌표계로 해결했고, GPS 정확도가 낮을 때 잘못 저장되는 문제를 막았다. 네트워크 권한 제약 때문에 근거리 통신에서 QR로 pivot했다. 테스트 통과 후에도 실제 캡처가 달라 다시 UI 구조를 고쳤다.

**2:20~3:00 — 배운 점과 다음 단계**

기능 성공뿐 아니라 실패 상태와 검증 근거를 설계해야 사용자가 신뢰할 수 있다는 것을 배웠다. 다음에는 실제 러너를 대상으로 QR 교환이 대화 시작에 도움이 되는지 관찰하고 싶다.

## Challenge Evaluation

### Challenge Response에 얼마나 답했나?

포항 방문과 정체성 카드라는 두 경험을 연결해 자연스러운 대화 소재를 만들었다. 최대 4개의 HIG 화면 패턴 안에서 지도, 장소 sheet, 프로필/친구 목록, 편집·QR 흐름을 실제 기기에 빌드했다. 다만 “친밀감이 실제로 높아졌는가”는 앱 동작만으로 증명할 수 없으므로 러너 사용자 테스트가 더 필요하다.

### 다음에 확인할 것

- 친구 카드 교환 후 실제 대화가 시작됐는가?
- 어떤 장소 정보가 가장 대화 소재가 됐는가?
- 방문 보상이 동기 부여인지 장식인지?
- QR 교환 과정이 처음 사용하는 사람에게 충분히 설명되는가?

---

# GA 결과물 붙여넣기 문안

## GA: Hello, Xcode

> Xcode 프로젝트를 만들고 Simulator와 실제 iPhone에서 앱을 실행했다. 처음에는 Preview와 실제 기기의 safe area 차이 때문에 화면 비율이 달라졌고, 이후 Simulator 캡처와 device build를 별도 증거로 관리했다.

## GA: SwiftUI Layout

> `ZStack`으로 지도·pin·floating control·sheet의 깊이를 구성하고, 내부 정보는 `VStack`과 `HStack`으로 나눴다. 큰 `body` 하나로 시작했을 때 수정하기 어려워 Feature와 Component 단위로 분리했다.

## GA: State Management in SwiftUI

> 화면의 임시 값은 `@State`/`@Binding`, 여러 View가 공유하는 Feature 상태는 `@Observable`, 재실행 뒤에도 남아야 하는 데이터는 SwiftData에 저장했다. modal 전환은 여러 Bool 대신 하나의 route model로 관리했다.

## GA: How to Study SwiftUI with CBL

> 문법을 순서대로 외우기보다 지금 해결해야 하는 문제를 Guiding Question으로 만들고, 작은 테스트와 Preview로 API를 확인했다. 막힌 내용을 코드 실패, 화면 실패, 실제 기기 실패로 구분하니 무엇을 더 학습해야 하는지 명확해졌다.

## Final App Build

> iPhone 13 Pro 대상으로 signed build가 exit 0으로 완료됐다. Simulator 전체 XCTest와 실제 기기 focused XCTest도 통과했다. 단, build 성공을 GPS·카메라·햅틱 수동 검증 성공과 같은 의미로 기록하지 않았다.

---

# Foundation 전/후 나의 변화

## Foundation 전, 나는

### 나의 목표

Figma에서 만든 화면을 SwiftUI로 최대한 똑같이 만들고 싶었다. 일단 화면이 나오면 기능도 자연스럽게 붙을 것이라고 생각했다.

### 나의 스킬 상태

`Text`, `Button`, `VStack` 정도는 이해했지만 상태가 어디에 있어야 하는지 몰랐다. 화면이 커질수록 하나의 `body` 안에 코드를 계속 추가했고, 에러가 나면 해당 줄만 고치려 했다. Simulator build와 실제 기능 검증의 차이도 정확히 구분하지 못했다.

## Foundation을 거치며

### 디자인하면서 배운 것

Apple 앱의 모습을 가져오는 것보다 그 화면이 왜 그런 정보 위계를 갖는지 이해해야 했다. 지도는 탐색을 유지하고 sheet는 맥락 정보를 제공해야 했다. Liquid Glass도 모든 배경에 붙이는 장식이 아니라 control과 navigation 계층을 드러내는 재료였다.

### 코딩하면서 배운 것

View, Feature state, persistence를 분리했고 `@Observable`, repository protocol, SwiftData를 연결했다. GPS 입력은 정확도를 검사했고, QR payload는 크기·형식·버전·중복을 검증했다. 테스트가 통과해도 화면이 틀릴 수 있다는 것을 실제 캡처로 경험했다.

## Foundation 후, 나는

### 나의 목표

이제는 화면을 “똑같이 보이게” 만드는 것에서 끝나지 않고, 사용자가 실패했을 때도 다음 행동을 이해할 수 있는 경험을 만들고 싶다.

### 나의 스킬 상태

작은 View와 `@Observable` Feature의 책임을 나누고, SwiftData 저장 경계를 설계할 수 있다. CoreLocation, QR codec 같은 SwiftUI 밖의 기능도 상태로 변환해 UI에 연결할 수 있다. 아직 예시 없이 모든 구조를 설계하는 단계는 아니지만, 실패를 재현하고 근거를 찾아 수정하는 방법을 알게 됐다.

---

# 4L 회고

## 😍 Liked

처음으로 내가 만든 화면이 실제 iPhone에서 움직이는 순간이 가장 좋았다. 특히 지도에서 pin을 누르고 sheet가 올라오는 경험은 작은 변화에도 앱의 인상이 크게 달라져 재미있었다. Apple의 생태계가 왜 디테일을 중요하게 보는지도 직접 느꼈다.

## 📚 Learned

가장 크게 배운 것은 “돌아간다”와 “잘 동작한다”와 “좋은 경험이다”가 다르다는 점이다. 컴파일은 코드 형식을, XCTest는 상태와 데이터 계약을, 실제 캡처와 기기 조작은 사용자 경험을 검증했다. 또 기술 선택은 화려함보다 Challenge와 제약에 맞아야 한다는 것을 QR pivot을 통해 배웠다.

## 💦 Lacked

초반에는 레퍼런스를 충분히 분해하지 않고 크기와 spacing만 계속 바꿨다. 그래서 같은 화면을 여러 번 다시 만들었고 pin을 수정하다 새로운 시각 회귀도 만들었다. 실제 기기 확인을 더 일찍 했다면 시행착오를 줄일 수 있었다. CoreLocation과 SwiftData migration도 아직 스스로 깊게 설명하려면 더 공부가 필요하다.

## 🕯 Longed for

다음 Challenge에서는 첫날부터 디자인 token과 상태 흐름을 정리하고, 하루가 끝날 때마다 실제 기기 캡처를 남기고 싶다. 기능 구현이 끝난 뒤 한꺼번에 테스트하기보다 사용자 한두 명에게 중간 과정부터 보여 주고 싶다. 코드 작성뿐 아니라 어떤 가설을 검증했는지 더 꾸준히 기록하고 싶다.

---

# Feedback Space

## 실제로 받은 피드백

### “모달이 바닥에 붙어 있고 지도 앱처럼 중간까지 올라오지 않는다.”

고정 176pt/320pt 높이에서 화면의 40% detent로 변경했다. compact와 expanded를 반복할 수 있게 하고 지도와 sheet의 연결감을 다시 확인했다.

### “지도 배경이 화면 전체로 확장되지 않고 일부 지역만 보인다.”

처음에는 `aspect-fill`로 화면을 채웠지만 포항 외곽과 pin이 잘렸다. 확대와 pan을 추가하자 손을 뗄 때 지도가 튕기는 피드백이 생겼다. 최종적으로 전체 포항을 고정 `aspect-fit` 구도로 보여 주고 pin 선택만 유한 animation으로 표현했다.

### “내 카드와 친구 목록이 나뉘어 보이고 내 정보가 중복된다.”

expanded composition을 self header 1개와 friend rows로 고정했다. 별도 친구 section chrome을 제거하고 하나의 sheet surface에서 이어지게 했다.

### “거북이 위에 파도 이모지가 붙는 이유를 모르겠다.”

보상을 대표 avatar 위의 sticker로 표현한 판단이 사용자에게 의미를 전달하지 못했다. overlay를 제거하고 획득 보상 목록과 badge에서만 보여 주도록 수정했다.

### “pin이 레퍼런스와 다르고 방문 횟수가 쌓이는 느낌이 없다.”

직접 그린 분홍 원형과 ring/count badge를 제거하고, 레퍼런스에서 제공한 투명 PNG 하나로 교체했다. 방문 누적은 pin 장식이 아니라 해당 행정구역의 농도 변화로만 표현하며, 선택 시 제자리에서 짧게 scale된 뒤 상세 sheet가 열린다.

### “프로필 편집 화면의 구간이 너무 분리돼 있고 mode 전환도 어색하다.”

얼굴/팔레트 mode pill을 제거하고 큰 avatar, 배경색, 대표 이모지, 획득 보상, profile 입력을 하나의 연속 ScrollView로 연결했다.

## 피드백 이후 내가 바뀐 점

피드백을 받을 때 처음에는 “비슷하게 구현했는데 왜 다르다고 하지?”라는 생각이 들었다. 하지만 화면을 나란히 놓고 보니 사용자는 내부 코드가 아니라 연결감과 의미를 보고 있었다. 이후부터는 수정했다고 말하기 전에 실제 캡처를 먼저 확인했다.

---

# 최종 캡처 체크리스트

보드에는 코드만 넣기보다 `문제 → 수정 → 결과`가 한눈에 보이도록 아래 순서로 첨부한다.

1. **초기 지도 Before** — 조각이 찌그러지거나 일부만 보인 화면
2. **지도 좌표 코드** — `PohangMapCanvas.contentRect`, 실제 `(34, 15)` inset
3. **최종 지도 After** — 전체 포항 지도, 분홍 pin, 중간 sheet
4. **GPS 판정 코드** — `VisitProximityEvaluator` 7~27행
5. **방문 누적 코드** — `MapFeatureModel.visitCount`, `glassOpacity`
6. **Profile Before** — self card 중복/친구 section 분리 화면
7. **Profile After** — 하나의 sheet에서 self + friend rows
8. **Profile editor** — 큰 avatar부터 profile fields까지 연속 ScrollView
9. **QR validation 코드** — prefix, 2,048 byte, schema, stale 정책
10. **QR 생성/스캔 화면**
11. **Test Navigator** — 전체 XCTest 통과 화면
12. **실제 iPhone destination** — signed build 성공 화면

## 캡처 제목 예시

- “화면 크기에 따라 무너지던 지도를 하나의 좌표계로 통일”
- “GPS 권한 성공과 방문 성공을 분리한 상태 설계”
- “네트워크 제약 때문에 Multipeer에서 QR로 Pivot”
- “테스트는 통과했지만 화면은 틀렸다 — 실제 캡처로 발견한 pin 회귀”
- “중복 self card를 단일 source of truth로 해결”

---

# Guiding Resources

- [Apple — SwiftUI](https://developer.apple.com/documentation/swiftui)
- [Apple — Observation](https://developer.apple.com/documentation/observation)
- [Apple — SwiftData](https://developer.apple.com/documentation/swiftdata)
- [Apple — Core Location](https://developer.apple.com/documentation/corelocation)
- [Apple HIG — Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets)
- [Apple HIG — Motion](https://developer.apple.com/design/human-interface-guidelines/motion)

---

# 포트폴리오용 마무리 문단

이번 Challenge에서 나는 SwiftUI 화면을 만드는 것보다 상태와 실패를 설계하는 데 더 많은 시간이 필요하다는 것을 배웠다. 지도 좌표, GPS 정확도, modal 전환, SwiftData 저장, QR validation은 각각 따로 보였지만 사용자에게는 하나의 흐름이었다. 특히 테스트가 통과한 뒤에도 레퍼런스와 다른 화면을 여러 번 발견하면서, 자동 검증과 시각 검증을 분리해 기록하게 됐다. 아직 실제 러너의 친밀감 변화까지 증명하지는 못했지만, 오프라인 환경에서 방문 경험과 정체성 카드를 연결하는 Challenge Response를 실제 iPhone에서 실행할 수 있는 형태로 만들었다.
