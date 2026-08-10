# 오프라인 포항 지도에서 100m 방문을 판정하는 위치 엔진

## 1. 해결하려던 사용자 문제

사용자가 인터넷 지도 타일 없이 로컬 포항 지도에서 행정구역 핀을 선택하고,
실제로 핀 반경 100m 안에 있을 때만 방문을 기록할 수 있어야 했다. 같은
구역을 재방문하면 지도 레이어가 더 짙어져야 한다.

## 2. 기술적 제약

- iOS 17 이상, SwiftUI, Core Location을 사용한다.
- 인터넷 지도 타일과 원격 지도 API는 사용할 수 없다.
- 위치 권한은 **When In Use**만 요청한다.
- 공통 SwiftData 모델과 앱 진입점은 이 Feature에서 수정하지 않는다.
- `VisitRecord`에 구역 식별자와 방문 좌표가 아직 없어, 독자적인 영구 저장
  원천을 만들 수 없다.

## 3. 최초 가설

지도 화면에서 직접 거리 계산과 저장을 함께 처리하면 구현이 빠를 것이라고
가정했다. 반복 방문 수는 별도의 `visitCount` 필드로 저장하는 방안도 고려했다.

## 4. 실제로 발견한 문제

공통 `VisitRecordRepository`는 CRUD만 제공하고, `VisitRecord`에는
`districtID`, `latitude`, `longitude`가 없다. 따라서 이 Feature가
UserDefaults에 별도 기록을 만들면 SwiftData와 데이터 원천이 둘이 되어
통합 시 불일치가 생긴다.

또한 Xcode 프로젝트는 새 파일을 자동으로 build/test target에 포함하지 않는
생성형 구조였다. `Project.yml`과 project 파일을 수정하지 않는 소유 범위에서는
새 XCTest를 바로 target에서 실행할 수 없었다.

## 5. 고려한 대안과 trade-off

1. **UserDefaults 영구 저장**: 빠르지만 SwiftData와 이중 원천이 되어 제외했다.
2. **MapFeature에서 공통 모델 확장**: 당장 SwiftData 연결은 가능하지만 공통
   Models 소유 규칙을 위반하므로 제외했다.
3. **Feature-local repository 경계 + InMemory 구현**: 실제 영구 저장은 하지
   않지만, 위치 판정·방문 집계·Preview를 독립 검증할 수 있어 선택했다.
4. **`visitCount` 저장**: 조회는 빠를 수 있지만 중복 저장과 동기화 문제가
   생긴다. 현재는 `districtID`별 방문 레코드 수를 파생한다.

## 6. 최종 선택과 근거

`VisitProximityEvaluator`를 순수 타입으로 분리하고, `MapFeatureModel`은
`MapVisitRepository`에만 의존하도록 했다. Preview와 단위 테스트에서는
`InMemoryVisitRepository`만 사용한다. 실제 SwiftData adapter는 공통 모델이
확장되는 통합 단계에서 연결한다.

지도 배경은 `Resources/pohang-local-map.png`에 번들로 포함했고,
`PohangDistrictShape`가 로컬 Shape 레이어를 그린다. 이 구성은 네트워크 요청이
없고, 지도 타일이나 원격 API에 의존하지 않는다.

위치 업데이트는 iOS 17의 `CLLocationUpdate.liveUpdates()` async sequence를
사용한다. Core Location 스트림이 오류를 던질 수 있어, 스트림 오류는
`.failed` 상태로 변환한다. 권한 요청은 `requestWhenInUseAuthorization()`만
호출한다.

## 7. 핵심 데이터 흐름

`CLLocationUpdate.liveUpdates()` → `LiveLocationProvider` →
`MapLocationState.authorized(MapCoordinate)` → `MapFeatureModel` →
`VisitProximityEvaluator.evaluate(userLocation:pin:)` →
`.eligible` 또는 `.outsideRadius` → `MapVisitRepository.save(_:)` →
`records.filter { $0.districtID == districtID }.count` → Glass opacity.

`MapLocationState.denied`, `.unavailable`, `.failed`와
`ProximityEvaluation.locationUnavailable`, `.outsideRadius`는 각각 UI 문구로
표현한다. 위치 입력과 저장을 이 흐름에서 분리해 GPS 입력을 테스트 저장소나
SwiftData adapter와 독립적으로 검증할 수 있게 했다.

## 8. 중요한 코드 위치와 symbol

- `ApplePie/Features/MapFeature/VisitProximityEvaluator.swift`
  - `VisitProximityEvaluator.evaluate(userLocation:pin:)`
  - Haversine great-circle distance와 100m 포함 경계 판정
- `ApplePie/Features/MapFeature/MapFeatureModel.swift`
  - `recordVisit()`, `visitCount(for:)`, `glassOpacity(for:)`
- `ApplePie/Features/MapFeature/LiveLocationProvider.swift`
  - `requestWhenInUseAndStart()`, `startLiveUpdates()`
- `ApplePie/Features/MapFeature/MapDomain.swift`
  - `MapLocationState`, `ProximityEvaluation`
- `ApplePie/Features/MapFeature/MapVisitRepository.swift`
  - `MapVisitRepository`, `InMemoryVisitRepository`
- `ApplePieTests/MapFeature/MapFeatureTests.swift`
  - 100m 안/밖 경계와 반복 방문 파생 집계 계약

## 9. 실패 사례와 해결 과정

처음 `CLLocationUpdate.liveUpdates()`를 `for await`로 소비했으나, Swift 타입
검사에서 stream이 throwing `AsyncSequence`이라는 오류가 발생했다. 오류를
재현한 뒤 `for try await`와 `do/catch`로 바꾸고, catch에서 `.failed` 상태를
전달했다.

새 XCTest 파일은 작성했지만 프로젝트 target에 아직 편입되지 않아
`xcodebuild test`에서 실행되지 않았다. 이 Feature는 프로젝트 설정을 임의로
바꾸지 않았고, 순수 Swift 컴파일/실행으로 위치 판정과 집계를 검증했다.

## 10. 검증 방법과 실제 결과

- `swiftc -typecheck`로 MapFeature의 SwiftUI·Core Location 구현을 검사했고
  통과했다.
- 독립 실행 검증에서 위도 차이로 구성한 약 99m 입력은 `.eligible(99)`, 약
  101m 입력은 `.outsideRadius(101)`가 되었고, 같은 `districtID` 두 레코드의
  파생 방문 수는 2가 되었다.
- `xcodebuild test`는 기존 XCTest 11개를 실행했고 실패 0이었다. 새
  `MapFeatureTests`는 target 미편입이라 이 결과에 포함되지 않는다.
- `xcodebuild build` iOS Simulator 대상은 성공했다. 역시 target 미편입 상태라
  MapFeature 전체 통합 빌드는 아니다.
- 실제 iPhone에서의 GPS 정확도, 권한 UI, 배터리 사용량은 아직 측정하지 않았다.

## 11. 아직 남은 한계

- 실제 기기 검증 전이므로 GPS 정확도(`horizontalAccuracy`)가 나쁜 경우를
  별도로 거부하거나 반경을 보정하지 않는다. 현재는 최신 좌표와 고정 100m만
  판정한다.
- `liveUpdates()`의 연속 위치 수집은 화면이 표시된 동안 사용된다. 별도
  정확도/업데이트 빈도 정책이나 배터리 측정은 구현하지 않았다.
- When In Use 사용 이유 문자열은 Info.plist에 아직 추가되지 않았다. 이는
  통합 Agent가 처리해야 하며, 없으면 권한 요청은 동작하지 않는다.
- SwiftData에는 `districtID`, `latitude`, `longitude`가 없어 실제 영구 기록은
  연결되지 않았다.
- 지도는 시각적 로컬 배경과 두 개의 로컬 구역 Shape이며, 정확한 행정 경계
  데이터셋이나 길찾기 기능을 제공하지 않는다.

## 12. Apple 공식 참고 자료

- [CLLocationUpdate](https://developer.apple.com/documentation/corelocation/cllocationupdate)
- [liveUpdates(_:)](https://developer.apple.com/documentation/corelocation/cllocationupdate/liveupdates%28_%3A%29)
- [Requesting authorization to use location services](https://developer.apple.com/documentation/corelocation/requesting-authorization-to-use-location-services)
- [requestWhenInUseAuthorization()](https://developer.apple.com/documentation/corelocation/cllocationmanager/requestwheninuseauthorization%28%29)

## 13. 면접에서 설명할 핵심 3문장

1. 지도 렌더링과 행정구역 레이어를 번들 리소스와 SwiftUI Shape로 구성해,
   인터넷 타일이나 원격 지도 API 없이 위치 기능의 UI 기반을 만들었다.
2. Haversine 거리 계산을 UI와 저장소에서 분리해 100m 경계와 반경 밖 동작을
   독립적으로 검증하고, 중복 방문 수는 레코드 집계로 파생해 일관성을 우선했다.
3. SwiftData 모델이 아직 지도 방문을 표현하지 못하는 사실을 숨기지 않고,
   이중 저장소 대신 in-memory adapter로 경계를 세운 뒤 모델 migration과
   Info.plist 권한 설정을 통합 단계의 명시적 과제로 남겼다.
