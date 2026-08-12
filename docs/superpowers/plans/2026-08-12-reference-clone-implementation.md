# Reference Clone Visual Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task.

**Goal:** 레퍼런스 이미지와 동일한 정보 위계로 지도, 프로필 편집, QR 화면을 재구성하되 기존 오프라인 기능을 보존한다.

**Architecture:** 기존 `MapFeatureModel`, `ProfileFeatureModel`, `QRCardCodec`를 source of truth로 유지한다. 각 화면은 시각 전용 하위 View와 레이아웃 상수로 분리하며, Root의 저장·GPS·QR 경계는 수정하지 않는다.

**Tech Stack:** SwiftUI, SwiftData, CoreLocation, Core Image QR, iOS 26 Liquid Glass with availability fallback.

## Global Constraints

- 네트워크 없이 지도·프로필·QR 핵심 흐름이 동작해야 한다.
- iOS 26 API를 우선 사용하고 deprecated API는 추가하지 않는다.
- 기존 GPS 100m 판정, SwiftData 저장, QR payload 검증을 유지한다.
- 터치 피드백은 44pt hit target과 Reduce Motion을 지원한다.
- 레퍼런스의 지도 전체 배경, Apple Maps형 sheet, 노란 프로필 편집 화면, 큰 QR 카드 위계를 따른다.

### Task 1: Apple Maps형 전체 지도와 장소 sheet

**Files:**
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/ZoomablePohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PlaceDetailSheet.swift`
- Modify: `ApplePieTests/MapFeature/MapFeatureTests.swift`

**Interfaces:** 기존 `MapFeatureModel`, `PohangMapCanvas`, `selectedPlace`를 사용하며 GPS·방문 저장 API는 변경하지 않는다.

- [x] 기준 테스트: 전체 safe-area 지도, compact/expanded sheet 재진입, self card 1개를 검증한다.
- [x] 지도는 `ignoresSafeArea()` 배경과 확대 가능한 canvas를 유지하고, GPS 버튼을 trailing 상단에 둔다.
- [x] sheet는 Apple Maps처럼 중간 detent에서 시작하고 drag로 expanded detent로 전환한다.
- [x] 장소 sheet와 프로필 sheet의 route를 하나의 source of truth로 연결한다.
- [x] MapFeature focused test와 simulator build를 실행한다.

### Task 2: 레퍼런스형 프로필 편집 화면

**Files:**
- Modify: `ApplePie/Features/Profile/ProfileEditorView.swift`
- Modify: `ApplePie/Features/Profile/EmojiAvatarView.swift`
- Modify: `ApplePieTests/FeatureModelTests.swift`

**Interfaces:** `ProfileFeatureModel`의 draft/commit과 SwiftData persistence를 그대로 사용한다.

- [x] 노란색 전체 배경, 상단 취소/선택 버튼, 중앙 원형 아바타를 배치한다.
- [x] 배경색 선택과 이모지 선택을 레퍼런스처럼 원형 grid로 표현한다.
- [x] 검색 입력과 추천 이모지 영역을 추가하되 선택 결과는 기존 draft에만 반영한다.
- [x] 저장 성공·실패 상태와 Reduce Motion을 보존한다.
- [x] FeatureModel focused test와 build를 실행한다.

### Task 3: Apple 스타일 QR 화면과 통합 검증

**Files:**
- Modify: `ApplePie/Features/QRExchange/QRExchangeView.swift`
- Modify: `ApplePie/Features/QRExchange/QRScannerView.swift`
- Modify: `ApplePieTests/QRExchangeTests.swift`
- Create: `docs/portfolio/raw/09-reference-clone-validation.md`

**Interfaces:** `QRCardPayload`, `QRCardCodec`, 기존 offline scanner/save 경계를 유지한다.

- [x] QR 생성 화면을 큰 중앙 QR 카드와 설명/공유 액션 위계로 재배치한다.
- [x] scanning, validating, saved, failed 상태를 화면에 명시한다.
- [x] 카메라 권한 거절과 잘못된 payload가 성공처럼 보이지 않는지 자동 검증한다.
- [ ] 전체 XCTest, simulator build, iPhone signed build를 실행한다. (XCTest/Simulator 완료, 최신 변경의 signed device build 미실행)
- [x] 레퍼런스 대비 변경점과 미검증 항목을 포트폴리오 아티클로 기록한다.
