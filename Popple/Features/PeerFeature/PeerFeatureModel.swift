import Foundation
import Observation

@MainActor
@Observable
final class PeerFeatureModel {
    private let service: any PeerExchangeServicing
    private let feedback: any PeerSuccessFeedback
    private let saveRequest: (PeerCardPayload) -> Void

    private(set) var exchangeState = PeerExchangeState()
    private(set) var nearbyPeers: [NearbyPeer] = []
    private var activeSessionID: UUID?

    init(
        identityProvider: any PeerTLSIdentityProviding = KeychainPeerTLSIdentityProvider(),
        feedback: (any PeerSuccessFeedback)? = nil,
        saveRequest: @escaping (PeerCardPayload) -> Void = { _ in }
    ) {
        let service = PeerExchangeService(identityProvider: identityProvider)
        self.service = service
        self.feedback = feedback ?? PeerHapticFeedback()
        self.saveRequest = saveRequest
        configureEvents()
    }

    init(
        service: any PeerExchangeServicing,
        feedback: any PeerSuccessFeedback,
        saveRequest: @escaping (PeerCardPayload) -> Void = { _ in }
    ) {
        self.service = service
        self.feedback = feedback
        self.saveRequest = saveRequest
        configureEvents()
    }

    isolated deinit {
        service.stop()
    }

    func beginExchange(with localCard: PeerCardPayload) {
        let sessionID = UUID()
        activeSessionID = sessionID
        exchangeState.beginDiscovery()

        do {
            try service.start(sessionID: sessionID, localCard: localCard)
        } catch {
            activeSessionID = nil
            exchangeState.fail(error.localizedDescription)
        }
    }

    func endExchange() {
        activeSessionID = nil
        service.stop()
        nearbyPeers = []
        exchangeState.reset()
    }

    func select(_ peer: NearbyPeer) {
        exchangeState.selectPeer()

        do {
            try service.select(peer)
        } catch {
            exchangeState.fail(error.localizedDescription)
        }
    }

    func acceptIncomingRequest() {
        exchangeState.acceptIncomingRequest()
        service.acceptIncomingRequest()
    }

    private func configureEvents() {
        service.onEvent = { [weak self] sessionID, event in
            Task { @MainActor [weak self] in
                self?.handle(event, sessionID: sessionID)
            }
        }
    }

    private func handle(_ event: PeerExchangeServiceEvent, sessionID: UUID) {
        guard activeSessionID == sessionID else { return }

        switch event {
        case .peersChanged(let peers):
            nearbyPeers = peers
        case .requestSent:
            exchangeState.sentRequest()
        case .incomingRequest(let card):
            exchangeState.receiveIncomingRequest(card)
        case .requestAccepted:
            exchangeState.receiveAcceptance()
        case .profileSent:
            exchangeState.sentProfile()
        case .profileReceived(let card):
            exchangeState.receiveIncomingProfile(card)
            saveRequest(card)
            service.sendSaveRequest()
        case .saveRequestSent:
            exchangeState.sentSaveRequest()
        case .completed:
            guard exchangeState.phase != .completed else { return }
            exchangeState.complete()
            feedback.playSuccess()
        case .failed(let message):
            exchangeState.fail(message)
        }
    }
}
