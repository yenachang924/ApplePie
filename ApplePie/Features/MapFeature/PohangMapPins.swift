import Foundation

enum MapPlacePinFactory {
    static func makePins(from places: [PohangPlaceCatalog.PlaceDefinition]) -> [MapPin] {
        places.map { place in
            MapPin(
                placeID: place.id,
                districtID: place.districtID,
                districtName: place.districtID == "buk-gu" ? "북구" : "남구",
                placeName: place.name,
                coordinate: place.coordinate
            )
        }
    }
}
