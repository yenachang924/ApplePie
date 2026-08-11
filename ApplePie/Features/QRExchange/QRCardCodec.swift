import Foundation

enum QRCardValidationPolicy {
    static let minimumUpdatedAt = Date(timeIntervalSince1970: 1_577_836_800) // 2020-01-01T00:00:00Z
    static let maxFutureDrift: TimeInterval = 60 * 60 * 24 * 30
}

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

    static func decode(_ string: String, referenceDate: Date = .now) throws -> QRCardPayload {
        guard string.lengthOfBytes(using: .utf8) <= maxEncodedBytes else {
            throw QRCardCodecError.encodedPayloadTooLarge
        }

        guard string.hasPrefix(prefix) else {
            throw QRCardCodecError.foreignPrefix
        }

        let encodedPayload = String(string.dropFirst(prefix.count))
        guard encodedPayload.wholeMatch(of: /^[A-Za-z0-9_-]+$/) != nil else {
            throw QRCardCodecError.invalidEncoding
        }

        guard let data = Data(base64URLString: encodedPayload) else {
            throw QRCardCodecError.invalidEncoding
        }

        guard data.base64URLEncodedString() == encodedPayload else {
            throw QRCardCodecError.nonCanonicalEncoding
        }

        do {
            let payload = try decoder.decode(QRCardPayload.self, from: data)
            return try validate(payload, referenceDate: referenceDate)
        } catch let error as QRCardCodecError {
            throw error
        } catch {
            throw QRCardCodecError.invalidPayload
        }
    }

    @discardableResult
    static func validate(_ payload: QRCardPayload, referenceDate: Date = .now) throws -> QRCardPayload {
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

        if let featuredRewardEmojiID = payload.featuredRewardEmojiID {
            guard knownRewardIDs.contains(featuredRewardEmojiID) else {
                throw QRCardCodecError.invalidRewardIdentifier(featuredRewardEmojiID)
            }

            guard seenRewardIDs.contains(featuredRewardEmojiID) else {
                throw QRCardCodecError.invalidFeaturedRewardIdentifier(featuredRewardEmojiID)
            }
        }

        let updatedTimeInterval = payload.updatedAt.timeIntervalSince1970
        guard updatedTimeInterval.isFinite else {
            throw QRCardCodecError.invalidUpdatedAt
        }

        guard payload.updatedAt >= QRCardValidationPolicy.minimumUpdatedAt else {
            throw QRCardCodecError.updatedAtTooOld
        }

        guard payload.updatedAt <= referenceDate.addingTimeInterval(QRCardValidationPolicy.maxFutureDrift) else {
            throw QRCardCodecError.updatedAtTooFarInFuture
        }

        return payload
    }

    static func shouldAcceptIncomingUpdate(
        _ incoming: QRCardPayload,
        replacingExistingUpdatedAt existingUpdatedAt: Date?,
        referenceDate: Date = .now
    ) throws -> Bool {
        let validatedIncoming = try validate(incoming, referenceDate: referenceDate)

        guard let existingUpdatedAt else {
            return true
        }

        return validatedIncoming.updatedAt > existingUpdatedAt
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
    case invalidFeaturedRewardIdentifier(String)
    case invalidRewardIdentifier(String)
    case invalidUpdatedAt
    case nicknameTooLong
    case nonCanonicalEncoding
    case unsupportedSchemaVersion(Int)
    case updatedAtTooFarInFuture
    case updatedAtTooOld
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
        case .invalidFeaturedRewardIdentifier:
            "대표 스티커는 획득한 보상 안에서만 고를 수 있어요."
        case .invalidRewardIdentifier:
            "지원하지 않는 보상 이모지가 포함되어 있어요."
        case .invalidUpdatedAt:
            "카드 갱신 시간이 올바르지 않아요."
        case .nicknameTooLong:
            "닉네임은 30자 이하여야 해요."
        case .nonCanonicalEncoding:
            "QR 인코딩 형식이 올바르지 않아요."
        case .unsupportedSchemaVersion:
            "지원하지 않는 카드 버전이에요."
        case .updatedAtTooFarInFuture:
            "미래 시각의 카드라서 저장할 수 없어요."
        case .updatedAtTooOld:
            "지원 범위를 벗어난 오래된 카드예요."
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
