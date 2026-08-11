import Foundation

struct QRCardPayload: Codable, Equatable, Sendable {
    var schemaVersion: Int
    var profileID: UUID
    var nickname: String
    var introduction: String
    var avatarEmoji: String
    var backgroundColorHex: String
    var earnedEmojiIDs: [String]
    var updatedAt: Date
}

extension LocalProfileDraft {
    func qrCardPayload(profileID: UUID, updatedAt: Date = .now) -> QRCardPayload {
        QRCardPayload(
            schemaVersion: 1,
            profileID: profileID,
            nickname: name,
            introduction: introduction,
            avatarEmoji: avatarEmoji,
            backgroundColorHex: backgroundColorHex,
            earnedEmojiIDs: earnedEmojiIDs,
            updatedAt: updatedAt
        )
    }
}
