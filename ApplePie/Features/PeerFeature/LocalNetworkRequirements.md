# Local network and TLS requirements

`PeerFeature` advertises and browses the Bonjour type `_applepie-peer._tcp`.
Before integration, add the following keys to the app target's generated Info.plist configuration. This feature intentionally does not alter app or project settings.

```xml
<key>NSLocalNetworkUsageDescription</key>
<string>주변의 ApplePie 사용자를 찾아 프로필 카드를 교환합니다.</string>
<key>NSBonjourServices</key>
<array>
    <string>_applepie-peer._tcp</string>
</array>
```

Bonjour registration, browsing, and resolution require Local Network permission. If it is denied, Network.framework reports a Bonjour DNS policy error; direct connection attempts can report a local-network-denied path. No Internet connection is required.

## TLS provisioning

The transport uses TCP protected by TLS 1.2 or newer. It loads a `SecIdentity` labelled `academy.applepie.peer-tls` from the device Keychain. Each physical test device needs a distinct leaf identity signed by the same local CA, and both devices must trust that CA. The listener requires peer authentication, so a connecting device must present its own trusted identity. The certificate validation intentionally uses the basic X.509 policy, so peer certificates are validated against the trusted CA without requiring the Bonjour-assigned service name in the certificate SAN.

Do not ship a shared private key, accept every certificate, or bypass CA validation. The integration layer must securely import each device's PKCS#12 identity into Keychain under the label above. Apple documents this local-CA, Keychain identity, and client trust model in [Creating an Identity for Local Network TLS](https://developer.apple.com/documentation/network/creating-an-identity-for-local-network-tls?changes=_6).

## Screen lifetime and two-device test

1. Configure the Info.plist keys and import/trust the TLS identities on two actual iPhones.
2. Install the same app build on both phones. Put them near each other with Wi-Fi and Bluetooth enabled; they do not need Internet access.
3. Enter the exchange screen on both devices. This calls `beginExchange(with:)`, which starts only then the TLS listener and Bonjour browser, with `includePeerToPeer` enabled.
4. Confirm each phone discovers the other by nickname, select one peer, and accept the incoming request on the other phone.
5. Confirm the recipient receives nickname, introduction, hair, headband, card color, and emoji; the integration save-request closure must persist it. The recipient sends a save-request acknowledgement and the initiator returns a completion acknowledgement; both phones give success feedback only after that completion, using a UIKit notification-feedback fallback if Core Haptics is unavailable.
6. Leave the exchange screen on both devices. The screen must call `endExchange()`, which cancels browser, listener, and all open connections.

## Integration requests

- Add every Swift file in `ApplePie/Features/PeerFeature/` and `ApplePieTests/PeerFeatureTests.swift` to the Xcode targets, or regenerate the project from `Project.yml`. The current project has explicit PBX source lists, so new files are not compiled automatically.
- Provide a secure PKCS#12 import/provisioning flow and a trusted local CA for each physical device. Without a Keychain identity, `beginExchange` correctly fails before advertising or browsing.
- Adapt `saveRequest` to the app's profile/FriendCard persistence policy. The current common models have no fields for hair, headband, card color, or emoji, so the feature deliberately does not alter them or perform SwiftData writes.
