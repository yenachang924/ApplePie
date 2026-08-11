# Day 6 — App Build on Device 검증 기록

## 자동 검증

- 대상: `장예나의 iPhone` (`00008110-0000788621FA401E`)
- Device signing build: exit 0
- 실행 명령: `xcodebuild build ... -destination id=00008110-0000788621FA401E`
- Device focused tests: `MapFeatureTests`, `FeatureModelTests`, exit 0
- 첫 실행은 기기 잠금 때문에 대기했으며, 잠금 해제 후 test runner가 정상 종료됐다.

## 트러블슈팅

`devicectl` 직접 설치·실행은 앱 오류가 아니라 macOS `CoreDeviceService` 초기화 timeout으로 실패했다. 반면 같은 기기를 대상으로 한 Xcode build와 test는 성공했으므로 코드·서명 단계와 CLI 기기 서비스 문제를 분리해 판단했다. Xcode 프로젝트를 열어 수동 Run 경로를 준비했다.

## 실기기 수동 체크리스트

- [ ] 최초 위치 권한을 허용하고 GPS 상태 capsule이 변경되는가?
- [ ] 핀 선택 후 100m 밖에서는 인증이 거절되는가?
- [ ] 테스트 장소 위치에서 인증하면 해당 행정구역 한 조각만 짙어지는가?
- [ ] reward overlay와 햅틱이 한 번 나타나는가?
- [ ] compact profile sheet를 위로 끌면 친구 카드 목록이 나타나는가?
- [ ] 캐릭터·배경색·대표 sticker를 바꾸고 확인하면 재실행 후 유지되는가?
- [ ] QR을 생성하고 두 번째 iPhone에서 스캔하면 친구 카드가 저장되는가?
- [ ] 비행기 모드에서도 지도·프로필·QR 핵심 흐름이 동작하는가?

## 현재 판정

App Build on Device와 focused test 배포는 확인했다. GPS 정확도, 햅틱, 카메라 QR 교환은 실제 조작 증거가 필요하므로 아직 완료로 표시하지 않는다.
