import Foundation
import Network

struct NearbyPeer: Identifiable, Equatable, Sendable {
    let id: String
    let nickname: String
    fileprivate let endpoint: NWEndpoint
}

enum PeerExchangeServiceEvent: Sendable {
    case peersChanged([NearbyPeer])
    case requestSent
    case incomingRequest(PeerCardPayload)
    case requestAccepted
    case profileSent
    case profileReceived(PeerCardPayload)
    case saveRequestSent
    case completed
    case failed(String)
}

protocol PeerExchangeServicing: AnyObject {
    var onEvent: (@Sendable (UUID, PeerExchangeServiceEvent) -> Void)? { get set }

    func start(sessionID: UUID, localCard: PeerCardPayload) throws
    func stop()
    func select(_ peer: NearbyPeer) throws
    func acceptIncomingRequest()
    func sendSaveRequest()
}

final class PeerExchangeService: PeerExchangeServicing, @unchecked Sendable {
    static let bonjourServiceType = "_applepie-peer._tcp"

    var onEvent: (@Sendable (UUID, PeerExchangeServiceEvent) -> Void)?

    private let identityProvider: any PeerTLSIdentityProviding
    private let queue = DispatchQueue(label: "academy.applepie.peer-exchange")
    private let notificationQueue: DispatchQueue
    private let localInstanceID = UUID().uuidString
    private var activeSessionID: UUID?
    private var localCard: PeerCardPayload?
    private var listener: NWListener?
    private var browser: NWBrowser?
    private var outgoingConnection: NWConnection?
    private var incomingConnection: NWConnection?
    private var receiveBuffers: [ObjectIdentifier: Data] = [:]
    private var connectionPhases: [ObjectIdentifier: ConnectionPhase] = [:]

    init(
        identityProvider: any PeerTLSIdentityProviding,
        notificationQueue: DispatchQueue = .main
    ) {
        self.identityProvider = identityProvider
        self.notificationQueue = notificationQueue
    }

    func start(sessionID: UUID, localCard: PeerCardPayload) throws {
        let listenerParameters = try PeerTLSParametersFactory.make(
            using: identityProvider,
            role: .listener
        )
        let browserParameters = try PeerTLSParametersFactory.make(
            using: identityProvider,
            role: .connector
        )
        let listener = try NWListener(using: listenerParameters, on: .any)
        listener.service = NWListener.Service(
            type: Self.bonjourServiceType,
            txtRecord: NWTXTRecord([
                "id": localInstanceID,
                "nickname": localCard.nickname
            ])
        )
        let browser = NWBrowser(
            for: .bonjourWithTXTRecord(type: Self.bonjourServiceType, domain: nil),
            using: browserParameters
        )

        queue.async { [weak self] in
            guard let self else { return }
            self.stopLocked()
            self.activeSessionID = sessionID
            self.localCard = localCard
            self.listener = listener
            self.browser = browser
            self.configure(listener: listener, sessionID: sessionID)
            self.configure(browser: browser, sessionID: sessionID)
            listener.start(queue: self.queue)
            browser.start(queue: self.queue)
        }
    }

    func stop() {
        queue.async { [weak self] in
            self?.stopLocked()
        }
    }

    func select(_ peer: NearbyPeer) throws {
        let parameters = try PeerTLSParametersFactory.make(
            using: identityProvider,
            role: .connector
        )

        queue.async { [weak self] in
            guard let self, let sessionID = self.activeSessionID else { return }
            self.outgoingConnection?.cancel()
            let connection = NWConnection(to: peer.endpoint, using: parameters)
            self.outgoingConnection = connection
            self.connectionPhases[ObjectIdentifier(connection)] = .outgoingAwaitingAcceptance
            self.configure(connection: connection, role: .outgoing, sessionID: sessionID)
            connection.start(queue: self.queue)
        }
    }

    func acceptIncomingRequest() {
        queue.async { [weak self] in
            guard let self, let sessionID = self.activeSessionID,
                  let connection = self.incomingConnection,
                  self.connectionPhases[ObjectIdentifier(connection)] == .incomingAwaitingProfile else {
                self?.publish(.failed("수락할 교환 요청 연결이 없습니다."), sessionID: self?.activeSessionID)
                return
            }

            self.send(.accept, on: connection) { error in
                if let error {
                    self.publish(.failed(error.localizedDescription), sessionID: sessionID)
                }
            }
        }
    }

    func sendSaveRequest() {
        queue.async { [weak self] in
            guard let self, let sessionID = self.activeSessionID,
                  let connection = self.incomingConnection,
                  self.connectionPhases[ObjectIdentifier(connection)] == .incomingAwaitingCompletion else {
                self?.publish(.failed("저장 요청을 보낼 교환 연결이 없습니다."), sessionID: self?.activeSessionID)
                return
            }

            self.send(.saveRequest, on: connection) { error in
                if let error {
                    self.publish(.failed(error.localizedDescription), sessionID: sessionID)
                } else {
                    self.publish(.saveRequestSent, sessionID: sessionID)
                }
            }
        }
    }

    private func configure(listener: NWListener, sessionID: UUID) {
        listener.newConnectionLimit = 1
        listener.stateUpdateHandler = { [weak self] state in
            guard self?.isActive(sessionID: sessionID) == true else { return }
            switch state {
            case .waiting(let error), .failed(let error):
                self?.publish(.failed(error.localizedDescription), sessionID: sessionID)
            default:
                break
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            guard self?.isActive(sessionID: sessionID) == true else { return }
            self?.accept(connection, sessionID: sessionID)
        }
    }

    private func configure(browser: NWBrowser, sessionID: UUID) {
        browser.stateUpdateHandler = { [weak self] state in
            guard self?.isActive(sessionID: sessionID) == true else { return }
            switch state {
            case .waiting(let error), .failed(let error):
                self?.publish(.failed(error.localizedDescription), sessionID: sessionID)
            default:
                break
            }
        }
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            guard let self, self.isActive(sessionID: sessionID) else { return }
            let peers = results.compactMap(self.peer(from:)).sorted {
                $0.nickname.localizedStandardCompare($1.nickname) == .orderedAscending
            }
            self.publish(.peersChanged(peers), sessionID: sessionID)
        }
    }

    private func accept(_ connection: NWConnection, sessionID: UUID) {
        guard isActive(sessionID: sessionID) else { return }
        incomingConnection?.cancel()
        incomingConnection = connection
        connectionPhases[ObjectIdentifier(connection)] = .incomingAwaitingRequest
        configure(connection: connection, role: .incoming, sessionID: sessionID)
        connection.start(queue: queue)
    }

    private func configure(connection: NWConnection, role: ConnectionRole, sessionID: UUID) {
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            guard let self, let connection, self.isActive(sessionID: sessionID) else { return }

            switch state {
            case .ready:
                self.receiveNext(on: connection, sessionID: sessionID)
                if role == .outgoing {
                    self.sendRequest(on: connection, sessionID: sessionID)
                }
            case .waiting(let error), .failed(let error):
                self.publish(.failed(error.localizedDescription), sessionID: sessionID)
                self.close(connection)
            case .cancelled:
                self.remove(connection)
            default:
                break
            }
        }
    }

    private func sendRequest(on connection: NWConnection, sessionID: UUID) {
        guard isActive(sessionID: sessionID) else { return }
        guard let localCard else {
            publish(.failed("교환할 내 카드가 없습니다."), sessionID: sessionID)
            return
        }

        send(.request(localCard), on: connection) { [weak self] error in
            if let error {
                self?.publish(.failed(error.localizedDescription), sessionID: sessionID)
            } else {
                self?.publish(.requestSent, sessionID: sessionID)
            }
        }
    }

    private func receiveNext(on connection: NWConnection, sessionID: UUID) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: PeerMessageFrame.maximumPayloadLength) { [weak self, weak connection] content, _, isComplete, error in
            guard let self, let connection, self.isActive(sessionID: sessionID) else { return }

            if let error {
                self.publish(.failed(error.localizedDescription), sessionID: sessionID)
                self.close(connection)
                return
            }

            if let content, !content.isEmpty {
                do {
                    let identifier = ObjectIdentifier(connection)
                    var buffer = self.receiveBuffers[identifier, default: Data()]
                    buffer.append(content)
                    let messages = try PeerMessageFrame.decodeAvailable(from: &buffer)
                    self.receiveBuffers[identifier] = buffer
                    for message in messages {
                        guard self.handle(message, from: connection, sessionID: sessionID) else {
                            return
                        }
                    }
                } catch {
                    self.publish(.failed(error.localizedDescription), sessionID: sessionID)
                    self.close(connection)
                    return
                }
            }

            if isComplete {
                let hasTruncatedFrame = !(self.receiveBuffers[ObjectIdentifier(connection)] ?? Data()).isEmpty
                if hasTruncatedFrame {
                    self.publish(.failed("완전하지 않은 교환 메시지를 받았습니다."), sessionID: sessionID)
                }
                self.close(connection)
            } else if self.connectionPhases[ObjectIdentifier(connection)] != nil {
                self.receiveNext(on: connection, sessionID: sessionID)
            }
        }
    }

    @discardableResult
    private func handle(_ message: PeerExchangeMessage, from connection: NWConnection, sessionID: UUID) -> Bool {
        guard isActive(sessionID: sessionID) else {
            return false
        }
        let identifier = ObjectIdentifier(connection)
        guard let phase = connectionPhases[identifier] else {
            return false
        }

        switch (phase, message) {
        case (.incomingAwaitingRequest, .request(let card)):
            connectionPhases[identifier] = .incomingAwaitingProfile
            publish(.incomingRequest(card), sessionID: sessionID)
            return true

        case (.outgoingAwaitingAcceptance, .accept):
            guard let localCard else {
                publish(.failed("교환할 내 카드가 없습니다."), sessionID: sessionID)
                close(connection)
                return false
            }
            connectionPhases[identifier] = .outgoingAwaitingSaveRequest
            publish(.requestAccepted, sessionID: sessionID)
            send(.profile(localCard), on: connection) { [weak self] error in
                if let error {
                    self?.publish(.failed(error.localizedDescription), sessionID: sessionID)
                } else {
                    self?.publish(.profileSent, sessionID: sessionID)
                }
            }
            return true

        case (.incomingAwaitingProfile, .profile(let card)):
            connectionPhases[identifier] = .incomingAwaitingCompletion
            publish(.profileReceived(card), sessionID: sessionID)
            return true

        case (.outgoingAwaitingSaveRequest, .saveRequest):
            send(.completion, on: connection) { [weak self] error in
                if let error {
                    self?.publish(.failed(error.localizedDescription), sessionID: sessionID)
                } else {
                    self?.publish(.completed, sessionID: sessionID)
                }
            }
            return true

        case (.incomingAwaitingCompletion, .completion):
            publish(.completed, sessionID: sessionID)
            close(connection)
            return false

        default:
            publish(.failed("허용되지 않은 교환 메시지 순서입니다."), sessionID: sessionID)
            close(connection)
            return false
        }
    }

    private func send(
        _ message: PeerExchangeMessage,
        on connection: NWConnection,
        completion: @escaping (Error?) -> Void
    ) {
        do {
            let content = try PeerMessageFrame.encode(message)
            connection.send(content: content, completion: .contentProcessed(completion))
        } catch {
            completion(error)
        }
    }

    private func peer(from result: NWBrowser.Result) -> NearbyPeer? {
        guard case let .bonjour(txtRecord) = result.metadata,
              case let .string(identifier)? = txtRecord.getEntry(for: "id"),
              identifier != localInstanceID else {
            return nil
        }

        let nickname: String
        if case let .string(name)? = txtRecord.getEntry(for: "nickname") {
            nickname = name
        } else if case let .service(name, _, _, _) = result.endpoint {
            nickname = name
        } else {
            nickname = "주변 사용자"
        }

        return NearbyPeer(id: identifier, nickname: nickname, endpoint: result.endpoint)
    }

    private func close(_ connection: NWConnection) {
        connection.cancel()
        remove(connection)
    }

    private func remove(_ connection: NWConnection) {
        let identifier = ObjectIdentifier(connection)
        receiveBuffers.removeValue(forKey: identifier)
        connectionPhases.removeValue(forKey: identifier)
        if connection === outgoingConnection {
            outgoingConnection = nil
        }
        if connection === incomingConnection {
            incomingConnection = nil
        }
    }

    private func stopLocked() {
        browser?.cancel()
        listener?.cancel()
        outgoingConnection?.cancel()
        incomingConnection?.cancel()
        browser = nil
        listener = nil
        outgoingConnection = nil
        incomingConnection = nil
        receiveBuffers.removeAll()
        connectionPhases.removeAll()
        activeSessionID = nil
        localCard = nil
    }

    private func isActive(sessionID: UUID) -> Bool {
        activeSessionID == sessionID
    }

    private func publish(_ event: PeerExchangeServiceEvent, sessionID: UUID?) {
        guard let sessionID, isActive(sessionID: sessionID) else { return }
        notificationQueue.async { [weak self] in
            self?.onEvent?(sessionID, event)
        }
    }
}

private enum ConnectionRole: Equatable {
    case incoming
    case outgoing
}

private enum ConnectionPhase: Equatable {
    case incomingAwaitingRequest
    case incomingAwaitingProfile
    case incomingAwaitingCompletion
    case outgoingAwaitingAcceptance
    case outgoingAwaitingSaveRequest
}
