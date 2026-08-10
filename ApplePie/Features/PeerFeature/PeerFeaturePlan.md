# PeerFeature Implementation Plan

> **For agentic workers:** Execute test-first. This feature owns only this directory and its related test file.

**Goal:** Discover nearby ApplePie users and exchange a profile card securely over a local, peer-to-peer Bonjour connection.

**Architecture:** `PeerExchangeService` owns the short-lived `NWListener`, `NWBrowser`, and `NWConnection` objects. `PeerFeatureModel` exposes user-interface state and converts a received payload into a storage request callback, leaving SwiftData and app composition to the integration agent. Framed Codable messages prevent TCP packet boundaries from changing protocol semantics.

**Tech Stack:** Swift 6, Network, Security, CoreHaptics, UIKit fallback, XCTest.

## Global Constraints

- Support iOS 17.0 and later.
- Use `NWBrowser`, `NWListener`, and `NWConnection`: the iOS 26 `NetworkBrowser`, `NetworkListener`, and `NetworkConnection` APIs cannot support this project's deployment target.
- Create TLS parameters with a Keychain-provided `SecIdentity`, TLS 1.2 minimum, and `includePeerToPeer = true`.
- Start discovery and advertising only from `beginExchange`, and cancel all network objects from `endExchange`.
- Do not edit `Models/**`, app entry points, or project configuration.
- Do not write received data directly to SwiftData; invoke the supplied save-request closure instead.

## Tasks

### Task 1: Value protocol and state

- [ ] Add failing tests for complete card payload framing, oversized-frame rejection, and request-to-save state transitions.
- [ ] Add Codable payload/message/frame types and a pure exchange state reducer.
- [ ] Run the focused tests.

### Task 2: Local peer transport

- [ ] Add a Keychain TLS identity provider and TLS parameter factory.
- [ ] Advertise `_applepie-peer._tcp` with a TXT record, browse the same service, and exclude the local instance identifier.
- [ ] Create/receive TLS connections, exchange request/accept/payload messages, and cancel every connection when the session ends.

### Task 3: Feature state and feedback

- [ ] Add `PeerFeatureModel` methods for entering/leaving the exchange screen, choosing a peer, accepting an incoming request, and saving a received payload through a callback.
- [ ] Add Core Haptics success feedback with a UIKit notification-feedback fallback.

### Task 4: Deployment handoff

- [ ] Document required Info.plist keys, Keychain TLS identity provisioning, and two-device test procedure.
- [ ] Record the integration-only Xcode target membership and persistence adapter requirements.

## Self-Review

- Every requested data field is part of `PeerCardPayload`.
- The design never relies on Internet connectivity and allows peer-to-peer link technologies.
- TLS is not treated as secure until each device has a trusted local-CA identity installed.
- The feature's only persistence action is a callback, preserving the model and app-entry ownership boundaries.
