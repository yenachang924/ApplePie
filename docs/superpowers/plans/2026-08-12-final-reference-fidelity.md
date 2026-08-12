# Final Reference Fidelity Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task.

**Goal:** 실제 기기 캡처에서 발견된 profile sheet, avatar editor, map pin, visit accumulation, place sheet의 구조적 차이를 제거한다.

**Architecture:** 기존 SwiftData/CoreLocation/QR 도메인은 유지한다. Profile presentation, avatar editor, map pin presentation을 독립 UI 단위로 수정하며 `MapFeatureModel.visitCount(for:)`만 pin renderer에 전달한다. Reward는 avatar overlay가 아니라 독립 collection으로만 표현한다.

**Tech Stack:** SwiftUI, SwiftData, CoreLocation, iOS 26 `glassEffect`, XCTest.

## Global Constraints

- 네트워크를 추가하지 않는다.
- GPS 100m 판정과 방문 저장 흐름을 변경하지 않는다.
- QR payload와 친구 저장 흐름을 변경하지 않는다.
- 공개되지 않은 Emoji keyboard 강제 전환 API를 사용하지 않는다.
- Reduce Motion과 44pt 최소 hit target을 유지한다.

### Task 1: Unified profile sheet

- Profile sheet를 하나의 edge-to-edge glass surface로 만든다.
- compact/expanded header가 동일한 layout identity를 사용하게 한다.
- expanded에서 self header 뒤에 friend rows가 즉시 이어지게 하고 별도 `친구` section chrome을 제거한다.
- avatar의 featured reward overlay를 제거하고 reward는 badge row에만 표시한다.
- QR/edit control 위치를 reference와 정렬한다.
- RED/GREEN focused tests 후 commit한다.

### Task 2: Continuous avatar editor

- 얼굴/팔레트 모드 전환을 제거한다.
- 큰 avatar, 배경색, 대표 이모지, 획득 보상, profile fields를 하나의 연속 ScrollView에 둔다.
- 원형 선택 checkmark overlay를 제거하고 stroke만 사용한다.
- emoji input TextField와 추천 fallback을 제공한다.
- section card background를 제거하고 iOS 26 glass는 control에만 사용한다.
- RED/GREEN focused tests 후 commit한다.

### Task 3: Map pins and place transition

- Apple Maps형 stem pin silhouette를 구현한다.
- visitCount를 pin에 전달해 layered ring/count badge를 표시한다.
- 선택 시 finite lift/wiggle spring을 실행한다.
- pan gesture와 pin tap priority를 조정한다.
- place sheet를 하나의 edge-to-edge glass surface로 정리한다.
- RED/GREEN MapFeature tests 후 commit한다.

### Task 4: Integration and evidence

- 실제 Simulator capture를 reference와 비교한다.
- 전체 XCTest, Simulator build, iPhone 13 Pro signed build를 한 번 실행한다.
- 6-Day journal과 validation 문서에 root cause, 해결, 미검증 항목을 기록한다.

