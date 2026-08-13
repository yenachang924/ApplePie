# Popple Rename Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rename the active iOS app, Xcode project, target, scheme, Swift module, source/test folders, and user-facing copy from ApplePie to Popple while preserving historical documentation and registering the supplied Light/Dark app icons.

**Architecture:** `Project.yml` remains the source of truth and XcodeGen regenerates `Popple.xcodeproj` after filesystem paths and module imports are renamed. Runtime behavior, SwiftData schemas, offline QR payload compatibility, and historical presentation files remain unchanged.

**Tech Stack:** Swift 6, SwiftUI, SwiftData, XcodeGen, XCTest, Asset Catalog, iOS 26

## Global Constraints

- Keep every core feature offline-first.
- Preserve the six existing user-edited asset metadata files exactly.
- Keep the repository root and historical `docs/` references named ApplePie.
- Use display name, product, target, scheme, and module name `Popple`.
- Use bundle identifiers `academy.popple` and `academy.popple.tests`.
- Preserve QR payload prefix `applepie-card-v1:` so existing offline cards remain readable.
- Keep the iOS deployment target at 26.0 and signing team `M63YMWAA5V`.

---

### Task 1: Rename active project structure

**Files:**
- Rename: `ApplePie/` → `Popple/`
- Rename: `ApplePieTests/` → `PoppleTests/`
- Rename: `ApplePie.xcodeproj/` → `Popple.xcodeproj/`
- Rename: `Popple/App/ApplePieApp.swift` → `Popple/App/PoppleApp.swift`
- Rename: `PoppleTests/ApplePieTests.swift` → `PoppleTests/PoppleTests.swift`
- Modify: `Project.yml`

**Interfaces:**
- Consumes: Existing Swift sources, tests, signing configuration, and app icon asset catalog.
- Produces: `Popple` app and `PoppleTests` XCTest module referenced by `Project.yml`.

- [ ] **Step 1: Verify RED**

Run the structural assertions for `Popple/`, `PoppleTests/`, `Popple.xcodeproj`, `PoppleApp.swift`, and `Popple.xcscheme` and confirm exit status 1.

- [ ] **Step 2: Rename paths and configuration**

Move the active source/test/project paths with `git mv`; update `Project.yml` names, paths, bundle identifiers, display name, permission copy, app icon name, and signing team.

- [ ] **Step 3: Regenerate the Xcode project**

Run `xcodegen generate --spec Project.yml` and verify `Popple.xcodeproj/xcshareddata/xcschemes/Popple.xcscheme` exists.

### Task 2: Rename active module and user-facing copy

**Files:**
- Modify: `Popple/App/PoppleApp.swift`
- Modify: `PoppleTests/**/*.swift`
- Modify: `Popple/Features/QRExchange/QRExchangeView.swift`
- Modify: `Popple/Features/QRExchange/QRScannerView.swift`

**Interfaces:**
- Consumes: `Popple` target/module produced by Task 1.
- Produces: Compiling `@testable import Popple` tests and Popple-branded QR UI.

- [ ] **Step 1: Update Swift symbols and imports**

Rename the app entry type and test class/file; update every active test import to `Popple`.

- [ ] **Step 2: Update visible copy without breaking payloads**

Change QR share and scanner guidance from ApplePie to Popple, but retain `QRCardCodec.prefix = "applepie-card-v1:"` for backward compatibility.

- [ ] **Step 3: Verify stale active names are absent**

Search `Popple/`, `PoppleTests/`, `Project.yml`, and `Popple.xcodeproj` for `ApplePie|applepie`, allowing only the legacy QR prefix and excluded PeerFeature implementation.

### Task 3: Verify app icon, tests, and device build

**Files:**
- Verify: `Popple/Assets.xcassets/AppIcon.appiconset/Contents.json`
- Verify: `Popple/Assets.xcassets/AppIcon.appiconset/AppIcon-Light.png`
- Verify: `Popple/Assets.xcassets/AppIcon.appiconset/AppIcon-Dark.png`

**Interfaces:**
- Consumes: Completed Popple project and supplied 1024×1024 Light/Dark icon renditions.
- Produces: Tested Simulator app and signed generic iPhone build.

- [ ] **Step 1: Validate structure and icon assets**

Check PNG dimensions/alpha, parse `Contents.json`, and inspect the compiled asset catalog for Light and Dark renditions.

- [ ] **Step 2: Run the complete test suite**

Run `xcodebuild test -project Popple.xcodeproj -scheme Popple -destination 'platform=iOS Simulator,name=iPhone 17 Pro'` and require zero failures.

- [ ] **Step 3: Build for an iPhone**

Run a signed generic iOS build with the existing team and require exit status 0.

- [ ] **Step 4: Commit the verified rename**

Review the complete staged diff, preserve the six user asset edits, and commit the Popple rename and icon registration together.
