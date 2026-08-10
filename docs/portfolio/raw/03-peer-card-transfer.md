# Agent 3 — 근거리 통신·햅틱: TLS 기반 프로필 카드 교환

## 1. 해결하려던 사용자 문제

인터넷이나 서버에 의존하지 않고, 서로 가까이 있는 두 사용자가 프로필 카드를 발견하고 상대의 동의를 받은 뒤 교환할 수 있어야 했다. 교환 성공은 화면만으로 끝내지 않고 햅틱으로도 즉시 알려야 했다.

## 2. 기술적 제약

- 구현 대상은 `PeerFeature/**`와 해당 테스트로 제한됐다. 앱 진입점, 공통 모델, 프로젝트 설정은 소유 범위 밖이라 수정하지 않았다.
- 배포 대상은 iOS 17이다. iOS 26 계열의 `NetworkBrowser`/`NetworkListener`/`NetworkConnection`은 가용성 범위를 넘으므로, iOS 17에서 사용할 수 있는 `NWBrowser`/`NWListener`/`NWConnection`을 사용했다.
- 로컬 네트워크 탐색은 사용자의 권한과 `NSLocalNetworkUsageDescription`, `NSBonjourServices` 설정이 필요하다. 이 설정은 앱 설정 소유자에게 요청 사항으로 남겼다.
- TLS는 코드만으로 신뢰를 만들 수 없다. 두 기기가 신뢰하는 로컬 CA와 각 기기 신원(identity) 공급이 필요하다.
- 현재 Xcode 프로젝트는 소스 파일을 명시적으로 target에 등록한다. 소유 범위를 지키기 위해 프로젝트 파일을 수정하지 않았으므로, 새 PeerFeature 소스와 XCTest는 현재 앱 target에 아직 포함되지 않는다.

## 3. 최초 가설

Bonjour로 주변 서비스를 찾고 TCP 연결 하나를 만든 다음, JSON 카드 데이터를 주고받으면 요구사항을 충족할 수 있다고 봤다. 통신 책임은 서비스에, 저장 결정은 상위 앱 계층에 남겨 결합을 낮추는 방향을 세웠다.

## 4. 실제로 발견한 문제

- TCP는 메시지 경계를 보존하지 않는다. 한 번의 `receive`가 JSON 한 개와 정확히 일치한다는 가정은 성립하지 않아 길이 접두(frame) 프로토콜이 필요했다.
- 처음에는 TLS 서버 인증만으로도 충분해 보였지만, 수신자가 어떤 피어든 받아들이면 신뢰 경계가 약하다. 코드 리뷰에서 listener도 peer authentication을 요구하도록 보완했다.
- 화면을 닫고 새 교환을 시작한 뒤, 이전 `NWConnection` 콜백이 도착할 수 있다. 서비스와 모델 모두 세션 식별자로 오래된 콜백을 무시해야 했다.
- `NWConnection`의 `.waiting`/`.failed` 및 중간에 끊긴 frame을 명시적으로 실패 상태로 바꾸지 않으면, UI가 진행 중으로 남을 수 있다.
- 현재 target membership 제약 때문에 Xcode의 전체 build/test 성공만으로 새 파일을 컴파일·실행했다고 말할 수 없었다. 별도의 iOS SDK type-check와 독립 계약 실행을 추가로 수행했다.

## 5. 고려한 대안과 trade-off

| 선택지 | 장점 | 한계와 판단 |
| --- | --- | --- |
| MultipeerConnectivity의 `MCSession` | 고수준 세션 API | Apple 문서에서 `MCSession`은 deprecated이며 Network framework 사용을 안내한다. Bonjour, TLS, 연결 수명과 신뢰 정책을 명시적으로 다뤄야 하는 이 기능에는 Network framework가 더 적합했다. 프레임워크 전체가 일괄 폐기됐다고 과장하지 않고, 이 API의 문서상 deprecation을 선택 근거로 삼았다. |
| 경계 없는 JSON 스트림 | 구현량이 작다 | TCP 분할·병합 상황에서 복호화 경계가 불명확하다. 4바이트 big-endian 길이와 최대 크기 검증을 둔 frame을 선택했다. |
| TLS 미적용 또는 서버만 인증 | 초기 설정이 단순하다 | 임의 피어가 수신 endpoint에 연결할 여지가 남는다. 양쪽이 로컬 CA에 의해 검증된 identity를 제시하는 상호 인증을 선택했다. |
| 수신 서비스가 SwiftData에 직접 저장 | 호출 단계가 짧다 | 네트워크와 영속성 정책, 중복 판단을 결합한다. 서비스는 `saveRequested` 이벤트만 내고, 앱 통합 계층이 SwiftData 저장과 중복 정책을 담당하도록 분리했다. |
| 연결 상시 유지 | 재연결 지연이 작다 | 불필요한 탐색·연결과 전력 사용이 지속된다. 교환 화면 수명에만 listener/browser/connection을 유지한다. |
| 최신 iOS 26 Network API | 더 새로운 API 표면 | iOS 17 지원 목표와 맞지 않는다. 최신 API를 검토하되 현재 최소 OS에서 동작하는 NW 계열을 선택했다. |

## 6. 최종 선택과 근거

`PeerExchangeService`는 Bonjour service type `_applepie-peer._tcp`로 `NWListener`를 열고 `NWBrowser`로 발견한다. 양쪽 모두 `NWParameters`의 TLS+TCP 조합을 사용하며 `includePeerToPeer`, `acceptLocalOnly`, `prohibitExpensivePaths`를 설정한다. 따라서 인터넷 경로를 찾는 설계가 아니라, 로컬 네트워크와 peer-to-peer 인터페이스에서의 발견·연결을 의도한다.

TLS는 `KeychainPeerTLSIdentityProvider`가 제공하는 로컬 identity와 `PeerTLSParametersFactory.make(using:role:)`의 verify block으로 구성했다. 신뢰하는 CA가 서명한 인증서를 받은 경우에만 검증을 완료하며, listener role도 peer authentication을 요구한다. 이는 전송 중 암호화와 피어 인증의 범위를 다루지만, CA 배포·회전·폐기는 별도 운영 책임이다.

카드 교환은 상태 전이로 제한했다. `request → accept → profile → saveRequest → completion` 외의 메시지는 연결 오류로 처리한다. 성공 햅틱은 단순히 수신 성공이 아니라 상대 완료 acknowledgement까지 받은 protocol completion 상태에서만 발생한다.

## 7. 핵심 데이터 흐름

```text
교환 화면 진입
  → listener 시작 + Bonjour browser 시작
  → TXT record(id, nickname)로 피어 목록 표시
  → 사용자가 피어 선택, TLS 연결
  → request(card) → accept → profile(card)
  → saveRequest(card)를 상위 계층에 전달
  → 상위 계층이 저장을 결정·수행한 뒤 saveCompleted
  → completion acknowledgement 수신 → 성공 햅틱 → 화면 이탈 시 모든 연결 취소
```

`PeerCardPayload`에는 닉네임, 소개, 머리, 머리띠, 카드 색상, 이모티콘이 포함된다. `PeerMessageFrame`은 `JSONEncoder`로 message를 부호화하고 4바이트 길이를 앞에 붙인다. decode 시 최대 64 KiB, 길이 변환, 불완전 frame, JSON decode를 검사한다. 유효하지 않거나 순서에 맞지 않는 데이터는 저장 요청으로 넘기지 않고 연결을 닫는다.

## 8. 중요한 코드 위치와 symbol

| 위치 | 핵심 symbol | 책임 |
| --- | --- | --- |
| `ApplePie/Features/PeerFeature/PeerCardPayload.swift` | `PeerCardPayload`, `PeerMessage`, `PeerMessageFrame` | 카드 schema, Codable message, frame 부호화·복호화·크기 검증 |
| `ApplePie/Features/PeerFeature/PeerExchangeState.swift` | `PeerExchangeState` | 수락·프로필·저장 요청·완료 acknowledgement의 허용 순서 |
| `ApplePie/Features/PeerFeature/PeerExchangeService.swift` | `PeerExchangeService`, `PeerExchangeServicing`, `PeerExchangeServiceEvent` | Bonjour 발견, TLS 연결, 송수신, session ID 기반 stale callback 차단 |
| `ApplePie/Features/PeerFeature/PeerTLSIdentityProvider.swift` | `KeychainPeerTLSIdentityProvider`, `PeerTLSParametersFactory.make(using:role:)` | Keychain identity 취득과 TLS 1.2 이상·상호 검증 파라미터 구성 |
| `ApplePie/Features/PeerFeature/PeerFeatureModel.swift` | `PeerFeatureModel.beginExchange(with:)`, `endExchange()` | 화면 수명과 서비스 수명 연결, 저장 요청을 외부 callback으로 전달 |
| `ApplePie/Features/PeerFeature/PeerHapticFeedback.swift` | `CoreHapticsPeerHapticFeedback.playSuccess()` | Core Haptics 성공 신호와 UIKit notification feedback fallback |
| `ApplePie/Features/PeerFeature/LocalNetworkRequirements.md` | 로컬 네트워크 설정·실기기 절차 | Info.plist, Bonjour type, 인증서 준비의 통합 요청 사항 |
| `ApplePieTests/PeerFeatureTests.swift` | payload/frame/state contract test | codec과 상태 전이의 기대 동작 정의 |

## 9. 실패 사례와 해결 과정

1. **메시지 단위 수신 가정** — 초기 가설처럼 JSON을 수신 단위로 바로 decode하면 TCP가 데이터를 나누거나 합쳐 보낼 때 실패한다. `PeerMessageFrame.decodeAvailable(from:)`가 완성된 frame만 꺼내고 나머지 버퍼를 보존하도록 바꿨다.
2. **listener의 인증 요구 누락** — 최초 구현은 outgoing connection 검증 중심이었다. 리뷰에서 수신 endpoint도 인증된 피어만 허용해야 한다는 지적을 받았고, listener TLS 옵션에 peer authentication 요구를 추가했다.
3. **이전 세션 callback의 상태 오염** — stop 후에도 비동기 Network callback이 도착할 수 있다. 서비스의 session ID와 모델의 active session ID를 비교해 현재 세션만 이벤트를 전달하도록 보완했다.
4. **완료 시점의 모호함** — profile 수신이나 저장 요청 전달만으로 햅틱을 울리면, 상대가 완료를 확인하기 전 성공을 오인한다. `completion` acknowledgement 후에만 `playSuccess()`를 호출하도록 상태를 나눴다.
5. **Xcode test의 범위 착시** — 프로젝트 target에 새 파일을 등록하지 않았기 때문에 전체 XCTest 성공은 기존 테스트 11개 결과다. 새 코드는 iOS SDK type-check와 독립 계약 실행으로 확인했고, target 통합 뒤 XCTest 실행이 남아 있다.

## 10. 검증 방법과 실제 결과

| 검증 | 실제 결과 |
| --- | --- |
| 기존 baseline iOS build | `xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator'` 성공 |
| 전체 기존 XCTest | iPhone 17 Pro Simulator에서 11 tests, 0 failures. PeerFeature 파일이 target member가 아니므로 이 결과에 신규 PeerFeature XCTest는 포함되지 않음 |
| PeerFeature iOS SDK type-check | `PeerCardPayload.swift`, `PeerExchangeState.swift`, `PeerTLSIdentityProvider.swift`, `PeerExchangeService.swift`, `PeerHapticFeedback.swift`, `PeerFeatureModel.swift`를 iOS 17 Simulator SDK 대상으로 type-check하여 성공 |
| protocol 계약 실행 | 카드 frame round-trip, 불완전 frame 처리, request→accept→profile→save 요청 상태 전이를 독립 Swift 실행으로 확인 |
| 코드 리뷰 | TLS 상호 인증, message 순서, completion 의미, stale callback을 점검받고 보완 후 “Ready” 판정 |
| 두 실제 iPhone | **미실행.** Info.plist 설정, target membership, 신뢰 CA/identity 준비가 아직 통합되지 않아 실제 기기 성공 결과는 주장할 수 없음 |

## 11. 아직 남은 한계

- 앱 통합 담당자가 PeerFeature 파일과 테스트를 target에 등록하고, `NSLocalNetworkUsageDescription` 및 `NSBonjourServices`를 추가해야 한다.
- 두 실제 iPhone에서 동일 로컬 네트워크 또는 지원되는 peer-to-peer 경로, 로컬 네트워크 권한, 상호 신뢰되는 identity를 준비해 실제 발견·수락·전송·햅틱을 검증해야 한다.
- 중복 카드 방지는 구현하지 않았다. payload에 영속적인 카드 ID나 송신자 ID 기반의 중복 키가 없고, SwiftData 저장 계층도 이 feature의 소유 범위 밖이다.
- 명시적인 timeout, 지수 backoff, 자동 재시도 UI는 구현하지 않았다. 현재는 연결 `waiting`/`failed`, 불완전 frame, 순서 위반을 failure로 표면화하고 연결을 정리한다.
- 연결 중단 복구는 사용자가 화면에서 다시 교환을 시작하는 수준이다. 자동 재연결 정책은 향후 UX·배터리·신뢰 정책을 정한 뒤 추가해야 한다.
- Core Haptics의 실제 재생은 지원 하드웨어와 실기기에서 확인하지 않았다. 엔진 생성 또는 패턴 재생 실패 시 시스템 notification feedback fallback 경로만 코드로 제공한다.
- TLS verify block은 신뢰 CA 체인 여부를 기준으로 한다. certificate pinning, 신원 회전, 폐기 목록, 공격자 모델별 추가 정책은 후속 보안 설계가 필요하다.

## 12. Apple 공식 참고 자료

- [Building a custom peer-to-peer protocol](https://developer.apple.com/documentation/Network/building-a-custom-peer-to-peer-protocol) — Bonjour와 TLS를 사용한 iOS/iPadOS peer-to-peer protocol 설계.
- [MCSession](https://developer.apple.com/documentation/multipeerconnectivity/mcsession) — `MCSession` deprecation과 Network framework 사용 안내.
- [Understanding local network privacy (TN3179)](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy) — Local Network 권한, Bonjour 선언, 실기기 검증의 필요성.
- [Creating an identity for local network TLS](https://developer.apple.com/documentation/network/creating-an-identity-for-local-network-tls) — 로컬 CA, identity, TLS 신뢰 구성.
- [NWParameters.includePeerToPeer](https://developer.apple.com/documentation/network/nwparameters/includepeertopeer) — peer-to-peer 인터페이스 사용 설정.
- [Preparing your app to play haptics](https://developer.apple.com/documentation/corehaptics/preparing-your-app-to-play-haptics) — Core Haptics 준비와 지원 여부 고려.
- [UINotificationFeedbackGenerator](https://developer.apple.com/documentation/uikit/uinotificationfeedbackgenerator) — 시스템 notification feedback fallback.

## 13. 면접에서 설명할 핵심 3문장

1. `MCSession` 문서의 deprecation 안내와 통신 제어 요구를 근거로 Network framework를 선택하고, Bonjour 발견부터 TLS 연결·종료까지 연결 수명을 교환 화면에 한정했습니다.
2. TCP의 메시지 경계 부재를 길이 접두 frame과 64 KiB 상한으로 해결하고, 상태 전이와 session ID로 순서 위반 및 오래된 비동기 callback이 저장 흐름에 닿지 않게 했습니다.
3. 네트워크 서비스는 수신 카드의 저장을 직접 수행하지 않고 저장 요청만 전달하며, 상대 완료 acknowledgement 후에만 Core Haptics 또는 시스템 fallback으로 성공 상태를 전달하도록 분리했습니다.
