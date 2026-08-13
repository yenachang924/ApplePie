import Foundation

struct PeerCardPayload: Codable, Equatable, Sendable {
    let nickname: String
    let introduction: String
    let hair: String
    let headband: String
    let cardColorHex: String
    let emoji: String

    init(
        nickname: String,
        introduction: String,
        hair: String,
        headband: String,
        cardColorHex: String,
        emoji: String
    ) {
        self.nickname = nickname
        self.introduction = introduction
        self.hair = hair
        self.headband = headband
        self.cardColorHex = cardColorHex
        self.emoji = emoji
    }
}

enum PeerExchangeMessage: Codable, Equatable, Sendable {
    case request(PeerCardPayload)
    case accept
    case profile(PeerCardPayload)
    case saveRequest
    case completion

    private enum CodingKeys: String, CodingKey {
        case kind
        case payload
    }

    private enum Kind: String, Codable {
        case request
        case accept
        case profile
        case saveRequest
        case completion
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        switch try container.decode(Kind.self, forKey: .kind) {
        case .request:
            self = .request(try container.decode(PeerCardPayload.self, forKey: .payload))
        case .accept:
            self = .accept
        case .profile:
            self = .profile(try container.decode(PeerCardPayload.self, forKey: .payload))
        case .saveRequest:
            self = .saveRequest
        case .completion:
            self = .completion
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .request(let payload):
            try container.encode(Kind.request, forKey: .kind)
            try container.encode(payload, forKey: .payload)
        case .accept:
            try container.encode(Kind.accept, forKey: .kind)
        case .profile(let payload):
            try container.encode(Kind.profile, forKey: .kind)
            try container.encode(payload, forKey: .payload)
        case .saveRequest:
            try container.encode(Kind.saveRequest, forKey: .kind)
        case .completion:
            try container.encode(Kind.completion, forKey: .kind)
        }
    }
}

enum PeerMessageFrameError: Error, Equatable {
    case payloadTooLarge
    case invalidPayload
}

enum PeerMessageFrame {
    static let maximumPayloadLength = 65_536

    static func encode(_ message: PeerExchangeMessage) throws -> Data {
        let payload = try JSONEncoder().encode(message)
        guard payload.count <= maximumPayloadLength else {
            throw PeerMessageFrameError.payloadTooLarge
        }

        var length = UInt32(payload.count).bigEndian
        let header = withUnsafeBytes(of: &length) { Data($0) }
        return header + payload
    }

    static func decodeAvailable(from buffer: inout Data) throws -> [PeerExchangeMessage] {
        var messages: [PeerExchangeMessage] = []

        while buffer.count >= MemoryLayout<UInt32>.size {
            let length = buffer.prefix(MemoryLayout<UInt32>.size).reduce(UInt32.zero) {
                ($0 << 8) | UInt32($1)
            }
            guard length <= UInt32(maximumPayloadLength) else {
                throw PeerMessageFrameError.payloadTooLarge
            }

            let frameLength = MemoryLayout<UInt32>.size + Int(length)
            guard buffer.count >= frameLength else {
                break
            }

            let payload = buffer.subdata(in: MemoryLayout<UInt32>.size ..< frameLength)
            buffer.removeSubrange(0 ..< frameLength)

            do {
                messages.append(try JSONDecoder().decode(PeerExchangeMessage.self, from: payload))
            } catch {
                throw PeerMessageFrameError.invalidPayload
            }
        }

        return messages
    }
}
