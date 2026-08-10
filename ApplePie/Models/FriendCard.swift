import Foundation
import SwiftData

@Model
final class FriendCard {
    var id: UUID
    var createdAt: Date
    var updatedAt: Date
    var ownerProfileID: UUID
    var friendProfileID: UUID
    var nickname: String
    var memo: String
    var imageURL: String?
    var relationshipStatus: String
    var isFavorite: Bool
    var sortOrder: Int

    init(
        id: UUID = UUID(),
        ownerProfileID: UUID,
        friendProfileID: UUID,
        nickname: String = "",
        memo: String = "",
        imageURL: String? = nil,
        relationshipStatus: String = "active",
        isFavorite: Bool = false,
        sortOrder: Int = 0,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.ownerProfileID = ownerProfileID
        self.friendProfileID = friendProfileID
        self.nickname = nickname
        self.memo = memo
        self.imageURL = imageURL
        self.relationshipStatus = relationshipStatus
        self.isFavorite = isFavorite
        self.sortOrder = sortOrder
    }
}
