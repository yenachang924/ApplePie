import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var createdAt: Date
    var updatedAt: Date
    var displayName: String
    var handle: String
    var bio: String
    var avatarURL: String?
    var isCurrentUser: Bool

    init(
        id: UUID = UUID(),
        displayName: String,
        handle: String = "",
        bio: String = "",
        avatarURL: String? = nil,
        isCurrentUser: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.displayName = displayName
        self.handle = handle
        self.bio = bio
        self.avatarURL = avatarURL
        self.isCurrentUser = isCurrentUser
    }
}
