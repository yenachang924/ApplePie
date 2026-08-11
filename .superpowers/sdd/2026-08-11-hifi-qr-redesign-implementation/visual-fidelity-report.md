# Visual Fidelity Round A 보고서

작성일: 2026-08-11
브랜치: `feature/visual-fidelity`

## 이번 라운드 범위

- Keynote `Asset 3-10345.png` ~ `Asset 20-10362.png`를 worktree `Assets.xcassets`로 복사
- 18개 district imageset 등록
- learner-editable `PohangDistrictLayout.swift` 추가
- `PohangDistrictMapView.swift`로 조립형 지도 렌더링 추가
- 기존 `PohangMapView`의 배경을 단일 raster에서 district 조립 뷰로 교체
- Profile / 위치 권한 플로우는 이번 라운드에서 변경하지 않음

## 구현 요약

- `ApplePie/Assets.xcassets/pohang-district-piece-03.imageset` 부터 `...-20.imageset`까지 18개 imageset을 만들고 Keynote 원본 PNG를 그대로 복사했습니다.
- `ApplePie/Features/MapFeature/PohangDistrictLayout.swift`에 조각별 `assetName`, `normalized frame`, `zIndex`, `fillHex`를 모았습니다.
- Keynote 안의 `cctv_map-8313.png`를 참조 템플릿으로 삼아, 분리 가능한 15개 조각은 bbox 기반으로 frame을 잡았고, 분리되지 않던 3개는 slide 실루엣 기준 수동 보정했습니다.
- `PohangDistrictMapView.swift`는 각 district 이미지를 template tint로 칠하고, 뒤에 약간 확대된 흰색 silhouette를 한 번 더 깔아 흰 gap이 배경색/구역색 변화에도 유지되도록 구성했습니다.
- `PohangMapView.swift`는 기존 `Image("pohang-local-map")` 대신 `PohangDistrictMapView()`를 배경으로 사용합니다.

## RED → GREEN 기록

### RED 고정

`ApplePieTests/MapFeature/MapFeatureTests.swift`에 아래 요구를 먼저 추가했습니다.

- 모든 district asset이 bundle에서 로드된다.
- district layout이 18개 조각을 가진다.
- asset 이름과 id가 모두 unique하다.
- 모든 normalized frame이 0...1 canvas 안에 들어간다.

이번 환경에서는 simulator runtime이 없어 focused test가 코드 RED 대신 destination 오류로 먼저 막혔습니다. 따라서 이번 라운드에서는 위 테스트 추가 자체를 RED 증거로 간주하고 GREEN 구현으로 진행했습니다.

### GREEN 구현

- 18개 imageset 생성 및 `Contents.json` 등록
- `PohangDistrictLayout.swift` 추가
- `PohangDistrictMapView.swift` 추가
- `PohangMapView` background 교체
- `xcodegen generate`로 `ApplePie.xcodeproj/project.pbxproj` 재생성

## 흰 gap 유지 방식

- 각 district는 같은 PNG를 두 번 렌더링합니다.
- 뒤 레이어는 `whiteGapScale = 1.04`로 약간 키운 흰색 template silhouette입니다.
- 앞 레이어는 learner-editable `fillHex` 색으로 칠한 실제 district입니다.
- 이 방식이라서 배경색이 바뀌거나 district 색이 달라져도 district 사이의 밝은 분리선이 유지됩니다.

## 검증

상위 에이전트가 별도 환경에서 focused MapFeatureTests `12/12` 통과를 확인했습니다. 아래에는 제가 이 세션에서 직접 남긴 command 결과와 한계를 함께 적었습니다.

### Focused test 1회

명령:

`xcodebuild test -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/visual-fidelity/ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/MapFeature/MapFeatureTests -derivedDataPath /tmp/ApplePieVisualFidelityFocused`

결과:

- 실패
- 원인: 코드 실패가 아니라 sandbox 환경에서 `iPhone 17 Pro` simulator destination을 찾지 못함
- 핵심 메시지:
  - `Unable to find a device matching the provided destination specifier`
  - `Available destinations ... Any iOS Simulator Device`

### Generic simulator build 1회

명령:

`xcodebuild build -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/visual-fidelity/ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/ApplePieVisualFidelityGenericBuild`

결과:

- 실패
- 원인: 코드 컴파일 오류가 아니라 CoreSimulator runtime 부재로 `actool`이 asset catalog thinning 단계에서 중단
- 핵심 메시지:
  - `No available simulator runtimes for platform iphonesimulator`
  - `CompileAssetCatalogVariant thinned ... Assets.xcassets`

## 현재 남은 픽셀 차이

- `district-20`은 Keynote export에서 단독 bbox가 깔끔하게 분리되지 않아 frame을 수동 추정했습니다.
- `district-10`, `district-17`도 내부 경계가 merge된 reference component가 있어 현재 위치가 slide silhouette 기준 근사치입니다.
- `/tmp/applepie-district-map.png`은 permission sheet가 지도를 가린 상태라 visual mismatch 확정 근거로 쓰지 않았습니다.
- 이번 라운드에서는 실제 Simulator screenshot 대조를 완료하지 못했습니다.
- 따라서 전체 실루엣은 이전보다 훨씬 가깝지만, 남동쪽 해안부와 중앙 세로 연결부는 slide-3 / slide-6 대비 수 px ~ 수십 px 차이가 남아 있을 가능성이 큽니다.

## 수정 파일

- `ApplePie/Features/MapFeature/PohangMapView.swift`
- `ApplePie/Features/MapFeature/PohangDistrictLayout.swift`
- `ApplePie/Features/MapFeature/PohangDistrictMapView.swift`
- `ApplePieTests/MapFeature/MapFeatureTests.swift`
- `ApplePie.xcodeproj/project.pbxproj`
- `ApplePie/Assets.xcassets/pohang-district-piece-03.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-04.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-05.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-06.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-07.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-08.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-09.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-10.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-11.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-12.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-13.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-14.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-15.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-16.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-17.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-18.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-19.imageset`
- `ApplePie/Assets.xcassets/pohang-district-piece-20.imageset`
- `.superpowers/sdd/2026-08-11-hifi-qr-redesign-implementation/visual-fidelity-report.md`

## Learner가 바로 조정할 위치

- district frame / z-order / 색:
  `ApplePie/Features/MapFeature/PohangDistrictLayout.swift`
- 흰 gap scale, shadow 강도:
  `ApplePie/Features/MapFeature/PohangDistrictLayout.swift`
- 실제 렌더링 방식:
  `ApplePie/Features/MapFeature/PohangDistrictMapView.swift`

## 스크린샷 경로

- `/tmp/applepie-district-map.png`
- 다만 permission sheet가 지도를 가려 map silhouette 비교용 확정 증거로는 사용하지 않음

---

## Round B 보고서

작성일: 2026-08-11

### 범위

- 18개 district segment에 `districtID` 매핑 추가
- `PohangDistrictMapView`가 district별 visit opacity provider를 받도록 연결
- `PohangMapView`가 `feature.glassOpacity(for:)`를 map background에 전달
- Keynote 느낌의 연한 cyan 배경 복구
- map canvas / PNG aspect ratio 보존
- `ApplePie.xcodeproj/project.pbxproj`에 signing / PeerFeature group 복구를 최소 diff로 반영

### RED 고정

`ApplePieTests/MapFeature/MapFeatureTests.swift`에 아래 요구를 먼저 추가했습니다.

- upper 10개 segment는 `buk-gu`, lower 8개 segment는 `nam-gu`로 매핑된다.
- segment는 자기 `districtID`로 opacity provider를 해석한다.
- map canvas aspect ratio는 reference bbox `800 / 685`를 유지한다.

이번 환경에서는 simulator runtime과 signing 제약 때문에 RED를 xcodebuild의 assertion 형태로 깔끔하게 확인하지는 못했고, 새 심볼(`districtID`, `resolvedOpacity`, `canvasAspectRatio`)이 없는 상태에서 컴파일이 깨지는 테스트를 먼저 추가한 뒤 GREEN으로 진행했습니다.

### GREEN 구현

- `PohangDistrictSegment`에 `districtID`와 `resolvedOpacity(_:)` 추가
- `PohangDistrictLayout`에 아래 learner-editable token 추가
  - `canvasAspectRatio`
  - `backgroundHex`
  - `baseFillOpacity`
  - `maxCanvasWidthRatio`
  - `maxCanvasHeightRatio`
  - `topInsetRatio`
- `PohangDistrictMapView`는
  - white gap silhouette
  - 고정 base tint
  - visit-driven extra tint
  3층 구조로 렌더링합니다.
- `PohangMapView`는 aspect-fit canvas rect 안에
  - district map
  - 핀 좌표
  를 같이 배치해서 더 이상 전체 screen으로 늘리지 않습니다.
- opacity 변화는 `feature.records.count`를 animation value로 사용해 방문 저장 후 자연스럽게 반영되도록 했습니다.

### opacity 연결 정책

- `district-03 ... district-12` → `buk-gu`
- `district-13 ... district-20` → `nam-gu`
- 실제 tint 증감은 `feature.glassOpacity(for:)`가 반환하는 값을 그대로 provider로 전달받아 사용합니다.
- 완전 미방문 상태에서도 지도가 사라지지 않도록 `baseFillOpacity = 0.34`를 별도로 두고, visit opacity는 추가 tint 층으로 더해집니다.

### aspect ratio / background

- 전체 map canvas는 `800 / 685` 비율을 유지합니다.
- 각 district PNG는 `.aspectRatio(contentMode: .fit)`로 렌더링해 원본 비율을 유지합니다.
- Keynote 톤에 맞춘 배경색은 `#DDF6FD`로 복구했습니다.

### pbxproj 보정

- `DEVELOPMENT_TEAM = M63YMWAA5V`를 app / tests config에 복구했습니다.
- 이전 xcodegen 재생성 때 빠졌던 `PeerFeature` group과 7개 file reference를 수동으로 다시 넣었습니다.
- 이번 라운드에서는 새 파일 추가를 위해 project 전체를 다시 생성하지 않았습니다.

### 로컬 검증

#### Focused MapFeatureTests 시도

명령:

`xcodebuild test -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/visual-fidelity/ApplePie.xcodeproj -scheme ApplePie -destination 'id=00008142-000838D61E06401C' -only-testing:ApplePieTests/MapFeature/MapFeatureTests -derivedDataPath /tmp/ApplePieVisualFidelityMacMap`

결과:

- 실패
- 핵심 원인:
  - local sandbox에서 CoreSimulator connection invalid
  - mac-designed destination에서 iOS app signing profile 부재
- 핵심 메시지:
  - `No profiles for 'academy.applepie' were found`
  - `Testing cancelled because the build failed`

#### Generic simulator build

명령:

`xcodebuild build -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/visual-fidelity/ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/ApplePieVisualFidelityRoundBGeneric`

결과:

- 실패
- 원인:
  - code compile failure가 아니라 local environment의 simulator runtime 부재
- 핵심 메시지:
  - `No available simulator runtimes for platform iphonesimulator`
  - `CompileAssetCatalogVariant thinned ... Assets.xcassets`

### Round B 수정 파일

- `ApplePie/Features/MapFeature/PohangDistrictLayout.swift`
- `ApplePie/Features/MapFeature/PohangDistrictMapView.swift`
- `ApplePie/Features/MapFeature/PohangMapView.swift`
- `ApplePieTests/MapFeature/MapFeatureTests.swift`
- `ApplePie.xcodeproj/project.pbxproj`
- `.superpowers/sdd/2026-08-11-hifi-qr-redesign-implementation/visual-fidelity-report.md`

### 남은 확인 포인트

- 실제 iPhone 17 Pro simulator screenshot 기준으로는 pin 위치와 canvas top inset을 한 번 더 미세조정할 수 있습니다.
- local sandbox에서는 runtime이 없어 opacity animation의 실제 화면 확인은 못 했습니다.
- 하지만 코드상으로는 visit record 저장 → `feature.records.count` 변화 → district opacity animation 반영 경로가 연결되어 있습니다.

---

## Round C 보고서

작성일: 2026-08-11

### 범위

- 18개 district segment를 모두 고유한 visit `districtID`로 전환
- 5개 catalog place를 reviewer가 지정한 segment ID에 1:1 연결
- `PohangMapView` 전체 배경을 Keynote cyan으로 확장
- district tint를 single-opacity 경로로 단순화
- `PeerFeatureTests.swift`의 pbxproj file/group reference만 최소 복구

### RED 기준

`ApplePieTests/MapFeature/MapFeatureTests.swift`에 아래 요구를 추가했습니다.

- 18개 segment의 `districtID`가 모두 unique하고 각 segment `id`와 동일하다.
- 5개 place의 `districtID`가 `district-06 / 12 / 13 / 15 / 20`을 정확히 사용한다.
- `district-06` 방문 1회는 `district-06`만 진해지고 인접 `district-07`은 그대로 남는다.
- 시각 opacity 매핑은 `resolvedVisualOpacity(from:)` 한 경로만 사용하고, 현재는 `glassOpacity`를 그대로 반환한다.

이번 로컬 환경에서는 focused test 실행이 `CoreSimulatorService connection became invalid` / `Unable to discover any Simulator runtimes`로 막혀 RED 결과를 xcodebuild pass/fail로 확정하지 못했습니다. 대신 테스트 코드가 기존 `buk-gu / nam-gu` 전제를 깨는 방향으로 먼저 바뀌었고, 그 기대치를 구현으로 맞췄습니다.

### GREEN 구현

- `PohangDistrictLayout.segments`의 18개 `districtID`를 모두 `district-03 ... district-20`으로 고유화했습니다.
- `PohangPlaceCatalog.places`를 아래처럼 1:1 연결했습니다.
  - 내연산 12폭포 → `district-06`
  - 호미곶 해맞이광장 → `district-15`
  - 영일대 해수욕장 → `district-12`
  - 죽도시장 → `district-13`
  - 포항운하 → `district-20`
- `PohangDistrictSegment.resolvedOpacity(_:)`는 이제 `PohangDistrictLayout.resolvedVisualOpacity(from:)`를 통해 단일 경로로 opacity를 해석합니다.
- `PohangDistrictMapView`에서 고정 base tint layer를 제거해 double-opacity를 없앴습니다.
- `PohangMapView` 최상단 `ZStack` 맨 아래에 `#DDF6FD` 전체 배경을 깔아 map / pins / sheet 뒤까지 cyan 톤이 유지되도록 했습니다.
- `ApplePie.xcodeproj/project.pbxproj`에는 `PeerFeatureTests.swift` file reference와 tests group child만 복구했습니다.

### 검증 근거

#### Focused MapFeatureTests 시도

명령:

`xcodebuild test -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/visual-fidelity/ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/MapFeatureTests -derivedDataPath /tmp/ApplePieVisualFidelityRoundCMapTests`

결과:

- 실패
- 원인: 코드 assertion 이전에 local CoreSimulator 연결이 깨짐
- 핵심 메시지:
  - `CoreSimulatorService connection became invalid`
  - `Unable to discover any Simulator runtimes`

#### Generic simulator build 보조 확인

명령:

`xcodebuild build -project /Users/appledeveloperacademy/orca/ApplePie/.worktrees/visual-fidelity/ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/ApplePieVisualFidelityRoundCBuild`

결과:

- 실패
- 직접 원인: `actool` asset thinning 단계에서 simulator runtime 부재
- 핵심 메시지:
  - `No available simulator runtimes for platform iphonesimulator`
  - `CompileAssetCatalogVariant thinned ... Assets.xcassets`
- 다만 이 빌드는 실패 전까지 `SwiftDriver ApplePie normal x86_64` / `SwiftDriver ApplePie normal arm64` 단계까지 진행되어, 이번 Round C 수정에서 새 Swift compile diagnostic은 관찰되지 않았습니다.

### self-review

- 요구한 5개 place → 5개 distinct segment ID 연결은 코드/테스트 모두 일치합니다.
- one-visit darkening 경로는 `MapVisitRecord.districtID` → `feature.glassOpacity(for:)` → `segment.resolvedOpacity(...)`로 1회만 연결되며, 더 이상 `buk-gu / nam-gu` 묶음 tint가 없습니다.
- cyan 배경은 이제 canvas 안쪽 rounded rect가 아니라 `PohangMapView` 전체 배경입니다.
- opacity는 single-path로 단순화됐지만, 실제 pixel 결과는 simulator screenshot 재검증을 하지 못해 slide 기준 mismatch 수치는 아직 확정할 수 없습니다.
- `MapPlacePinFactory.districtName(for:)`에는 과거 `buk-gu / nam-gu` fallback switch가 남아 있지만 현재 place pin 생성 경로에서는 `placeName`이 별도로 주입되어 사용자-visible 방문명/카테고리 요구에는 영향이 없었습니다. 이번 라운드에서는 scope 밖 변경으로 남겼습니다.

### Round C 수정 파일

- `ApplePie/Features/MapFeature/PohangDistrictLayout.swift`
- `ApplePie/Features/MapFeature/PohangDistrictMapView.swift`
- `ApplePie/Features/MapFeature/PohangMapView.swift`
- `ApplePie/Features/MapFeature/PohangPlaceCatalog.swift`
- `ApplePieTests/MapFeature/MapFeatureTests.swift`
- `ApplePie.xcodeproj/project.pbxproj`
- `.superpowers/sdd/2026-08-11-hifi-qr-redesign-implementation/visual-fidelity-report.md`
