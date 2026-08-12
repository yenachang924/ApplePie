# Place Sheet and Map Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 레퍼런스와 같은 large place sheet, 최소 profile sheet 복귀, 포항 glass map, 안정적인 gesture·pin feedback을 구현한다.

**Architecture:** Route model은 sheet 간 presentation 순서만 관리하고, map interaction model은 사용자 transform만 관리한다. Place sheet, profile sheet, map visual은 각자의 presentation policy를 pure value/test로 노출한다.

**Tech Stack:** Swift 6, SwiftUI iOS 26, Observation, XCTest.

## Global Constraints

- Runtime network 0; CoreLocation은 offline GPS로 유지.
- 4 screen 제한, SwiftData, QR 저장 경계 불변.
- `apple.logo`는 SF Symbol 원형을 변형하지 않음.
- Reduce Motion 대응.

---

### Task 1: Place Sheet and Profile Return

**Files:**
- Modify: `ApplePie/Features/MapFeature/PlaceDetailSheet.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapView.swift`
- Modify: `ApplePie/Features/Profile/ProfileSheetRouteModel.swift`
- Modify: `ApplePie/Features/Profile/ProfileSheetView.swift`
- Modify: `ApplePie/Features/Profile/ProfilePresets.swift`
- Test: `ApplePieTests/FeatureModelTests.swift`
- Test: `ApplePieTests/MapFeature/MapFeatureTests.swift`

- [ ] RED: initial large detent, 104pt minimum return, X-collapse, `apple.logo`, no bottom separator policy tests.
- [ ] GREEN: centered large detail composition and deterministic profile-minimum route.
- [ ] Run focused Feature/Map tests.
- [ ] Commit.

### Task 2: Map Fit, Glass Texture, and Stable Pin Selection

**Files:**
- Modify: `ApplePie/Features/MapFeature/PohangGeographicContext.swift`
- Modify: `ApplePie/Features/MapFeature/MapInteractionModel.swift`
- Modify: `ApplePie/Features/MapFeature/ZoomablePohangMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangDistrictMapView.swift`
- Modify: `ApplePie/Features/MapFeature/PohangMapPinView.swift`
- Test: `ApplePieTests/MapFeature/MapFeatureTests.swift`

- [ ] RED: initial whole-Pohang fit, no gesture recenter, selected pin persistent scale, unified glass texture tests.
- [ ] GREEN: single whole-map glass overlay and user-owned transform.
- [ ] Run focused Map tests.
- [ ] Commit.

### Task 3: Integration and Evidence

**Files:**
- Modify: `docs/portfolio/CBL-ACT-EC3-board-ready.md`

- [ ] Run all Simulator tests.
- [ ] Run signed iPhone build.
- [ ] Manually verify sheet/pin/map flow and capture evidence when Simulator is available.
- [ ] Record troubleshooting and commit.
