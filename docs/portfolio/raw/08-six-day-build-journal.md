# ApplePie 6-Day Build Journal

Challenge Response: 포항에서의 방문 경험과 개인 정체성 카드를 통해 아카데미 러너의 자연스러운 만남을 돕는다.

## Day 1 — 기준선과 문제 정의

- 문제: 기존 화면은 지도·프로필·친구 카드가 서로 다른 흐름으로 보였다.
- 결정: Apple Maps형 persistent sheet, self card 1개 + 친구 목록, 오프라인 SwiftData/CoreLocation을 유지했다.
- 코드: `ProfileSheetRouteModel`, 공통 `PressFeedbackButtonStyle`의 경계를 정리했다.
- 배운 점: 화면 수보다 상태의 단일 source of truth가 전환 품질을 좌우한다.

## Day 2 — 포항 지도와 좌표계

- 문제: 조립된 지도 조각이 뭉개지고 핀·행정구역 mask가 서로 어긋났다.
- 해결: Keynote 누끼 지도 asset을 기준으로 `ZoomablePohangMapView`와 1~3배 `MagnifyGesture`/pan을 추가했다.
- 검증: 완성 지도 asset, zoom clamp, 실제 content inset 좌표를 XCTest로 고정했다.

## Day 3 — 모달과 프로필 흐름

- 문제: 모달을 내린 뒤 다시 올라오지 않고, self card가 중복 표시됐다.
- 해결: dismiss 불가 persistent sheet 안에서 compact/expanded detent를 관리하고, self card를 한 번만 렌더링한 뒤 친구를 나열했다.
- 검증: profile/place 동시 표시 금지와 route 복귀 테스트를 작성했다.

## Day 4 — GPS, 방문 판정, 상호작용

- 문제: GPS 상태가 화면에 설명되지 않고 터치 피드백이 일관되지 않았다.
- 해결: 오프라인 CoreLocation 좌표와 100m 판정을 사용하며, 수평 정확도 0 이하 또는 100m 초과 위치는 저장하지 않는다. GPS capsule, finite pin pulse, Reduce Motion 대체를 추가했다.
- 배운 점: 위치 권한 성공과 방문 인증 성공은 별도 상태여야 한다.

## Day 5 — 정체성 편집, 보상, QR

- 문제: 프로필 편집·보상·QR 전송이 성공처럼 보이지만 저장 실패를 표현하지 못할 위험이 있었다.
- 해결: 색상/아바타/스티커 편집, 장소별 reward asset, QR 검증·중복 방지·저장 오류 상태를 연결했다. reward 저장 실패 시 성공 overlay 대신 재시도 상태를 보여준다.
- 제약: 핵심 기능은 네트워크 없이 동작하며 QR 교환은 기기 카메라/로컬 입력 검증이 필요하다.

## Day 6 — 무결성 검증과 회고

- 자동 결과: iPhone 17 Pro Simulator 전체 109 tests/0 failures, iPhone 13 Pro signed build exit 0, focused 98 tests/0 failures.
- 추가 수정: 지도 PNG의 실제 투명 여백 `(34, 15)`을 공통 `contentRect`로 사용해 확대·mask·핀 정합을 맞췄다.
- 아직 사람이 확인할 것: 현장 GPS 오차, 햅틱, 실제 카메라 QR, 비행기 모드, Dynamic Type/Reduce Motion 화면 캡처.
- 회고: 가장 큰 학습은 ‘예쁜 화면’보다 실패 상태와 저장 경계를 먼저 설계해야 실제 기기에서 신뢰할 수 있다는 점이다.

## 다음 학습 질문

실제 iPhone에서 GPS 오차와 QR 카메라 흐름을 기록할 때, 어떤 화면 캡처와 로그를 남겨야 사용자의 성공/실패 경험을 증명할 수 있을까?

## Day 6 보강 — 레퍼런스 클론 검증

새 레퍼런스를 기준으로 기존 기능을 다시 대조했다. 지도는 화면 전체를 채우고 Apple Maps형 compact/expanded sheet를 반복할 수 있도록 정리했다. 프로필 편집은 노란색 배경, 큰 원형 미리보기, 색상 pill, 이모지 검색/grid로 재구성했다. QR은 큰 카드 중심 레이아웃과 생성·스캔·검증·저장·실패 상태를 분리했다.

통합 결과는 `cca9555`, `2612e10`, `4525d3b`에 기록되어 있으며, 전체 XCTest exit 0과 Simulator build exit 0을 확인했다. 실제 카메라 QR과 촉각 피드백은 여전히 기기 수동 검증 항목이다.

### 레퍼런스 재분석으로 바뀐 결정

크기만 키우는 접근으로는 Apple Messages 아바타 편집 화면과 같아지지 않았다. 레퍼런스를 다시 분해해 보니 첫 화면의 4열은 서로 다른 이모지가 아니라 같은 캐릭터에 다른 배경색을 적용한 제안이었다. 이에 초기 화면을 `큰 아바타 → emoji/color pill → 제안 4열`로 재구성하고, 이모지 검색은 별도 선택 상태에서만 보이도록 분리했다. 최신 전체 XCTest와 iPhone 13 Pro signed build는 모두 exit 0이다.

### 실제 기기 캡처 기반 최종 재구성

실기기 화면을 레퍼런스와 나란히 비교하자 자동 테스트로는 발견할 수 없는 문제가 보였다. Profile sheet의 self header와 friend list가 별도 카드처럼 격리됐고, reward emoji가 avatar 위에 sticker로 중첩됐으며, pin은 방문 횟수를 표현하지 못했다. 첫 pin 재설계는 stem path가 과도해 주황색 역삼각형처럼 보이는 새 회귀도 만들었다.

이를 단일 edge-to-edge profile surface, 연속 friend rows, reward badge 전용 표시, 연속 avatar editor, 방문 횟수 ring/badge, 분홍 원형+짧은 stem pin으로 다시 구성했다. `UIInputViewController`는 시스템 Emoji keyboard 호출 API가 아니라 custom keyboard extension용이므로, emoji 입력은 일반 TextField와 추천 fallback으로 구현했다. 이 과정은 ‘컴파일 성공’과 ‘의도한 화면 성공’이 다르며 실제 캡처 검증이 필요하다는 학습으로 남겼다.
