# Task 3 report — Offline geographic context canvas and smooth map focus

Date: 2026-08-13

## Problem and cause

The interactive map previously treated `pohang-map-complete` as the entire gesture canvas. That left no real geographic context outside Pohang, made route-driven focus an implicit side effect of the sheet callback, and split bounds correction across gesture code. A selected place also opened its detail without first ensuring the pin remained visible above the profile sheet.

## RED

- Added focus and pending-focus cancellation tests first.
- Focused `MapFeatureTests` failed with exit 65 because `PohangGeographicContext` and `MapInteractionModel` did not exist. This was the expected RED failure.
- Added deterministic focus, double-tap toggle, selected-pin scale preservation, embedded aspect-ratio, and bundled JSON coverage before final verification.

## GREEN implementation

- `PohangGeographicContext` owns the portrait context geometry, exact-aspect Pohang rect, safe visible rect, and deterministic browse-mode transforms.
- `MapInteractionModel` owns the transform, pending automatic focus, one-time gesture cancellation, one-time end clamp, double-tap toggle, and minimum-offset selected-pin reveal.
- `PohangContextBackdrop` decodes the bundled JSON once and draws low-saturation content with SwiftUI `Canvas`; it has no `.glassEffect`.
- `ZoomablePohangMapView` places the unchanged complete map, district masks, and pins together inside the context rect. Their local coordinate system remains unchanged.
- `PohangMapView` observes the Task 2 coordinator's `mapBrowseMode`, applies one 0.5-second spring per route change, and retains the model across place-detail dismissal.

## Source and license

Natural Earth Admin 0 – Countries 1:10m v5.1.1, public domain. Archive SHA-256, source URLs, crop bounds, simplification algorithm, normalization, and output statistics are recorded in `docs/portfolio/raw/10-fluid-pohang-validation.md`. Runtime network use is zero.

## Verification

- Baseline: 45 focused Map tests, 0 failures.
- RED: exit 65, expected missing production symbols.
- GREEN: focused Map tests exit 0 after implementation (existing unrelated Swift concurrency / unnecessary `try` warnings only).
- Final focused tests and Simulator build: recorded in the commit handoff.
- Project signing settings were not changed.

## Concerns and manual / PPT capture

- The context silhouette is derived from official Natural Earth data, but final aesthetic placement is intentionally subdued and should be judged on the target presentation display.
- Simulator visual capture was attempted only after test/build verification. Any unavailable state or screenshots are recorded in the handoff rather than inferred.
- Suggested PPT evidence: compact state showing Pohang plus southeast coastline; mapFocused state showing increased scale and safe-sheet centering; pan state showing the wider offline context while pins/districts stay aligned.
