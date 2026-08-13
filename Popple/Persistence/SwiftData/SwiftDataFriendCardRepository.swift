import Foundation
import SwiftData

final class SwiftDataFriendCardRepository: FriendCardRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetch(id: UUID) throws -> FriendCard? {
        try modelContext.fetch(FetchDescriptor<FriendCard>()).first { $0.id == id }
    }

    func fetchAll() throws -> [FriendCard] {
        try modelContext.fetch(FetchDescriptor<FriendCard>())
    }

    func save(_ card: FriendCard) throws {
        if let existing = try fetchAll().first(where: { $0.id == card.id || ($0.ownerProfileID == card.ownerProfileID && $0.friendProfileID == card.friendProfileID) }) {
            existing.createdAt = card.createdAt
            existing.updatedAt = card.updatedAt
            existing.ownerProfileID = card.ownerProfileID
            existing.friendProfileID = card.friendProfileID
            existing.nickname = card.nickname
            existing.memo = card.memo
            existing.imageURL = card.imageURL
            existing.avatarEmoji = card.avatarEmoji
            existing.backgroundColorHex = card.backgroundColorHex
            existing.earnedEmojiIDs = card.earnedEmojiIDs
            existing.featuredRewardEmojiID = card.featuredRewardEmojiID
            existing.relationshipStatus = card.relationshipStatus
            existing.isFavorite = card.isFavorite
            existing.sortOrder = card.sortOrder
        } else {
            modelContext.insert(card)
        }
        try modelContext.save()
    }

    func delete(_ card: FriendCard) throws {
        modelContext.delete(card)
        try modelContext.save()
    }
}
