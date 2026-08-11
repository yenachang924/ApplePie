import Foundation

struct MapCoordinate: Equatable, Sendable {
    let latitude: Double
    let longitude: Double
}

struct MapLocationSample: Equatable, Sendable {
    let coordinate: MapCoordinate
    let horizontalAccuracyMeters: Double
}

struct MapPin: Equatable, Sendable, Identifiable {
    let placeID: UUID
    let districtID: String
    let districtName: String
    let placeName: String
    let coordinate: MapCoordinate

    init(
        placeID: UUID = UUID(),
        districtID: String,
        districtName: String,
        placeName: String? = nil,
        coordinate: MapCoordinate
    ) {
        self.placeID = placeID
        self.districtID = districtID
        self.districtName = districtName
        self.placeName = placeName ?? districtName
        self.coordinate = coordinate
    }

    var id: UUID { placeID }
}

enum ProximityEvaluation: Equatable, Sendable {
    case eligible(distanceMeters: Int)
    case outsideRadius(distanceMeters: Int)
    case locationInaccurate(accuracyMeters: Int?)
    case locationUnavailable
}

enum MapLocationState: Equatable, Sendable {
    case idle
    case requestingPermission
    case authorized(MapLocationSample)
    case denied
    case unavailable
    case failed
}
