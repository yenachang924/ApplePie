# Popple 최소 안정화 설계

## 목표

발표 직전의 `Popple` 앱에 기능이나 디자인을 추가하지 않고, 현재 핵심 사용자 흐름이 Simulator와 실제 iPhone에서 반복 실행되는지 검증한다.

## 범위

- 기존 XCTest 경고 4건을 테스트 코드에서만 제거한다.
  - `featuredSticker`의 MainActor 격리 경고 2건
  - throwing 호출이 없는 `try confirmSave()` 경고 2건
- iPhone 17 Pro Simulator에서 전체 XCTest를 실행한다.
- 실제 iPhone용으로 서명된 앱을 빌드한다.
- Simulator에서 앱을 삭제 후 설치하여 cold launch를 2회 검증한다.
- 첫 실행과 재실행 사이 SwiftData 저장소가 열리고 앱이 종료되지 않는지 확인한다.
- 오프라인 상태에서도 지도, 프로필, QR 생성의 핵심 경로가 네트워크 요청 없이 동작하는지 확인한다.

## 변경하지 않는 것

- UI 레이아웃, 애니메이션, 화면 수
- SwiftData 모델과 저장소 인터페이스
- GPS 100m 방문 판정
- QR payload와 기존 `applepie-card-v1:` 호환 prefix
- `PeerFeature`와 네트워크 기능
- Light/Dark AppIcon 구성
- 외부 프레임워크 및 패키지

## 검증 기준

1. `git diff --check`가 성공한다.
2. 전체 XCTest가 실패 0건으로 종료된다.
3. 빌드 로그에서 이번 안정화 대상 경고 4건이 사라진다.
4. `generic/platform=iOS` 서명 빌드가 exit 0이다.
5. 설치한 Simulator 앱이 cold launch와 두 번째 launch에서 모두 실행 상태를 유지한다.
6. 빌드 산출물의 `CFBundleIdentifier`는 `academy.popple`, 표시 이름은 `Popple`, 아이콘 이름은 `AppIcon`이다.

## 오류 처리

- 새 테스트 실패가 나오면 기능 코드를 즉시 수정하지 않고 실패 원인을 재현·분류한다.
- Simulator 서비스 오류는 앱 오류와 분리해 권한 있는 환경에서 동일 명령을 재실행한다.
- 실제 기기 서명 실패는 코드 오류와 분리해 Team, profile, bundle identifier를 확인한다.

## 완료 산출물

- 테스트 경고만 제거한 최소 코드 변경
- 전체 테스트·서명 빌드·반복 실행 검증 기록
- 별도 안정화 Git 커밋
