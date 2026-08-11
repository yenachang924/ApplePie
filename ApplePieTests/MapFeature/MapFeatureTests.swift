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

    func testDistrictLayoutMapsUpperSegmentsToBukGuAndLowerSegmentsToNamGu() {
        let bukSegmentIDs = Set(
            PohangDistrictLayout.segments
                .filter { $0.districtID == "buk-gu" }
                .map(\.id)
        )
        let namSegmentIDs = Set(
            PohangDistrictLayout.segments
                .filter { $0.districtID == "nam-gu" }
                .map(\.id)
        )

        XCTAssertEqual(
            bukSegmentIDs,
            [
                "district-03", "district-04", "district-05", "district-06", "district-07",
                "district-08", "district-09", "district-10", "district-11", "district-12"
            ]
        )
        XCTAssertEqual(
            namSegmentIDs,
            [
                "district-13", "district-14", "district-15", "district-16",
                "district-17", "district-18", "district-19", "district-20"
            ]
        )
    }

    func testDistrictSegmentResolvesVisitOpacityFromItsDistrictID() throws {
        let bukSegment = try XCTUnwrap(PohangDistrictLayout.segments.first { $0.id == "district-03" })
        let namSegment = try XCTUnwrap(PohangDistrictLayout.segments.first { $0.id == "district-17" })

        XCTAssertEqual(
            bukSegment.resolvedOpacity { districtID in
                districtID == "buk-gu" ? 0.36 : 0.10
            },
            0.36,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            namSegment.resolvedOpacity { districtID in
                districtID == "nam-gu" ? 0.52 : 0.10
            },
            0.52,
            accuracy: 0.0001
        )
    }

    func testDistrictLayoutUsesReferenceCanvasAspectRatio() {
        XCTAssertEqual(PohangDistrictLayout.canvasAspectRatio, 800.0 / 685.0, accuracy: 0.0001)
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
