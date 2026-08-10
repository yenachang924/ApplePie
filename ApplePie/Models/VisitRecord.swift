import Foundation
import SwiftData

@Model
final class VisitRecord {
    var id: UUID
    var createdAt: Date
    var updatedAt: Date
    var profileID: UUID
    var friendCardID: UUID?
    var placeID: UUID
    var visitedAt: Date
    var status: String
    var rating: Int?
    var note: String
    var imageURL: String?

    init(
        id: UUID = UUID(),
        profileID: UUID,
        friendCardID: UUID? = nil,
        placeID: UUID,
        visitedAt: Date = .now,
        status: String = "planned",
        rating: Int? = nil,
        note: String = "",
        imageURL: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.profileID = profileID
        self.friendCardID = friendCardID
        self.placeID = placeID
        self.visitedAt = visitedAt
        self.status = status
        self.rating = rating
        self.note = note
        self.imageURL = imageURL
    }
}
