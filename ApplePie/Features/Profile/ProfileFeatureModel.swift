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
    var featuredRewardEmojiID: String? = nil

    static let preview = LocalProfileDraft(
        name: ProfilePresets.defaultDisplayName,
        introduction: ProfilePresets.defaultIntroduction,
        avatarEmoji: ProfilePresets.defaultAvatarEmoji,
        backgroundColorHex: ProfilePresets.defaultBackgroundColorHex,
        earnedEmojiIDs: ProfilePresets.defaultEarnedEmojiIDs,
        featuredRewardEmojiID: ProfilePresets.defaultFeaturedRewardEmojiID
    )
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
        draft.featuredRewardEmojiID = ProfilePresets.normalizedFeaturedRewardID(
            draft.featuredRewardEmojiID,
            earnedRewardIDs: draft.earnedEmojiIDs
        )
        saved = draft
    }
}

struct ProfileSheetState: Equatable {
    private(set) var savedDraft: LocalProfileDraft
    var editorSession: ProfileEditorSession
    private(set) var isEditing = false
    private var deferredExternalDraft: LocalProfileDraft?

    init(savedDraft: LocalProfileDraft) {
        self.savedDraft = savedDraft
        self.editorSession = ProfileEditorSession(saved: savedDraft)
    }

    mutating func beginEditing() {
        editorSession = ProfileEditorSession(saved: savedDraft)
        isEditing = true
    }

    mutating func cancelEditing() {
        guard isEditing else { return }
        editorSession.cancel()
        isEditing = false

        if let deferredExternalDraft {
            applyExternalProfile(deferredExternalDraft)
            self.deferredExternalDraft = nil
        }
    }

    mutating func confirmEditing(onSaveProfile: (LocalProfileDraft) -> Void) {
        guard isEditing else { return }
        editorSession.commit()
        savedDraft = editorSession.saved
        isEditing = false
        deferredExternalDraft = nil
        onSaveProfile(savedDraft)
    }

    mutating func receiveExternalProfile(_ incomingDraft: LocalProfileDraft) {
        guard incomingDraft != savedDraft else { return }

        if isEditing {
            deferredExternalDraft = incomingDraft
        } else {
            applyExternalProfile(incomingDraft)
        }
    }

    private mutating func applyExternalProfile(_ incomingDraft: LocalProfileDraft) {
        savedDraft = incomingDraft
        editorSession = ProfileEditorSession(saved: incomingDraft)
    }
}

enum ProfileSheetPresentation {
    static let compactHeight: CGFloat = 144
    static let expandedHeight: CGFloat = 548

    static func detent(for route: ProfileSheetRouteModel.Route) -> PresentationDetent {
        switch route {
        case .compact:
            .height(compactHeight)
        case .expanded:
            .height(expandedHeight)
        }
    }

    static func route(for detent: PresentationDetent) -> ProfileSheetRouteModel.Route {
        detent == .height(expandedHeight) ? .expanded : .compact
    }
}

struct ProfileFriendCard: Identifiable, Equatable {
    let id: UUID
    let nickname: String
    let introduction: String
    let avatarEmoji: String
    let backgroundColorHex: String
    let earnedEmojiIDs: [String]
    let featuredRewardEmojiID: String?

    init(
        id: UUID = UUID(),
        nickname: String,
        introduction: String,
        avatarEmoji: String,
        backgroundColorHex: String,
        earnedEmojiIDs: [String],
        featuredRewardEmojiID: String? = nil
    ) {
        self.id = id
        self.nickname = nickname
        self.introduction = introduction
        self.avatarEmoji = avatarEmoji
        self.backgroundColorHex = backgroundColorHex
        self.earnedEmojiIDs = earnedEmojiIDs
        self.featuredRewardEmojiID = featuredRewardEmojiID
    }
}
