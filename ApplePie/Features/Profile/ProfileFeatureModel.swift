import Foundation
import Observation
import SwiftUI

@Observable
final class ProfileFeatureModel {
    private let repository: any UserProfileRepository
    private(set) var profile: UserProfile?

    init(repository: any UserProfileRepository) {
        self.repository = repository
    }

    func load(id: UUID) throws {
        profile = try repository.fetch(id: id)
    }
}

struct LocalProfileDraft: Equatable {
    var name: String
    var introduction: String
    var avatarEmoji: String
    var backgroundColorHex: String
    var earnedEmojiIDs: [String]

    static let preview = LocalProfileDraft(
        name: ProfilePresets.defaultDisplayName,
        introduction: ProfilePresets.defaultIntroduction,
        avatarEmoji: ProfilePresets.defaultAvatarEmoji,
        backgroundColorHex: ProfilePresets.defaultBackgroundColorHex,
        earnedEmojiIDs: ProfilePresets.defaultEarnedEmojiIDs
    )

    var peerCardPayload: PeerCardPayload {
        PeerCardPayload(
            nickname: name,
            introduction: introduction,
            hair: ProfilePresets.peerCompatibilityHair,
            headband: ProfilePresets.peerCompatibilityHeadband,
            cardColorHex: backgroundColorHex,
            emoji: avatarEmoji
        )
    }
}

struct ProfileEditorSession: Equatable {
    private(set) var saved: LocalProfileDraft
    var draft: LocalProfileDraft

    init(saved: LocalProfileDraft) {
        self.saved = saved
        self.draft = saved
    }

    mutating func cancel() {
        draft = saved
    }

    mutating func commit() {
        saved = draft
    }
}

enum ProfileSheetPresentation {
    static let compactHeight: CGFloat = 164
    static let expandedHeight: CGFloat = 548
}

struct ProfileFriendCard: Identifiable, Equatable {
    let id: UUID
    let nickname: String
    let introduction: String
    let avatarEmoji: String
    let backgroundColorHex: String
    let earnedEmojiIDs: [String]

    init(
        id: UUID = UUID(),
        nickname: String,
        introduction: String,
        avatarEmoji: String,
        backgroundColorHex: String,
        earnedEmojiIDs: [String]
    ) {
        self.id = id
        self.nickname = nickname
        self.introduction = introduction
        self.avatarEmoji = avatarEmoji
        self.backgroundColorHex = backgroundColorHex
        self.earnedEmojiIDs = earnedEmojiIDs
    }
}
