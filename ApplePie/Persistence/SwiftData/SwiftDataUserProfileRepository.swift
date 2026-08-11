import Foundation
import SwiftData

final class SwiftDataUserProfileRepository: UserProfileRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetch(id: UUID) throws -> UserProfile? {
        try modelContext.fetch(FetchDescriptor<UserProfile>()).first { $0.id == id }
    }

    func fetchAll() throws -> [UserProfile] {
        try modelContext.fetch(FetchDescriptor<UserProfile>())
    }

    func save(_ profile: UserProfile) throws {
        if let existing = try fetch(id: profile.id) {
            existing.createdAt = profile.createdAt
            existing.updatedAt = profile.updatedAt
            existing.displayName = profile.displayName
            existing.handle = profile.handle
            existing.bio = profile.bio
            existing.avatarURL = profile.avatarURL
            existing.avatarEmoji = profile.avatarEmoji
            existing.backgroundColorHex = profile.backgroundColorHex
            existing.earnedEmojiIDs = profile.earnedEmojiIDs
            existing.featuredRewardEmojiID = profile.featuredRewardEmojiID
            existing.isCurrentUser = profile.isCurrentUser
        } else {
            modelContext.insert(profile)
        }
        try modelContext.save()
    }

    func delete(_ profile: UserProfile) throws {
        modelContext.delete(profile)
        try modelContext.save()
    }
}
