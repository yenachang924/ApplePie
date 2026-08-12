# Profile Liquid Glass and QR Access Design

## Goal

Keep the map as the root surface while making the profile sheet a Liquid Glass control center that restores profile editing, QR exchange, and QR-card sharing without duplicating the existing GPS visit flow.

## Scope

- The profile sheet keeps its large compact and expanded detents.
- Its opaque grouped background is replaced with the iOS 26 Liquid Glass presentation pattern.
- A visible action bar restores profile editing and QR exchange.
- The existing QR exchange screen continues to generate the local QR and scan friend QR codes, and adds an iOS system share action for a generated QR image.
- GPS remains on the map and place-detail paths: the map control requests a current location, and the detail sheet uses that location to enforce its existing 100 m visit eligibility rule.

## Deliberate boundaries

- No new peer-to-peer transport is enabled. The excluded PeerFeature remains outside the app target.
- A QR share contains the already-generated QR image and a short ApplePie card description; it does not expose extra location data.
- No additional location permission is requested from the profile or QR screens.

## UI and data flow

1. The map opens with the profile sheet presented.
2. The Liquid Glass sheet shows the large profile hero and a glass action bar: edit opens `ProfileEditorView`; QR opens `QRExchangeView` through the existing `ProfileSheetRouteModel` dismissal queue.
3. `QRExchangeView` creates `QRCardPayload` from the persisted local profile, renders it with `QRCodeImageGenerator`, and exposes the rendered image through the system share sheet.
4. The existing scanner decodes a friend's QR, validates it with `QRCardCodec`, and persists it through `RootViewPersistence`.
5. The existing map current-location control continues to feed `LiveLocationProvider`; `PlaceDetailSheet` continues to evaluate the 100 m GPS visit policy.

## Verification

- Unit test that the profile action model exposes edit and QR actions.
- Unit test that QR sharing is unavailable until a QR image exists and then includes the image plus share text.
- Existing QR codec/scanner, route, persistence, and GPS visit tests remain green.
- Build the iOS Simulator target and exercise the profile sheet, QR share, QR scanner permission state, and map GPS control on the simulator.
