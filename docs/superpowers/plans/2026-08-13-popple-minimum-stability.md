# Popple Minimum Stability Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove four known test warnings without changing runtime behavior, then prove Popple launches repeatedly and builds for an iPhone.

**Architecture:** Restrict source edits to XCTest call-site isolation and obsolete `try` syntax. Treat launch, persistence startup, offline configuration, bundle metadata, and signing as verification-only boundaries.

**Tech Stack:** Swift 6, XCTest, SwiftUI, SwiftData, CoreLocation, AVFoundation, Xcode 26

## Global Constraints

- Do not change production Swift files, UI, animation, data models, or repositories.
- Keep `applepie-card-v1:` for offline QR backward compatibility.
- Add no framework, package, network call, or new permission.
- Keep bundle ID `academy.popple`, deployment target iOS 26.0, and team `M63YMWAA5V`.

---

### Task 1: Remove known XCTest warnings

**Files:**
- Modify: `PoppleTests/FeatureModelTests.swift`
- Modify: `PoppleTests/QRExchangeTests.swift`

**Interfaces:**
- Consumes: `EmojiAvatarView.featuredSticker` on MainActor and synchronous `QRExchangeViewModel.confirmSave()`.
- Produces: Equivalent assertions with no actor-isolation or unnecessary-try warnings.

- [ ] **Step 1: Capture warning RED**

Run focused `FeatureModelTests` and `QRExchangeTests`; require the four known warning messages to appear.

- [ ] **Step 2: Apply minimal test-only changes**

Mark the two avatar tests `@MainActor` so their assertions execute in the view's isolation domain. Remove `throws` and `try` from the two synchronous success-path QR tests.

- [ ] **Step 3: Verify warning GREEN**

Run the same focused tests, save the log, and assert the four warning patterns no longer occur.

### Task 2: Verify repeat-launch and delivery stability

**Files:**
- Verify only: `Popple.xcodeproj`
- Verify only: `/tmp/PoppleStability*/`

**Interfaces:**
- Consumes: Existing Popple app, SwiftData container, app icon, signing configuration, QR/GPS permission descriptions.
- Produces: XCTest result count, signed device app, repeated Simulator process state, and bundle metadata evidence.

- [ ] **Step 1: Run full XCTest suite**

Run all tests on iPhone 17 Pro Simulator and require failed tests 0.

- [ ] **Step 2: Build and cold-launch twice**

Build for Simulator, erase the installed Popple app, install it, launch once, terminate it, and launch again. Confirm `launchctl print` reports an active `academy.popple` process after each launch.

- [ ] **Step 3: Verify offline and bundle boundaries**

Search active compiled target sources for `URLSession`, `http://`, and `https://`; allow none. Inspect the built Info.plist for bundle ID, display name, AppIcon, camera description, and location description.

- [ ] **Step 4: Build signed iPhone product**

Build `generic/platform=iOS` with the existing team and require exit status 0. Inspect `codesign` for identifier `academy.popple` and team `M63YMWAA5V`.

- [ ] **Step 5: Commit**

Stage only the two test files and this plan, verify `git diff --cached --check`, and commit the stability pass.
