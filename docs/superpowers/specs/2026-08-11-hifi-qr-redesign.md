# ApplePie Hi-Fi 및 오프라인 QR 교환 재설계

## 목표

기존 위치 판정, SwiftData 저장, 프로필 상태 구조를 유지하면서 새 Hi-Fi에 맞게 지도, 장소 획득, 프로필, 카드 목록을 재구성한다. 친구 카드 교환은 네트워크 없이 QR 생성과 카메라 스캔으로 동작한다.

## 범위

- 로컬 포항 지도 이미지와 5개 임시 핀
- 우측 상단 GPS 버튼과 페이지 전환 없는 위치 상태 capsule
- 내연산 12폭포 장소 상세 sheet
- 100m GPS 인증과 장소 보상 획득
- emoji 및 배경색 기반 프로필 편집
- 축소/확장 프로필 sheet와 친구 카드 목록
- QR 프로필 생성, 스캔, 검증, SwiftData 저장
- 주요 상태 전환 애니메이션과 햅틱
- 프로젝트 deployment target을 iOS 26.0으로 정렬

## 제외 범위

- 인터넷 요청과 원격 서버
- MultipeerConnectivity 및 Network 기반 전송
- GPS 좌표와 방문 이력의 QR 전송
- 공개 API가 없는 Apple Memoji 편집기 복제
- 실제 장소 5개의 최종 좌표와 최종 카피 확정

## 디자인 원칙

첨부된 Hi-Fi의 화면 위계, 배치, 지도 핀, 색상 대비, sheet 구성을 최대한 재현한다. 시스템 권한 화면과 카메라 스캐너처럼 앱이 통제할 수 없는 UI는 Apple 표준을 따른다. Figma 수치와 원본 Asset이 제공되면 추측값을 교체한다.

디자인 수정값은 다음 파일로 분리한다.

- `AppDesignTokens.swift`: 색상, 간격, radius, sheet 높이, 애니메이션 시간
- `PohangPlaceCatalog.swift`: 장소 텍스트, 좌표, 지도 위치, 보상 Asset
- `ProfilePresets.swift`: emoji, 배경색, 기본 프로필 카피

## 지도 및 장소 흐름

`PohangMapView`는 로컬 지도 Asset을 전체 배경으로 표시한다. 5개 핀은 장소별 고유 `placeID`, 행정구역 누적용 `districtID`, 화면 비율 좌표를 갖는다.

사용자가 핀을 선택하면 `PlaceDetailSheet`가 나타난다. GPS 버튼은 위치 갱신만 담당하며, 실제 방문 인증은 장소 sheet의 버튼으로 수행한다. 인증 성공 조건은 선택 장소 좌표로부터 100m 이내다.

```text
idle -> locating -> located
pin selected -> place detail -> verifying
verifying -> outside radius | denied | failed | acquired
acquired -> visit saved -> district opacity updated -> reward overlay
```

장소 보상은 장소별 최초 한 번만 획득한다. 방문 기록은 인증할 때마다 추가하여 행정구역의 시각적 농도를 누적한다.

## 프로필 흐름

프로필은 emoji와 원형 gradient 배경으로 구성한다. 축소 sheet에는 본인 프로필을 표시하고, 확장 sheet에는 본인 카드와 저장된 친구 카드 목록을 표시한다.

프로필을 선택하면 상세 화면, 편집 버튼을 선택하면 전체 화면 편집기를 연다. 편집기는 닉네임, 소개, emoji, 배경색, 획득한 장소 보상을 다룬다. 취소 시 원본을 유지하고 확인 시 SwiftData에 저장한다.

기존 hair/headband 필드는 이번 iteration에서 삭제하지 않고 schema 호환용으로 유지한다. 새 UI에서는 표시하거나 수정하지 않으며 새 QR payload에도 포함하지 않는다. emoji, 배경색, 소개, 획득 보상 필드는 additive migration으로 추가한다.

## QR 교환 흐름

프로필 sheet의 파란 전송 버튼은 `QRExchangeSheet`를 연다. 사용자는 `내 QR 표시`와 `친구 QR 스캔` 중 하나를 선택한다. 양방향 교환은 두 사용자가 서로의 QR을 한 번씩 스캔한다.

QR 생성에는 CoreImage, 스캔에는 VisionKit `DataScannerViewController`를 사용한다. 모든 인코딩, 스캔, 검증, 저장은 기기 안에서 처리한다.

```text
schemaVersion
profileID
nickname
introduction
avatarEmoji
backgroundColorHex
earnedEmojiIDs
updatedAt
```

payload에는 `applepie-card-v1` 식별자를 포함한다. 디코더는 payload 크기, schema version, UUID, 문자열 길이, HEX 색상, emoji ID allow-list를 검증한다. 동일 `profileID`는 새 카드 삽입 대신 갱신한다.

카메라 권한이 없거나 스캐너를 지원하지 않는 기기에서는 원인을 설명하고 설정 이동 또는 취소를 제공한다. 스캔 성공 후 카드 미리보기를 보여주며 사용자가 `친구로 추가`를 선택해야 저장한다.

## 애니메이션과 피드백

- 핀: 선택 시 scale 및 pulse
- GPS: 위치 확인 중 SF Symbol pulse/variable color
- 장소 sheet: 시스템 detent
- 획득: reward scale/fade, 행정구역 opacity, 성공 햅틱
- 프로필: 아바타 확대 전환, emoji 교체, 배경색 smooth transition
- QR: 스캔 프레임, 카드 미리보기, 저장 완료 checkmark

무한 애니메이션은 위치 확인이나 스캔처럼 진행 중인 상태에서만 사용한다. Reduce Motion에서는 단순 opacity 전환으로 대체한다.

## 데이터와 책임 경계

- MapFeature: 위치, 핀, 방문 인증, 장소 획득 UI
- ProfileFeature: 본인 프로필, 친구 카드, 편집 UI
- QRExchangeFeature: payload, QR 생성, 스캔, 검증
- Persistence: SwiftData 저장과 조회
- App 통합 계층: Feature 연결과 sheet presentation

공통 SwiftData 모델과 Xcode 프로젝트 설정은 통합 담당만 수정한다. Feature 작업자는 자신의 폴더만 수정한다.

## 오류 처리

- 위치 권한 거부: 인증 비활성화와 안내
- 반경 밖: 현재 거리와 100m 조건 안내
- 카메라 권한 거부: 스캔 중지와 설정 안내
- 잘못된 QR: 저장하지 않고 ApplePie 카드가 아님을 표시
- 중복 카드: 최신 `updatedAt` 기준으로 갱신
- 저장 실패: 완료 애니메이션을 표시하지 않고 재시도 제공

## 검증

### 자동 테스트

- 99m, 100m, 101m 방문 판정
- 5개 핀 고유 ID
- 방문 누적과 최초 보상 획득
- QR encode/decode round trip
- QR 크기, version, 문자열, 색상, emoji 검증
- 동일 profileID 갱신
- 프로필 편집 취소와 저장

### Simulator

- iPhone 17 Pro 기준 Hi-Fi 비교
- GPX 또는 Custom Location으로 GPS 상태 확인
- QR 생성과 정적 QR decode 테스트
- Dynamic Type와 Reduce Motion

### 실제 iPhone

- 위치 권한과 내연산 임시 좌표 인증
- 카메라 최초 권한
- 두 기기에서 상호 QR 스캔
- 오프라인 또는 비행기 모드에서 QR 교환
- SwiftData 재실행 복원
- 햅틱과 애니메이션

## Agent 실행 순서

1. 기반 담당: Design Token, Place Catalog, Profile Preset, 공통 schema
2. 병렬 지도 담당: MapFeature만 수정
3. 병렬 프로필 담당: ProfileFeature만 수정
4. 병렬 QR 담당: QRExchangeFeature만 수정
5. 통합 담당: SwiftData migration, RootView, Xcode 권한, 병합과 전체 검증

각 Agent는 별도 worktree와 branch를 사용한다. `sol`은 사용하지 않으며 기반/지도/QR은 `gpt-5.6-terra`, 반복 UI는 `gpt-5.6-luna`, 통합은 `gpt-5.6-terra high`를 사용한다.

## 예상 작업량

- Asset 및 Token: 3~6시간
- 지도, GPS, 획득: 12~19시간
- 프로필 및 편집기: 12~19시간
- QR 생성, 스캔, 저장: 8~14시간
- 통합 및 실기기 검증: 8~13시간

병렬 진행 시 Asset 준비 후 약 20~32시간을 예상한다. 행정구역 mask 제작이 필요하면 4~8시간이 추가될 수 있다.

## 성공 조건

- iOS 26 iPhone에서 새 Hi-Fi의 네 화면이 동작한다.
- 지도, 방문 인증, 프로필 편집, QR 카드 교환이 인터넷 없이 동작한다.
- QR로 전달한 카드가 SwiftData에 저장되고 재실행 후 복원된다.
- 자동 테스트와 Simulator build가 통과한다.
- QR 스캔, GPS, 햅틱은 실제 iPhone에서 검증된다.
