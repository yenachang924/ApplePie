import Foundation

enum MapPlacePinFactory {
    static func makePins(from places: [PohangPlaceCatalog.PlaceDefinition]) -> [MapPin] {
        places.map { place in
            MapPin(
                placeID: place.id,
                districtID: place.districtID,
                districtName: districtName(for: place.districtID),
                placeName: place.name,
                coordinate: place.coordinate
            )
        }
    }

    private static func districtName(for districtID: String) -> String {
        switch districtID {
        case "buk-gu": "북구"
        case "nam-gu": "남구"
        default: districtID
        }
    }
}
