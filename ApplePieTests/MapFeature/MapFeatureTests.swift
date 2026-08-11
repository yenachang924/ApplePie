import XCTest
import UIKit
@testable import ApplePie

@MainActor
final class MapFeatureTests: XCTestCase {
    func testCatalogProvidesFiveUniquePins() {
        XCTAssertEqual(Set(PohangPlaceCatalog.places.map(\.id)).count, 5)
    }

    func testFirstPlaceIsNaeyeonsanTwelveFalls() {
        XCTAssertEqual(PohangPlaceCatalog.places.first?.name, "내연산 12폭포")
        XCTAssertEqual(PohangPlaceCatalog.places.first?.verificationRadiusMeters, 100)
    }

    func testCatalogMapsEveryPlaceToAPinWithItsOwnIdentity() {
        let pins = MapPlacePinFactory.makePins(from: PohangPlaceCatalog.places)

        XCTAssertEqual(pins.count, PohangPlaceCatalog.places.count)
        XCTAssertEqual(Set(pins.map(\.id)).count, 5)
        XCTAssertEqual(pins.map(\.placeID), PohangPlaceCatalog.places.map(\.id))
    }

    func testEveryCatalogRewardAssetLoadsFromTheAppBundle() {
        for place in PohangPlaceCatalog.places {
            XCTAssertNotNil(
                UIImage(named: place.rewardAssetName),
                "\(place.rewardAssetName) is missing for \(place.name)"
            )
        }
    }

    func testEveryDistrictSegmentAssetLoadsFromTheAppBundle() {
        for segment in PohangDistrictLayout.segments {
            XCTAssertNotNil(
                UIImage(named: segment.assetName),
                "\(segment.assetName) is missing for zIndex \(segment.zIndex)"
            )
        }
    }

    func testDistrictLayoutContainsEighteenUniqueSegments() {
        XCTAssertEqual(PohangDistrictLayout.segments.count, 18)
        XCTAssertEqual(Set(PohangDistrictLayout.segments.map(\.id)).count, 18)
        XCTAssertEqual(Set(PohangDistrictLayout.segments.map(\.assetName)).count, 18)
    }

    func testDistrictLayoutFramesStayInsideNormalizedCanvas() {
        for segment in PohangDistrictLayout.segments {
            XCTAssertGreaterThanOrEqual(segment.frame.minX, 0, "\(segment.id) minX")
            XCTAssertGreaterThanOrEqual(segment.frame.minY, 0, "\(segment.id) minY")
            XCTAssertLessThanOrEqual(segment.frame.maxX, 1, "\(segment.id) maxX")
            XCTAssertLessThanOrEqual(segment.frame.maxY, 1, "\(segment.id) maxY")
        }
    }

    func testSuccessfulVisitDefersRewardUntilDetailSheetIsDismissed() {
        let presentation = RewardAcquisitionPresentationModel()
        let place = try! XCTUnwrap(PohangPlaceCatalog.places.first)

        presentation.select(place)
        presentation.recordVisitSucceeded()

        XCTAssertNil(presentation.selectedPlace)
        XCTAssertNil(presentation.rewardPlace)

        presentation.detailSheetDidDismiss()

        XCTAssertEqual(presentation.rewardPlace?.id, place.id)
    }

    func testEvaluatorAllowsVisitInsideOneHundredMeters() {
        let pin = MapPin(
            districtID: "nam",
            districtName: "남구",
            coordinate: MapCoordinate(latitude: 36.0, longitude: 129.0)
        )
        let evaluator = VisitProximityEvaluator()

        let result = evaluator.evaluate(
            userLocation: MapCoordinate(latitude: 36.000_89, longitude: 129.0),
            pin: pin
        )

        XCTAssertEqual(result, .eligible(distanceMeters: 99))
    }

    func testEvaluatorRejectsVisitOutsideOneHundredMeters() {
        let pin = MapPin(
            districtID: "nam",
            districtName: "남구",
            coordinate: MapCoordinate(latitude: 36.0, longitude: 129.0)
        )

        let result = VisitProximityEvaluator().evaluate(
            userLocation: MapCoordinate(latitude: 36.000_91, longitude: 129.0),
            pin: pin
        )

        XCTAssertEqual(result, .outsideRadius(distanceMeters: 101))
    }

    func testEvaluatorReportsLocationUnavailableWithoutCurrentLocation() {
        let pin = MapPin(
            districtID: "buk",
            districtName: "북구",
            coordinate: MapCoordinate(latitude: 36.1, longitude: 129.3)
        )

        XCTAssertEqual(
            VisitProximityEvaluator().evaluate(userLocation: nil, pin: pin),
            .locationUnavailable
        )
    }

    func testVisitCountIsDerivedFromRepeatedRecordsForSameDistrict() throws {
        let repository = InMemoryVisitRepository(records: [
            MapVisitRecord(districtID: "nam", coordinate: .init(latitude: 36.0, longitude: 129.0)),
            MapVisitRecord(districtID: "nam", coordinate: .init(latitude: 36.0, longitude: 129.0)),
            MapVisitRecord(districtID: "buk", coordinate: .init(latitude: 36.1, longitude: 129.3))
        ])
        let feature = MapFeatureModel(repository: repository)

        try feature.loadVisits()

        XCTAssertEqual(feature.visitCount(for: "nam"), 2)
        XCTAssertEqual(feature.visitCount(for: "buk"), 1)
    }
}
