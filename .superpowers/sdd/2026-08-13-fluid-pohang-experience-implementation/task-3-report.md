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
- Simulator visual capture was not run in Task 3 and is explicitly deferred to Task 8 integration capture.
- Suggested PPT evidence: compact state showing Pohang plus southeast coastline; mapFocused state showing increased scale and safe-sheet centering; pan state showing the wider offline context while pins/districts stay aligned.

## Fix round 1

### Root causes

- Automatic focus previously wrote the target transform and cleared `pendingFocus` in the same synchronous call. The visible implicit animation therefore had no cancellable model state, and a gesture could only read the target rather than the in-flight presentation transform.
- Selected-place focus reused the 458pt profile compact height even though the next surface is the place-detail `.fraction(0.4)` sheet.
- Pinch and drag recognizers could both finish the same simultaneous gesture and independently clamp the transform.

### RED and GREEN

- RED asserted that focus remains pending before 0.5 seconds, completes at 0.5 seconds, and gesture cancellation settles the exact in-flight presentation transform.
- `MapInteractionModel` now exposes a deterministic smooth-step presentation transform over 0.5 seconds. `TimelineView(.animation)` renders that presentation state; animation completion or gesture begin clears pending focus.
- Gesture begin receives the current presentation transform and promotes it to the settled base before gesture deltas apply, avoiding a jump to the old source or future target.
- Place focus uses a safe rect whose bottom edge is `60%` of viewport height, matching the unobscured region above `PlaceDetailSheetPresentation.compactDetent == .fraction(0.4)`. Tests cover both no-op for a visible pin and exact minimum movement to the boundary for an obscured pin.
- A gesture token allows only the first simultaneous gesture end to clamp. A second end with the same token is rejected and tested.
- Focused Map tests and iPhone 17 Pro Simulator build were rerun after the fix; exact results are recorded in the commit handoff.
