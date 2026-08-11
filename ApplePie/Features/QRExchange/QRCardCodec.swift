import Foundation

enum QRCardCodec {
    static let prefix = "applepie-card-v1:"
    static let maxEncodedBytes = 2_048
    static let supportedSchemaVersion = 1

    static func encode(_ payload: QRCardPayload) throws -> String {
        let validatedPayload = try validate(payload)
        let data = try encoder.encode(validatedPayload)
        let encoded = data.base64URLEncodedString()
        let result = prefix + encoded

        guard result.lengthOfBytes(using: .utf8) <= maxEncodedBytes else {
            throw QRCardCodecError.encodedPayloadTooLarge
        }

        return result
    }

    static func decode(_ string: String) throws -> QRCardPayload {
        guard string.lengthOfBytes(using: .utf8) <= maxEncodedBytes else {
            throw QRCardCodecError.encodedPayloadTooLarge
        }

        guard string.hasPrefix(prefix) else {
            throw QRCardCodecError.foreignPrefix
        }

        let encodedPayload = String(string.dropFirst(prefix.count))
        guard let data = Data(base64URLString: encodedPayload) else {
            throw QRCardCodecError.invalidEncoding
        }

        do {
            let payload = try decoder.decode(QRCardPayload.self, from: data)
            return try validate(payload)
        } catch let error as QRCardCodecError {
            throw error
        } catch {
            throw QRCardCodecError.invalidPayload
        }
    }

    @discardableResult
    static func validate(_ payload: QRCardPayload) throws -> QRCardPayload {
        guard payload.schemaVersion == supportedSchemaVersion else {
            throw QRCardCodecError.unsupportedSchemaVersion(payload.schemaVersion)
        }

        let trimmedNickname = payload.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedNickname.isEmpty else {
            throw QRCardCodecError.emptyNickname
        }

        guard payload.nickname.count <= ProfilePresets.editorNameLimit else {
            throw QRCardCodecError.nicknameTooLong
        }

        guard payload.introduction.count <= ProfilePresets.editorIntroductionLimit else {
            throw QRCardCodecError.introductionTooLong
        }

        guard ProfilePresets.avatarEmojis.contains(payload.avatarEmoji) else {
            throw QRCardCodecError.invalidAvatarEmoji(payload.avatarEmoji)
        }

        guard payload.backgroundColorHex.wholeMatch(of: /^#[0-9A-Fa-f]{6}$/) != nil else {
            throw QRCardCodecError.invalidBackgroundColor(payload.backgroundColorHex)
        }

        let knownRewardIDs = Set(PohangPlaceCatalog.places.map(\.rewardEmojiID))
        var seenRewardIDs = Set<String>()

        for rewardID in payload.earnedEmojiIDs {
            guard knownRewardIDs.contains(rewardID) else {
                throw QRCardCodecError.invalidRewardIdentifier(rewardID)
            }

            guard seenRewardIDs.insert(rewardID).inserted else {
                throw QRCardCodecError.duplicateRewardIdentifier(rewardID)
            }
        }

        return payload
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return decoder
    }()
}

enum QRCardCodecError: Error, Equatable {
    case duplicateRewardIdentifier(String)
    case emptyNickname
    case encodedPayloadTooLarge
    case foreignPrefix
    case introductionTooLong
    case invalidAvatarEmoji(String)
    case invalidBackgroundColor(String)
    case invalidEncoding
    case invalidPayload
    case invalidRewardIdentifier(String)
    case nicknameTooLong
    case unsupportedSchemaVersion(Int)
}

extension QRCardCodecError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .duplicateRewardIdentifier:
            "중복된 보상 이모지가 포함되어 있어요."
        case .emptyNickname:
            "닉네임을 비워둘 수 없어요."
        case .encodedPayloadTooLarge:
            "QR payload가 너무 커서 생성할 수 없어요."
        case .foreignPrefix:
            "ApplePie 카드 QR이 아니에요."
        case .introductionTooLong:
            "소개는 120자 이하여야 해요."
        case .invalidAvatarEmoji:
            "지원하지 않는 아바타 이모지예요."
        case .invalidBackgroundColor:
            "배경색 형식이 올바르지 않아요."
        case .invalidEncoding:
            "QR 문자열을 읽을 수 없어요."
        case .invalidPayload:
            "QR payload가 손상되었어요."
        case .invalidRewardIdentifier:
            "지원하지 않는 보상 이모지가 포함되어 있어요."
        case .nicknameTooLong:
            "닉네임은 30자 이하여야 해요."
        case .unsupportedSchemaVersion:
            "지원하지 않는 카드 버전이에요."
        }
    }
}

private extension Data {
    init?(base64URLString: String) {
        guard !base64URLString.isEmpty else { return nil }

        var base64 = base64URLString
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        let remainder = base64.count % 4
        if remainder != 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }

        self.init(base64Encoded: base64)
    }

    func base64URLEncodedString() -> String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
