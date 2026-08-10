import Foundation
import SwiftData

@Model
final class Place {
    var id: UUID
    var createdAt: Date
    var updatedAt: Date
    var name: String
    var address: String
    var category: String
    var latitude: Double?
    var longitude: Double?
    var externalPlaceID: String?
    var note: String
    var imageURL: String?
    var isFavorite: Bool

    init(
        id: UUID = UUID(),
        name: String,
        address: String = "",
        category: String = "",
        latitude: Double? = nil,
        longitude: Double? = nil,
        externalPlaceID: String? = nil,
        note: String = "",
        imageURL: String? = nil,
        isFavorite: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.name = name
        self.address = address
        self.category = category
        self.latitude = latitude
        self.longitude = longitude
        self.externalPlaceID = externalPlaceID
        self.note = note
        self.imageURL = imageURL
        self.isFavorite = isFavorite
    }
}
