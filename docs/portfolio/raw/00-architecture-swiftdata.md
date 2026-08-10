# Observable Feature 분리와 SwiftData 로컬 저장소 기반 구축

## 1. 해결하려던 사용자 문제

서로 다른 기능을 추가하는 iOS 에이전트가 데이터 모델을 매번 바꾸거나
SwiftUI 화면에서 직접 저장소를 다루지 않도록, 확장 가능한 로컬 데이터 기반이
필요했다. 첫 저장소 구현체는 SwiftData로 정하되, 이후 구현체 교체와 단위 테스트가
가능한 경계를 함께 만들었다.

## 2. 기술적 제약

- iOS 17 이상에서 동작해야 한다. SwiftData와 Observation의 `@Observable`을 사용한다.
- 작업은 `main` 브랜치에서만 하고 최초 기반 작업을 하나의 커밋으로 남긴다.
- 저장 접근은 protocol로 추상화하고, SwiftData 타입은 구체 구현체로 한정한다.
- 확인되지 않은 근거리 통신, 동기화, 성능 수치, 재실행 복원 테스트 결과를 기록하지 않는다.

## 3. 최초 가설

`@Observable` Feature 상태 객체가 repository protocol에만 의존하면 UI 상태와
로컬 저장 구현을 분리할 수 있다고 가정했다. `@Model`로 선언한 네 모델을 하나의
`ModelContainer`에 등록하고, 각 모델마다 protocol과 SwiftData 구현체를 두면
초기 기능 개발과 대체 저장소 도입을 모두 지원할 수 있다고 판단했다.

## 4. 실제로 발견한 문제

- 빈 저장소에는 Xcode 프로젝트와 테스트 대상 자체가 없었다. 처음 `xcodegen generate`를
  실행했을 때 project spec이 없어서 생성 단계에서 실패했다.
- 테스트를 먼저 추가한 뒤에는 `UserProfile`, `FriendCard`, `Place`, `VisitRecord`,
  그리고 SwiftData repository와 Feature 상태 타입이 없다는 컴파일 실패를 확인했다.
- 초기 Simulator 조회와 XCTest 실행은 sandbox에서 Simulator 서비스와 로그 디렉터리에
  접근하지 못해 실패했다. 권한이 있는 실행 환경에서 같은 명령을 재실행해 실제
  Simulator 테스트를 수행했다.

## 5. 고려한 대안과 trade-off

1. SwiftUI View에서 `ModelContext`를 직접 사용
   - 코드 수는 적지만 화면이 SwiftData에 결합되고, 저장소 교체나 테스트 대역 주입이 어렵다.

2. 모델 간 SwiftData object relationship을 처음부터 선언
   - 삭제 규칙과 탐색을 프레임워크에 맡길 수 있지만, 아직 정의되지 않은 Feature가
     inverse 관계와 migration 결정을 강제받는다.

3. UUID 참조 필드 + repository protocol
   - 관계 무결성과 cascade delete는 현재 자동 처리하지 않지만, Feature가 독립적으로
     모델을 사용하고 점진적으로 관계 정책을 도입할 수 있다. 이 방식을 선택했다.

## 6. 최종 선택과 근거

`ApplePieApp`이 네 `@Model` 타입을 포함한 `ModelContainer`를 생성하고 WindowGroup에
주입한다. `ProfileFeatureModel`과 `PlacesFeatureModel`은 각각
`UserProfileRepository`, `PlaceRepository`만 받는다. 실제 저장은
`SwiftDataUserProfileRepository`와 `SwiftDataPlaceRepository`처럼 별도 파일의
구현체가 `ModelContext`에 위임한다.

이 경계 덕분에 Feature 테스트는 SwiftData 컨테이너 없이 protocol stub을 주입해
상태 변화를 검증하고, 저장소 테스트는 in-memory SwiftData 컨테이너로 실제
insert/save/fetch 경로를 검증한다.

## 7. 핵심 데이터 흐름

```text
SwiftUI App 시작
  → ApplePieApp이 ModelContainer(UserProfile, FriendCard, Place, VisitRecord) 생성
  → WindowGroup에 modelContainer 주입
  → FeatureModel이 Repository protocol 요청
  → SwiftDataRepository가 ModelContext.insert/fetch/delete/save 수행
  → SwiftData store
```

기본 `ModelContainer` 구성은 디스크 기반 저장소를 사용하므로, 저장된 레코드는 다음
앱 실행에서 같은 schema로 컨테이너가 열릴 때 SwiftData fetch로 읽을 수 있는 구조다.
이는 Apple의 SwiftData 영속성 모델과 일치한다. 다만 이 커밋은 프로세스를 종료한 뒤
다시 실행해 복원되는지를 자동 테스트하지 않았으므로, 재실행 복원은 구현 경로이지
실행으로 검증된 결과는 아니다.

## 8. 중요한 코드 위치와 symbol

- `ApplePie/App/ApplePieApp.swift` — `ApplePieApp.init()`, `modelContainer`
- `ApplePie/Models/UserProfile.swift` — `@Model final class UserProfile`
- `ApplePie/Models/FriendCard.swift` — `@Model final class FriendCard`
- `ApplePie/Models/Place.swift` — `@Model final class Place`
- `ApplePie/Models/VisitRecord.swift` — `@Model final class VisitRecord`
- `ApplePie/Persistence/Protocols/*.swift` — 네 repository protocol의 CRUD 계약
- `ApplePie/Persistence/SwiftData/*.swift` — `SwiftData…Repository`의
  `ModelContext.insert`, `fetch`, `delete`, `save` 구현
- `ApplePie/Features/Profile/ProfileFeatureModel.swift` — `@Observable ProfileFeatureModel`
- `ApplePie/Features/Places/PlacesFeatureModel.swift` — `@Observable PlacesFeatureModel`
- `ApplePieTests/SwiftDataRepositoryTests.swift` — in-memory SwiftData round-trip 테스트
- `ApplePieTests/FeatureModelTests.swift` — protocol stub을 이용한 Feature 의존성 주입 테스트

## 9. 실패 사례와 해결 과정

| 실패 | 원인 | 해결 |
| --- | --- | --- |
| XcodeGen 생성 실패 | `Project.yml`이 없는 빈 저장소 | iOS 17 app/test target을 정의한 `Project.yml` 추가 |
| 모델·저장소·Feature 테스트 컴파일 실패 | 테스트를 먼저 썼고 production symbol이 없었음 | 각각 최소 `@Model`, repository, `@Observable` 구현을 추가 |
| Simulator 접근 실패 | sandbox가 Simulator 서비스와 로그 경로에 접근하지 못함 | 권한이 있는 실행에서 동일 XCTest를 재실행 |

모델 관계는 object relationship으로 시작하지 않았다. 현재 `FriendCard`와
`VisitRecord`는 다른 엔터티를 UUID로 참조한다. 따라서 SwiftData의 inverse 관계,
cascade delete, referential integrity를 구현했다고 주장할 수 없다.

## 10. 검증 방법과 실제 결과

다음 명령을 실제 iOS Simulator 대상으로 실행했다.

```bash
xcodegen generate
xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator'
xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
git check-ignore -q --no-index .worktrees/
```

실제 결과:

- 빌드 성공 (`BUILD SUCCEEDED`)
- XCTest 성공: 11개 실행, 실패 0
- `ModelDefaultsTests`: 4개 기본값 및 참조 ID 테스트 통과
- `SwiftDataRepositoryTests`: 4개 in-memory SwiftData 저장·조회 round-trip 테스트 통과
- `FeatureModelTests`: 2개 protocol 기반 Feature 로딩 테스트 통과
- `ApplePieTests`: root view 생성 테스트 1개 통과
- `.worktrees/` ignore 규칙 검증 통과

## 11. 아직 남은 한계

- 실제 앱 재실행 후 영속 데이터 복원 테스트가 없다.
- `VersionedSchema`와 `SchemaMigrationPlan`을 정의하지 않았다. 필드 타입 변경,
  필수 속성 추가, UUID 참조를 SwiftData relationship으로 전환할 때 자동 migration의
  범위를 넘을 수 있으므로 릴리스 전 versioned schema와 migration test가 필요하다.
- UUID 참조는 현재 고아 레코드 방지, 삭제 규칙, inverse 탐색을 보장하지 않는다.
- repository API는 동기 `throws` 메서드이며 background actor, conflict 해결,
  원격 동기화, 근거리 통신은 구현하지 않았다.
- `updatedAt`은 모델의 준비 필드일 뿐 현재 저장소가 자동 갱신하지 않는다.

## 12. Apple 공식 참고 자료

- [Observable](https://developer.apple.com/documentation/observation/observable) — `@Observable` macro로 observation 지원을 추가하는 방식
- [Observation](https://developer.apple.com/documentation/observation) — 관찰 모델과 UI 업데이트의 분리
- [ModelContainer](https://developer.apple.com/documentation/swiftdata/modelcontainer) — schema, 저장소 구성, 자동 migration 범위
- [ModelContext](https://developer.apple.com/documentation/swiftdata/modelcontext) — fetch, insert, delete, save lifecycle
- [Preserving your app’s model data across launches](https://developer.apple.com/documentation/swiftdata/preserving-your-apps-model-data-across-launches) — `@Model`, 영속 속성, relationship 기본 동작
- [VersionedSchema](https://developer.apple.com/documentation/swiftdata/versionedschema) — schema version 표현

## 13. 면접에서 설명할 핵심 3문장

1. Feature 상태는 `@Observable`로 관리하고 repository protocol만 의존하게 해 UI와 SwiftData 구현을 분리했습니다.
2. SwiftData는 `ModelContainer`와 `ModelContext`를 통해 첫 로컬 저장소로 구현했고, in-memory 컨테이너로 실제 저장·조회 경로를 테스트했습니다.
3. 초기에는 UUID 참조로 Feature 간 소유권을 느슨하게 두었으며, object relationship·migration·재실행 복원 테스트는 이후 schema 정책이 확정될 때 명시적으로 추가할 한계로 남겼습니다.
