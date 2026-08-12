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
- Fix round 1 used a deterministic smooth-step presentation transform over 0.5 seconds. Fix round 2 replaces that easing with the physical spring response documented below.
- Gesture begin receives the current presentation transform and promotes it to the settled base before gesture deltas apply, avoiding a jump to the old source or future target.
- Place focus uses a safe rect whose bottom edge is `60%` of viewport height, matching the unobscured region above `PlaceDetailSheetPresentation.compactDetent == .fraction(0.4)`. Tests cover both no-op for a visible pin and exact minimum movement to the boundary for an obscured pin.
- Fix round 1 guarded separate recognizer completions with a first-wins token. Fix round 2 replaces the separate recognizers and token with one composed gesture and one completion.
- Focused Map tests and iPhone 17 Pro Simulator build were rerun after the fix; exact results are recorded in the commit handoff.

## Fix round 2

### Root causes

- Pin selection called `coordinator.selectPlace`, focused the pin, then changed the profile route to compact. The route callback overwrote `.selectingPlace` with `.browsingMap(.compact)`, allowing the map observer to start a compact automatic focus that replaced the pin pan and scale.
- Separate pinch and drag recognizers could finish with partial values. The first-wins token prevented a second write but could discard either the final scale or final translation.
- Pin focus cancelled pending focus before sampling its presentation state, so screen-point calculation used the settled source transform.
- The round-1 interpolation was smooth-step easing, not a spring, and its timeline advanced even while no automatic focus was pending.

### RED and GREEN

- Added a real coordinator → route → map cascade test. `updateMapBrowseMode` now changes `phase` only while it is already `.browsingMap`; selecting, viewing, verification, and reward phases stay authoritative. Map automatic focus accepts only `.browsingMap`, while pin focus sets the interaction model's browse mode to compact without changing its focused transform.
- Added a pending-focus pin test. `focus(place:viewport:at:)` samples and settles `presentationTransform(at:)` before clearing pending state and calculating minimum pan.
- Replaced separate gestures with `MagnificationGesture().simultaneously(with: DragGesture())`. One combined `MapGestureDelta` contains both final magnification and translation, and one `onEnded` commits/clamps them together.
- Replaced smooth-step with an explicit underdamped, zero-initial-velocity spring response sampled over exactly 0.5 seconds. This is model-driven spring interpolation, not a claim that SwiftUI implicit animation exposes its presentation layer.
- `TimelineView(.animation(..., paused:))` now pauses whenever `pendingFocus == nil`. Tests cover idle, pending, and completed states.
- Offline Natural Earth data, the 40% place-detail safe rect, project signing, and Task 8 capture deferral remain unchanged.
