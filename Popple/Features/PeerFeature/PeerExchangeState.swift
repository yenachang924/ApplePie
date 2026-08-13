import Foundation

enum PeerExchangePhase: Equatable {
    case idle
    case discovering
    case connecting
    case awaitingAcceptance
    case awaitingIncomingAcceptance
    case awaitingPayload
    case sendingPayload
    case awaitingSaveRequest
    case requestingSave(PeerCardPayload)
    case awaitingCompletion
    case completed
    case failed(String)
}

struct PeerExchangeState: Equatable {
    private(set) var phase: PeerExchangePhase = .idle
    private(set) var pendingIncomingCard: PeerCardPayload?
    private(set) var pendingSaveCard: PeerCardPayload?

    mutating func beginDiscovery() {
        phase = .discovering
        pendingIncomingCard = nil
        pendingSaveCard = nil
    }

    mutating func selectPeer() {
        phase = .connecting
    }

    mutating func sentRequest() {
        phase = .awaitingAcceptance
    }

    mutating func receiveIncomingRequest(_ card: PeerCardPayload) {
        pendingIncomingCard = card
        pendingSaveCard = nil
        phase = .awaitingIncomingAcceptance
    }

    mutating func acceptIncomingRequest() {
        phase = .awaitingPayload
    }

    mutating func receiveAcceptance() {
        phase = .sendingPayload
    }

    mutating func sentProfile() {
        phase = .awaitingSaveRequest
    }

    mutating func receiveIncomingProfile(_ card: PeerCardPayload) {
        pendingSaveCard = card
        phase = .requestingSave(card)
    }

    mutating func sentSaveRequest() {
        phase = .awaitingCompletion
    }

    mutating func complete() {
        phase = .completed
        pendingIncomingCard = nil
        pendingSaveCard = nil
    }

    mutating func fail(_ message: String) {
        phase = .failed(message)
    }

    mutating func reset() {
        phase = .idle
        pendingIncomingCard = nil
        pendingSaveCard = nil
    }
}
