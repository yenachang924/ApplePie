import Foundation

struct MapCoordinate: Equatable, Sendable {
    let latitude: Double
    let longitude: Double
}

struct MapPin: Equatable, Sendable, Identifiable {
    let districtID: String
    let districtName: String
    let coordinate: MapCoordinate

    var id: String { districtID }
}

enum ProximityEvaluation: Equatable, Sendable {
    case eligible(distanceMeters: Int)
    case outsideRadius(distanceMeters: Int)
    case locationUnavailable
}

enum MapLocationState: Equatable, Sendable {
    case idle
    case requestingPermission
    case authorized(MapCoordinate)
    case denied
    case unavailable
    case failed
}
