# Interactive Pohang Map Design

## Goal

Keep the Pohang map continuously usable for drag, pinch-to-zoom, and pin selection while the profile remains reachable. The map background should visibly use a richer blue, teal, and navy gradient inspired by the supplied reference without copying a raster wallpaper.

## Interaction

- A drag or pinch beginning on the map switches the profile presentation to `mapFocused`.
- `mapFocused` is a single, attached bottom Liquid Glass bar. It remains on screen, does not leave a detached lower fragment, and exposes profile expansion, GPS, and QR actions.
- Tapping the profile control restores the normal compact Pola sheet. The existing expanded sheet remains available from there.
- The map keeps its existing 1x through 3x clamped zoom and bounded pan behavior. Pin buttons remain selectable above the map surface.

## Boundaries

- `ZoomablePohangMapView` reports interaction intent; it owns no profile presentation state.
- `ProfileSheetRouteModel` owns the new `mapFocused` route and reset rules.
- `ProfileSheetView` renders the compact, expanded, and map-focused presentations from the route.
- GPS uses the existing place-detail location flow. QR opens the existing QR exchange flow.

## Verification

- Unit tests prove an interaction changes the profile route to `mapFocused`, the route restores compact presentation, and map transforms still clamp.
- UI capture verifies that the map, five pins, the richer gradient, and attached action bar are visible together.
- Run the full iOS test suite and simulator build.
