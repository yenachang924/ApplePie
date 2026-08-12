# Fluid Pohang geographic context validation

Date: 2026-08-13

## Source and license

- Source: Natural Earth, **Admin 0 – Countries, 1:10m**, version 5.1.1: <https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-admin-0-countries/>
- Development-time archive: `https://naturalearth.s3.amazonaws.com/10m_cultural/ne_10m_admin_0_countries.zip`
- Downloaded archive SHA-256: `ce1ac7036499a0edd641fbc093cd209a98f96a49d2eca8480aaacad35138a7f6`
- Natural Earth Terms of Use: <https://www.naturalearthdata.com/about/terms-of-use/>
- License status: Natural Earth states that all raster and vector map data on its site are public domain and may be modified and redistributed. Attribution is not required; it is retained here for provenance.

The app performs no runtime download. Only the derived normalized coordinates in `ApplePie/Resources/southeast-korea-context.json` ship in the bundle.

## Derivation

- Selected DBF record: `ADM0_A3 == "KOR"` (South Korea).
- Crop bounds in WGS84 longitude/latitude: `[127.0, 34.4, 130.0, 37.6]`.
- Simplification tolerance: `0.008` degrees, applied independently to every clipped exterior/island ring with the Ramer–Douglas–Peucker algorithm.
- Normalization: `x = (longitude - 127.0) / 3.0`; `y = (37.6 - latitude) / 3.2`, producing top-left-origin `[0, 1]` coordinates.
- Result: 12 polygons, reduced from 3,060 source points to 335 bundled points. The east/southeast coastline and nearby islands remain recognizable at phone size.

Equivalent transformation command, expressed as the implemented steps:

```text
select ADM0_A3=KOR
| clip bbox=127.0,34.4,130.0,37.6
| simplify-rdp tolerance=0.008deg keep-shapes
| normalize bbox=127.0,34.4,130.0,37.6 y-origin=top
| json polygons -> ApplePie/Resources/southeast-korea-context.json
```

## Validation

- JSON parses with `jq` and contains 12 non-empty polygon arrays / 335 coordinate pairs.
- Normalized bounds are within `[0, 1]` (`x: 0.0...0.862417`, `y: 0.0...0.995546`).
- `MapFeatureTests.testSoutheastKoreaContextLoadsFromTheAppBundle` verifies the copied app resource.
- `MapFeatureTests.testEmbeddedPohangCanvasKeepsTheCompleteMapAspectRatio` guards the existing Pohang base-map/district/pin alignment inside the context canvas.

## Apple Developer Academy @ POSTECH candidate place

- Official Academy overview: <https://developeracademy.postech.ac.kr/overview>
- POSTECH Apple Developer Academy page: <https://www.postech.ac.kr/kor/innovation/postech-apple.do>
- Coordinate cross-check (OSM-derived C5 record): <https://mapcarta.com/W397201294>
- Candidate coordinate: `36.01435, 129.32575` (POSTECH C5). This is a map-placement candidate, not an onsite GPS verification.
- Local map placement: normalized point `(0.50, 0.68)`, mapped to `district-11` after comparison with the bundled 18-segment Pohang layout. The normalized value is intentionally a visual-layout candidate rather than a geographic transform.
- Reward presentation: no Apple logo asset was added or altered. The deliberately absent `reward-academy-token` uses the system-provided SF Symbol `graduationcap.fill`, with the accessibility label `Apple Developer Academy @ POSTECH 보상 심볼`.
- [ ] Verify the C5 coordinate with an onsite real-device GPS reading before treating it as a final visit-verification coordinate.
- `MapFeatureTests.testCatalogContainsAcademyC5Candidate` guards the stable UUID, C5 candidate coordinate, radius, district mapping, and normalized map point. `MapFeatureTests.testEveryCatalogRewardUsesABundledAssetOrAnAvailableSystemSymbolFallback` verifies all rewards have either a bundled asset or an available system-symbol fallback.

## Final presentation build evidence (2026-08-13)

- iPhone 17 Pro Simulator, iOS 26.5: `174 tests / 0 failures / 0 skipped`.
- iPhone 13 Pro (`00008110-0000788621FA401E`): signed device build exit `0`.
- Integration failure found before the final pass: the Academy reward existed in the map catalog but was absent from `ProfilePresets.supportedRewardEmojiIDs`, so QR encoding rejected an otherwise valid Academy card. Commit `6bb720a` synchronized the allow-list and added an Academy QR round-trip regression test.
- Animation audit commit `da9de3f` adds finite, Reduce Motion-aware transitions to place detent content, visit status, inline QR, scanner state, and camera-to-result replacement without changing persistence, GPS, QR decoding, or modal ownership.
