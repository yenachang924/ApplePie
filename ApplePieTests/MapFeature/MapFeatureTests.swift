import XCTest
import UIKit
@testable import ApplePie

@MainActor
final class MapFeatureTests: XCTestCase {
    func testEveryRouteKeepsTheSameFixedMapTransform() {
        let viewport = CGSize(width: 393, height: 852)
        let compact = PohangGeographicContext.targetTransform(for: .compact, viewport: viewport)
        let focused = PohangGeographicContext.targetTransform(for: .mapFocused, viewport: viewport)

        XCTAssertEqual(focused, compact)
    }

    func testUserGestureCancelsPendingAutomaticFocus() {
        let sut = MapInteractionModel(browseMode: .compact)

        sut.focus(mode: .mapFocused, viewport: CGSize(width: 393, height: 852), at: 10)
        let presentation = sut.presentationTransform(at: 10.25)
        sut.beginUserGesture(presentationTransform: presentation)

        XCTAssertNil(sut.pendingFocus)
        XCTAssertEqual(sut.transform, presentation)
    }

    func testUserGesturePreservesTheCurrentBrowseMode() {
        let sut = MapInteractionModel(browseMode: .compact)

        sut.beginUserGesture(presentationTransform: .init(scale: 1.2))

        XCTAssertEqual(sut.browseMode, .compact)
    }

    func testAutomaticFocusUsesSpringTimingBeforeHalfSecondCompletion() {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()
        let target = PohangGeographicContext.targetTransform(for: .mapFocused, viewport: viewport)

        sut.focus(mode: .mapFocused, viewport: viewport, at: 10)
        let presentation = sut.presentationTransform(at: 10.15)

        XCTAssertGreaterThan(presentation.scale, target.scale)
        XCTAssertEqual(sut.pendingFocus, .mapFocused)
    }

    func testTimelinePausesOnlyWithoutPendingAutomaticFocus() {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()

        XCTAssertTrue(sut.pausesAnimationTimeline)
        sut.focus(mode: .mapFocused, viewport: viewport, at: 10)
        XCTAssertFalse(sut.pausesAnimationTimeline)
        sut.completeAutomaticFocus(at: 10.5)
        XCTAssertTrue(sut.pausesAnimationTimeline)
    }

    func testAutomaticFocusRemainsPendingUntilHalfSecondCompletion() {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()

        sut.focus(mode: .mapFocused, viewport: viewport, at: 20)

        XCTAssertEqual(sut.pendingFocus, .mapFocused)
        XCTAssertFalse(sut.completeAutomaticFocus(at: 20.49))
        XCTAssertTrue(sut.completeAutomaticFocus(at: 20.5))
        XCTAssertNil(sut.pendingFocus)
        XCTAssertEqual(sut.transform, PohangGeographicContext.targetTransform(for: .mapFocused, viewport: viewport))
    }

    func testDoubleTapTogglesBetweenCompactAndMapFocused() {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()

        sut.toggleFocus(viewport: viewport)
        XCTAssertEqual(sut.browseMode, .mapFocused)

        sut.toggleFocus(viewport: viewport)
        XCTAssertEqual(sut.browseMode, .compact)
    }

    func testSelectedPlaceFocusPreservesUserScale() throws {
        let sut = MapInteractionModel(
            transform: PohangMapTransform(scale: 1.8, offset: .zero)
        )
        let place = try XCTUnwrap(PohangPlaceCatalog.places.last)

        sut.focus(place: place, viewport: CGSize(width: 393, height: 852))

        XCTAssertEqual(sut.transform.scale, 1.8)
        XCTAssertEqual(sut.browseMode, .compact)
    }

    func testPinSelectionSettlesPendingPresentationBeforeCalculatingPan() throws {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()
        let place = try XCTUnwrap(PohangPlaceCatalog.places.first)

        sut.focus(mode: .mapFocused, viewport: viewport, at: 10)
        let currentPresentation = sut.presentationTransform(at: 10.15)
        sut.focus(place: place, viewport: viewport, at: 10.15)

        XCTAssertNil(sut.pendingFocus)
        XCTAssertEqual(sut.transform.scale, currentPresentation.scale, accuracy: 0.0001)
    }

    func testPlaceSelectionRouteCascadeDoesNotOverwritePinFocus() throws {
        let viewport = CGSize(width: 393, height: 852)
        let coordinator = AppExperienceCoordinator()
        let sut = MapInteractionModel()
        let place = try XCTUnwrap(PohangPlaceCatalog.places.last)

        sut.focus(mode: .mapFocused, viewport: viewport, at: 0)
        sut.completeAutomaticFocus(at: 0.5)
        coordinator.selectPlace(id: place.id)
        sut.focus(place: place, viewport: viewport, at: 1)
        let pinFocusedTransform = sut.transform
        coordinator.updateMapBrowseMode(for: .compact)

        XCTAssertFalse(sut.focus(
            mode: coordinator.mapBrowseMode,
            viewport: viewport,
            experiencePhase: coordinator.phase,
            at: 1
        ))
        XCTAssertEqual(sut.browseMode, .compact)
        XCTAssertEqual(sut.transform, pinFocusedTransform)
    }

    func testViewingPlacePhaseRejectsBrowseAutomaticFocus() {
        let id = UUID()
        let sut = MapInteractionModel()

        XCTAssertFalse(sut.focus(
            mode: .compact,
            viewport: CGSize(width: 393, height: 852),
            experiencePhase: .viewingPlace(id),
            at: 1
        ))
        XCTAssertNil(sut.pendingFocus)
    }

    func testSelectedPlaceAlreadyVisibleAboveCompactDetailKeepsOffset() throws {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()
        let visiblePlace = try XCTUnwrap(PohangPlaceCatalog.places.first)

        sut.focus(place: visiblePlace, viewport: viewport)

        XCTAssertEqual(sut.transform.offset, .zero)
    }

    func testSelectedPlaceBehindCompactDetailMovesByMinimumDelta() throws {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()
        let obscuredPlace = try XCTUnwrap(PohangPlaceCatalog.places.first { $0.normalizedPoint.x == 0.94 })

        sut.focus(place: obscuredPlace, viewport: viewport)

        let screenPoint = sut.screenPoint(for: obscuredPlace, viewport: viewport)
        XCTAssertEqual(screenPoint.x, PohangGeographicContext.placeDetailVisibleRect(in: viewport).maxX, accuracy: 0.001)
    }

    func testCombinedPinchAndDragCommitsScaleAndOffsetTogether() {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()
        sut.beginUserGesture(presentationTransform: sut.transform)

        sut.finishUserGesture(
            delta: MapGestureDelta(
                magnification: 2,
                translation: CGSize(width: 80, height: -60)
            ),
            viewport: viewport
        )

        XCTAssertEqual(sut.transform.scale, 2)
        XCTAssertEqual(sut.transform.offset, CGSize(width: 80, height: -60))
    }

    func testEmbeddedPohangCanvasKeepsTheCompleteMapAspectRatio() {
        let canvasSize = CGSize(width: 720, height: 1_000)
        let frame = PohangGeographicContext.pohangFrame(in: canvasSize)

        XCTAssertEqual(frame.width / frame.height, PohangMapCanvas.aspectRatio, accuracy: 0.001)
    }

    func testSoutheastKoreaContextLoadsFromTheAppBundle() throws {
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: "southeast-korea-context", withExtension: "json")
        )
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let payload = try XCTUnwrap(object as? [String: Any])
        let polygons = try XCTUnwrap(payload["polygons"] as? [Any])

        XCTAssertFalse(polygons.isEmpty)
    }

    func testCompletePohangMapAssetLoadsFromTheAppBundle() {
        XCTAssertNotNil(UIImage(named: "pohang-map-complete"))
    }

    func testZoomableMapUsesTheCompletePohangAssetAsItsStableBase() {
        XCTAssertEqual(ZoomablePohangMapView.stableBaseAssetName, "pohang-map-complete")
    }

    func testZoomableMapPlacesPinsFromNormalizedCoordinatesInItsCanvas() {
        let point = ZoomablePohangMapView.pinPosition(
            for: CGPoint(x: 0.25, y: 0.75),
            in: CGSize(width: 865, height: 730)
        )

        XCTAssertEqual(point, CGPoint(x: 234, y: 528.75))
    }

    func testZoomableMapSelectionPreservesThePlaceIdentityForFeatureCallback() throws {
        let place = try XCTUnwrap(PohangPlaceCatalog.places.last)

        XCTAssertEqual(ZoomablePohangMapView.pin(for: place).placeID, place.id)
    }

    func testPlaceDetailSheetPresentationStartsAtTheLargeDetent() {
        XCTAssertEqual(PlaceDetailSheetPresentation.initialDetent, .large)
        XCTAssertEqual(PlaceDetailSheetPresentation.supportedDetents, [.large])
    }

    func testPlaceDetailSheetDoesNotOfferACompactDetent() {
        XCTAssertEqual(PlaceDetailSheetPresentation.supportedDetents.count, 1)
    }

    func testMapTransformClampsScaleToOneThroughThree() {
        XCTAssertEqual(PohangMapTransform.clampedScale(0.4), 1)
        XCTAssertEqual(PohangMapTransform.clampedScale(4), 3)
    }

    func testMapTransformResetsOffsetAtUnitScale() {
        XCTAssertEqual(
            PohangMapTransform.clampedOffset(
                CGSize(width: 100, height: -100),
                scale: 1,
                viewport: CGSize(width: 400, height: 300)
            ),
            .zero
        )
    }

    func testFilledMapCanvasCoversPortraitViewport() {
        let size = PohangMapCanvas.filledSize(in: CGSize(width: 390, height: 844))
        XCTAssertGreaterThanOrEqual(size.width, 390)
        XCTAssertEqual(size.height, 844, accuracy: 0.01)
    }

    func testMapTransformClampsExcessiveOffsetToScaledViewportExtent() {
        let offset = PohangMapTransform.clampedOffset(
            CGSize(width: 999, height: -999),
            scale: 2,
            viewport: CGSize(width: 400, height: 300)
        )

        XCTAssertEqual(offset.width, 200)
        XCTAssertEqual(offset.height, -150)
    }

    func testCatalogProvidesSixUniquePins() {
        XCTAssertEqual(Set(PohangPlaceCatalog.places.map(\.id)).count, 6)
    }

    func testFirstPlaceIsNaeyeonsanTwelveFalls() {
        XCTAssertEqual(PohangPlaceCatalog.places.first?.name, "내연산 12폭포")
        XCTAssertEqual(PohangPlaceCatalog.places.first?.verificationRadiusMeters, 100)
    }

    func testCatalogRetainsTheFiveVerifiedPohangDestinationsForGPSVisits() {
        let expected: [(name: String, category: String, latitude: Double, longitude: Double)] = [
            ("내연산 12폭포", "자연 경관", 36.25277, 129.31153),
            ("구룡포 일본인 가옥거리", "역사 및 문화", 35.99593285, 129.5654046),
            ("호미곶", "자연 경관", 36.07597, 129.56673),
            ("영일대해수욕장", "휴양 및 레저", 36.05653, 129.37919),
            ("포스코역사관", "문화 및 역사", 35.9970982345, 129.3870006057)
        ]

        XCTAssertEqual(PohangPlaceCatalog.places.prefix(5).map(\.name), expected.map(\.name))
        XCTAssertEqual(PohangPlaceCatalog.places.prefix(5).map(\.category), expected.map(\.category))

        for (place, expectedPlace) in zip(PohangPlaceCatalog.places.prefix(5), expected) {
            XCTAssertEqual(place.coordinate.latitude, expectedPlace.latitude, accuracy: 0.000001)
            XCTAssertEqual(place.coordinate.longitude, expectedPlace.longitude, accuracy: 0.000001)
            XCTAssertEqual(place.verificationRadiusMeters, 100)
        }
    }

    func testCatalogContainsAcademyC5Candidate() throws {
        let academy = try XCTUnwrap(
            PohangPlaceCatalog.places.first { $0.name == "Apple Developer Academy @ POSTECH" }
        )

        XCTAssertEqual(academy.id, UUID(uuidString: "66666666-6666-6666-6666-666666666666"))
        XCTAssertEqual(academy.category, "배움과 창작")
        XCTAssertEqual(academy.coordinate.latitude, 36.01435, accuracy: 0.00001)
        XCTAssertEqual(academy.coordinate.longitude, 129.32575, accuracy: 0.00001)
        XCTAssertEqual(academy.verificationRadiusMeters, 100)
        XCTAssertEqual(
            academy.description,
            "Challenge Based Learning으로 실제 문제를 발견하고 앱으로 해결하는 곳. 이 앱의 시작점이 된 장소입니다."
        )
        XCTAssertEqual(academy.districtID, "district-11")
        XCTAssertEqual(academy.normalizedPoint, CGPoint(x: 0.50, y: 0.68))
        XCTAssertEqual(academy.rewardAssetName, "reward-academy-token")
        XCTAssertEqual(academy.rewardFallbackSymbolName, "apple.logo")
    }

    func testCatalogMapsEveryPlaceToAPinWithItsOwnIdentity() {
        let pins = MapPlacePinFactory.makePins(from: PohangPlaceCatalog.places)

        XCTAssertEqual(pins.count, PohangPlaceCatalog.places.count)
        XCTAssertEqual(Set(pins.map(\.id)).count, 6)
        XCTAssertEqual(pins.map(\.placeID), PohangPlaceCatalog.places.map(\.id))
    }

    func testEveryCatalogRewardUsesABundledAssetOrAnAvailableSystemSymbolFallback() {
        for place in PohangPlaceCatalog.places {
            if UIImage(named: place.rewardAssetName) == nil {
                let symbolName = try? XCTUnwrap(place.rewardFallbackSymbolName)
                XCTAssertNotNil(symbolName, "\(place.name) needs a reward fallback")
                XCTAssertNotNil(
                    symbolName.flatMap(UIImage.init(systemName:)),
                    "\(symbolName ?? "missing") is unavailable for \(place.name)"
                )
            }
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

    func testDistrictLayoutUsesEighteenUniqueVisitDistrictIDs() {
        XCTAssertEqual(Set(PohangDistrictLayout.segments.map(\.districtID)).count, 18)
        XCTAssertEqual(
            Set(PohangDistrictLayout.segments.map(\.districtID)),
            Set(PohangDistrictLayout.segments.map(\.id))
        )
    }

    func testCatalogRetainsTheFiveExistingVisitedSegmentsAndAddsTheC5Segment() {
        let expectedDistrictIDs: Set<String> = [
            "district-06",
            "district-12",
            "district-15",
            "district-19",
            "district-20"
        ]

        XCTAssertEqual(Set(PohangPlaceCatalog.places.prefix(5).map(\.districtID)), expectedDistrictIDs)
        XCTAssertEqual(PohangPlaceCatalog.places.prefix(5).map(\.districtID), ["district-06", "district-19", "district-15", "district-12", "district-20"])
        XCTAssertEqual(PohangPlaceCatalog.places.last?.districtID, "district-11")
    }

    func testEveryCatalogPinSitsInsideItsMappedDistrictFrame() throws {
        for place in PohangPlaceCatalog.places {
            let segment = try XCTUnwrap(
                PohangDistrictLayout.segments.first { $0.districtID == place.districtID },
                "Missing segment for \(place.name)"
            )

            XCTAssertTrue(
                segment.frame.contains(place.normalizedPoint),
                "\(place.name) pin \(place.normalizedPoint) is outside \(segment.id) frame \(segment.frame)"
            )
        }
    }

    func testDistrictSegmentResolvesVisitOpacityFromItsOwnSegmentDistrictID() throws {
        let waterfallSegment = try XCTUnwrap(PohangDistrictLayout.segments.first { $0.id == "district-06" })
        let homigotSegment = try XCTUnwrap(PohangDistrictLayout.segments.first { $0.id == "district-15" })

        XCTAssertEqual(
            waterfallSegment.resolvedOpacity { districtID in
                districtID == "district-06" ? 0.36 : 0.10
            },
            0.36,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            homigotSegment.resolvedOpacity { districtID in
                districtID == "district-15" ? 0.52 : 0.10
            },
            0.52,
            accuracy: 0.0001
        )
    }

    func testOneVisitedPlaceDarkensOnlyItsMappedDistrictSegment() throws {
        let repository = InMemoryVisitRepository(records: [
            MapVisitRecord(districtID: "district-06", coordinate: .init(latitude: 36.0, longitude: 129.0))
        ])
        let feature = MapFeatureModel(repository: repository)

        try feature.loadVisits()

        let visitedSegment = try XCTUnwrap(PohangDistrictLayout.segments.first { $0.id == "district-06" })
        let untouchedSegment = try XCTUnwrap(PohangDistrictLayout.segments.first { $0.id == "district-07" })

        XCTAssertEqual(
            visitedSegment.resolvedOpacity(feature.glassOpacity(for:)),
            PohangDistrictLayout.resolvedVisualOpacity(from: 0.22),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            untouchedSegment.resolvedOpacity(feature.glassOpacity(for:)),
            PohangDistrictLayout.resolvedVisualOpacity(from: 0.10),
            accuracy: 0.0001
        )
    }

    func testDistrictVisualOpacityMatchesVisitGlassOpacityExactly() {
        XCTAssertEqual(
            PohangDistrictLayout.resolvedVisualOpacity(from: 0.10),
            0.10,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            PohangDistrictLayout.resolvedVisualOpacity(from: 0.22),
            0.22,
            accuracy: 0.0001
        )
    }

    func testDistrictLayoutUsesReferenceCanvasAspectRatio() {
        XCTAssertEqual(PohangMapCanvas.pixelSize, CGSize(width: 865, height: 730))
        XCTAssertEqual(PohangDistrictLayout.canvasAspectRatio, 865.0 / 730.0, accuracy: 0.0001)
    }

    func testSharedMapCanvasFitsArbitraryViewportAtBaseAssetRatio() {
        let fitted = PohangMapCanvas.fittedSize(in: CGSize(width: 800, height: 685))

        XCTAssertEqual(fitted.width / fitted.height, 865.0 / 730.0, accuracy: 0.0001)
        XCTAssertLessThanOrEqual(fitted.width, 800)
        XCTAssertLessThanOrEqual(fitted.height, 685)
    }

    func testMapContentRectAlignsPiece03ToInsetEightHundredBySixEightyFiveContent() throws {
        let canvasSize = CGSize(width: 865, height: 730)
        let contentRect = PohangMapCanvas.contentRect(in: canvasSize)
        let piece03 = try XCTUnwrap(PohangDistrictLayout.segments.first { $0.id == "district-03" })
        let resolvedPieceFrame = PohangMapCanvas.frame(
            forNormalizedContentFrame: piece03.frame,
            in: canvasSize
        )

        XCTAssertEqual(contentRect, CGRect(x: 34, y: 15, width: 800, height: 685))
        XCTAssertEqual(resolvedPieceFrame.width, 124, accuracy: 0.0001)
        XCTAssertEqual(resolvedPieceFrame.minX, 156.96, accuracy: 0.0001)
    }

    func testSuccessfulVisitDefersRewardUntilDetailSheetIsDismissed() throws {
        let presentation = RewardAcquisitionPresentationModel()
        let place = try! XCTUnwrap(PohangPlaceCatalog.places.first)

        presentation.select(place)
        presentation.queuePersistedReward(for: .presentingReward(place.id))

        XCTAssertNil(presentation.selectedPlace)
        XCTAssertNil(presentation.rewardPlace)

        presentation.presentPersistedReward()

        XCTAssertEqual(presentation.rewardPlace?.id, place.id)
    }

    func testRewardIsNotQueuedUntilCoordinatorConfirmsPersistence() {
        let presentation = RewardAcquisitionPresentationModel()
        let place = try! XCTUnwrap(PohangPlaceCatalog.places.first)

        presentation.select(place)
        presentation.queuePersistedReward(for: .verifyingVisit(place.id))

        XCTAssertNil(presentation.pendingRewardPlace)
        XCTAssertNil(presentation.rewardPlace)
        XCTAssertEqual(presentation.selectedPlace?.id, place.id)
    }

    func testFailedRewardPersistenceCanRetryWithoutDuplicatingSavedVisit() throws {
        let repository = CountingVisitRepository()
        let feature = MapFeatureModel(repository: repository)
        let presentation = RewardAcquisitionPresentationModel()
        let place = try XCTUnwrap(PohangPlaceCatalog.places.first)
        let pin = ZoomablePohangMapView.pin(for: place)

        feature.select(pin: pin)
        presentation.select(place)
        feature.updateLocationState(.authorized(.init(
            coordinate: pin.coordinate,
            horizontalAccuracyMeters: 10
        )))

        XCTAssertTrue(try feature.recordVisit())
        XCTAssertThrowsError(try feature.persistReward {
            throw RewardPersistenceFailure.saveFailed
        })

        XCTAssertEqual(repository.saveCallCount, 1)
        XCTAssertEqual(feature.visitActionState, .rewardSaveError)
        XCTAssertFalse(feature.visitActionState.statusText.contains("저장됐어요"))
        XCTAssertNil(presentation.pendingRewardPlace)

        XCTAssertTrue(try feature.recordVisit())
        try feature.persistReward {}
        presentation.queuePersistedReward(for: .presentingReward(place.id))

        XCTAssertEqual(repository.saveCallCount, 1)
        XCTAssertEqual(feature.visitActionState, .saved)
        XCTAssertEqual(presentation.pendingRewardPlace?.id, place.id)
    }

    func testEvaluatorAllowsVisitInsideOneHundredMeters() {
        let pin = MapPin(
            districtID: "nam",
            districtName: "남구",
            coordinate: MapCoordinate(latitude: 36.0, longitude: 129.0)
        )
        let evaluator = VisitProximityEvaluator()

        let result = evaluator.evaluate(
            userLocation: MapLocationSample(
                coordinate: MapCoordinate(latitude: 36.000_89, longitude: 129.0),
                horizontalAccuracyMeters: 12
            ),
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
            userLocation: MapLocationSample(
                coordinate: MapCoordinate(latitude: 36.000_91, longitude: 129.0),
                horizontalAccuracyMeters: 12
            ),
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

    func testEvaluatorRejectsCoarseAndInvalidHorizontalAccuracyInsideRadius() {
        let pin = MapPin(
            districtID: "nam",
            districtName: "남구",
            coordinate: MapCoordinate(latitude: 36.0, longitude: 129.0)
        )
        let insideCoordinate = MapCoordinate(latitude: 36.000_2, longitude: 129.0)

        XCTAssertEqual(
            VisitProximityEvaluator().evaluate(
                userLocation: MapLocationSample(
                    coordinate: insideCoordinate,
                    horizontalAccuracyMeters: 101
                ),
                pin: pin
            ),
            .locationInaccurate(accuracyMeters: 101)
        )
        XCTAssertEqual(
            VisitProximityEvaluator().evaluate(
                userLocation: MapLocationSample(
                    coordinate: insideCoordinate,
                    horizontalAccuracyMeters: -1
                ),
                pin: pin
            ),
            .locationInaccurate(accuracyMeters: nil)
        )
    }

    func testLocationVisualPhaseMapsPermissionAndProximityStates() {
        let location = MapLocationSample(
            coordinate: MapCoordinate(latitude: 36.0, longitude: 129.0),
            horizontalAccuracyMeters: 10
        )

        XCTAssertEqual(
            LocationVisualPhase.resolve(locationState: .idle, proximity: .locationUnavailable),
            .idle
        )
        XCTAssertEqual(
            LocationVisualPhase.resolve(locationState: .requestingPermission, proximity: .locationUnavailable),
            .checking
        )
        XCTAssertEqual(
            LocationVisualPhase.resolve(
                locationState: .authorized(location),
                proximity: .eligible(distanceMeters: 42)
            ),
            .success
        )
        XCTAssertEqual(
            LocationVisualPhase.resolve(
                locationState: .authorized(location),
                proximity: .outsideRadius(distanceMeters: 140)
            ),
            .idle
        )
        XCTAssertEqual(
            LocationVisualPhase.resolve(locationState: .denied, proximity: .locationUnavailable),
            .error
        )
    }

    func testDetailVisitActionStateSeparatesGPSCheckingOutsideAndEligibleStates() {
        let repository = InMemoryVisitRepository()
        let feature = MapFeatureModel(repository: repository)
        let pin = MapPin(
            districtID: "district-06",
            districtName: "북구",
            placeName: "내연산 12폭포",
            coordinate: .init(latitude: 36.0, longitude: 129.0)
        )

        feature.select(pin: pin)
        XCTAssertEqual(feature.visitActionState, .idle)

        feature.updateLocationState(.requestingPermission)
        XCTAssertEqual(feature.visitActionState, .checking)

        feature.updateLocationState(.authorized(.init(
            coordinate: .init(latitude: 36.002, longitude: 129.0),
            horizontalAccuracyMeters: 10
        )))
        XCTAssertEqual(feature.visitActionState, .outside)

        feature.updateLocationState(.authorized(.init(
            coordinate: .init(latitude: 36.000_2, longitude: 129.0),
            horizontalAccuracyMeters: 10
        )))
        XCTAssertEqual(feature.visitActionState, .eligible)
    }

    func testDetailVisitActionStateShowsErrorAndNeverSavedWhenRepositorySaveFails() {
        let feature = MapFeatureModel(repository: FailingVisitRepository())
        let pin = MapPin(
            districtID: "district-06",
            districtName: "북구",
            placeName: "내연산 12폭포",
            coordinate: .init(latitude: 36.0, longitude: 129.0)
        )

        feature.select(pin: pin)
        feature.updateLocationState(.authorized(.init(
            coordinate: .init(latitude: 36.000_2, longitude: 129.0),
            horizontalAccuracyMeters: 10
        )))

        XCTAssertThrowsError(try feature.recordVisit())
        XCTAssertEqual(feature.visitActionState, .saveError)
        XCTAssertEqual(feature.records, [])
    }

    func testDetailVisitActionStateKeepsLocationFailuresSeparateFromSaveFailure() {
        XCTAssertEqual(
            PlaceVisitActionState.resolve(locationState: .unavailable, proximity: .locationUnavailable),
            .locationUnavailable
        )
        XCTAssertEqual(
            PlaceVisitActionState.resolve(locationState: .denied, proximity: .locationUnavailable),
            .permissionDenied
        )
        XCTAssertEqual(
            PlaceVisitActionState.resolve(locationState: .failed, proximity: .locationUnavailable),
            .locationFailed
        )
    }

    func testLocationFailuresDisableVisitRecordingButExposeLocationRetry() {
        for state in [
            PlaceVisitActionState.idle,
            .locationInaccurate,
            .locationUnavailable,
            .permissionDenied,
            .locationFailed
        ] {
            XCTAssertFalse(state.isRecordEnabled)
            XCTAssertTrue(state.showsLocationRetry)
        }

        XCTAssertTrue(PlaceVisitActionState.saveError.isRecordEnabled)
        XCTAssertFalse(PlaceVisitActionState.saveError.showsLocationRetry)
    }

    func testInaccurateLocationCannotSaveVisitAndExposesRetry() {
        let repository = InMemoryVisitRepository()
        let feature = MapFeatureModel(repository: repository)
        let pin = MapPin(
            districtID: "district-06",
            districtName: "북구",
            coordinate: .init(latitude: 36.0, longitude: 129.0)
        )

        feature.select(pin: pin)
        feature.updateLocationState(.authorized(.init(
            coordinate: .init(latitude: 36.000_2, longitude: 129.0),
            horizontalAccuracyMeters: 150
        )))

        XCTAssertEqual(feature.visitActionState, .locationInaccurate)
        XCTAssertFalse(try feature.recordVisit())
        XCTAssertTrue(feature.visitActionState.showsLocationRetry)
        XCTAssertEqual(feature.records, [])
    }

    func testSelectedPinFeedbackPulsesOnceThenReturnsToRest() {
        var feedback = MapPinSelectionFeedbackState()

        feedback.updateSelection(isSelected: true, reduceMotion: false)
        XCTAssertEqual(feedback.phase, .pulse)

        feedback.finishPulse()
        XCTAssertEqual(feedback.phase, .resting)

        feedback.updateSelection(isSelected: true, reduceMotion: true)
        XCTAssertEqual(feedback.phase, .resting)
    }

    func testPreviouslySelectedPinReturnsToRestWhenAnotherPinIsSelected() {
        var pinAFeedback = MapPinSelectionFeedbackState()
        var pinBFeedback = MapPinSelectionFeedbackState()

        pinAFeedback.updateSelection(isSelected: true, reduceMotion: false)
        XCTAssertEqual(pinAFeedback.phase, .pulse)

        pinBFeedback.updateSelection(isSelected: true, reduceMotion: false)
        pinAFeedback.updateSelection(isSelected: false, reduceMotion: false)

        XCTAssertEqual(pinAFeedback.phase, .resting)
        XCTAssertEqual(pinBFeedback.phase, .pulse)
    }

    func testMapPinPresentationDoesNotAddVisitCountDecoration() {
        XCTAssertEqual(MapPinPresentation(visitCount: 0).ringCount, 0)
        XCTAssertNil(MapPinPresentation(visitCount: 0).badgeText)
        XCTAssertEqual(MapPinPresentation(visitCount: 3).ringCount, 0)
        XCTAssertNil(MapPinPresentation(visitCount: 3).badgeText)
        XCTAssertNil(MapPinPresentation(visitCount: 12).badgeText)
    }

    func testSelectedPinFeedbackKeepsTheProvidedAssetStationary() {
        var feedback = MapPinSelectionFeedbackState()

        feedback.updateSelection(isSelected: true, reduceMotion: false)

        XCTAssertEqual(feedback.phase, .pulse)
        XCTAssertEqual(feedback.verticalOffset, 0)
        XCTAssertEqual(feedback.rotationDegrees, 0)

        feedback.finishPulse()

        XCTAssertEqual(feedback.verticalOffset, 0)
        XCTAssertEqual(feedback.rotationDegrees, 0)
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

    func testFixedOverviewTransformFitsTheEntirePohangSilhouetteAboveMinimumBar() {
        let viewport = CGSize(width: 393, height: 852)
        let transform = PohangGeographicContext.targetTransform(for: .compact, viewport: viewport)
        let canvasSize = PohangGeographicContext.canvasSize(in: viewport)
        let frame = PohangGeographicContext.pohangFrame(in: canvasSize)
        let canvasCenter = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        let displayedFrame = CGRect(
            x: viewport.width / 2 + (frame.minX - canvasCenter.x) * transform.scale + transform.offset.width,
            y: viewport.height / 2 + (frame.minY - canvasCenter.y) * transform.scale + transform.offset.height,
            width: frame.width * transform.scale,
            height: frame.height * transform.scale
        )

        XCTAssertTrue(
            PohangGeographicContext.visibleRect(for: .mapFocused, viewport: viewport).contains(displayedFrame),
            "The fixed map must keep Pohang's entire silhouette above the minimum profile bar."
        )
    }

    func testGestureCompletionOnlyCommitsTheUserTransformClampedToMapBounds() {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel(transform: .init(scale: 1.8, offset: CGSize(width: 70, height: -40)))

        sut.beginUserGesture(presentationTransform: sut.transform)
        sut.finishUserGesture(
            delta: .init(magnification: 1, translation: CGSize(width: 24, height: -18)),
            viewport: viewport
        )

        XCTAssertEqual(sut.transform.scale, 1.8)
        XCTAssertEqual(sut.transform.offset, CGSize(width: 94, height: -58))
        XCTAssertNil(sut.pendingFocus)
    }

    func testSelectedPinKeepsLargerRestingScaleAfterItsFinitePulse() {
        var feedback = MapPinSelectionFeedbackState()

        feedback.updateSelection(isSelected: true, reduceMotion: false)
        XCTAssertEqual(feedback.scale(isSelected: true, reduceMotion: false), 1.25)

        feedback.finishPulse()
        XCTAssertEqual(feedback.scale(isSelected: true, reduceMotion: false), 1.15)
        XCTAssertEqual(feedback.scale(isSelected: false, reduceMotion: false), 1)
    }

    func testReduceMotionSelectedPinUsesOpacityWithoutScaleOrPulse() {
        var feedback = MapPinSelectionFeedbackState()

        feedback.updateSelection(isSelected: true, reduceMotion: true)

        XCTAssertEqual(feedback.phase, .resting)
        XCTAssertEqual(feedback.scale(isSelected: true, reduceMotion: true), 1)
    }

    func testMapPinUsesOnlyTheSuppliedAssetAtAnAccessibleSize() {
        let presentation = MapPinPresentation(visitCount: 8)

        XCTAssertEqual(presentation.assetName, "pohang-place-pin")
        XCTAssertEqual(presentation.visualSize, 42)
        XCTAssertEqual(presentation.minimumHitTarget, 44)
        XCTAssertEqual(presentation.ringCount, 0)
        XCTAssertNil(presentation.badgeText)
    }

    func testPlaceDetailWaitsForTheFinitePinFeedback() {
        XCTAssertEqual(MapPlaceSelectionHandoff.feedbackDuration, .milliseconds(340))
        XCTAssertTrue(MapPlaceSelectionHandoff.presentsDetailAfterFeedback)
        XCTAssertFalse(MapPlaceSelectionHandoff.movesMapTransform)
    }

    func testUnifiedPohangGlassUsesOneOverlayWithoutChangingDistrictVisitOpacity() throws {
        let visitedSegment = try XCTUnwrap(PohangDistrictLayout.segments.first { $0.id == "district-06" })

        XCTAssertEqual(PohangUnifiedGlassPresentation.standard.overlayLayerCount, 1)
        XCTAssertTrue(PohangUnifiedGlassPresentation.standard.usesSystemGlassEffect)
        XCTAssertTrue(PohangUnifiedGlassPresentation.standard.masksGlassToPohangSilhouette)
        XCTAssertEqual(
            visitedSegment.resolvedOpacity { _ in 0.36 },
            0.36,
            accuracy: 0.0001
        )
    }

    func testInitialCompactTransformKeepsEveryPinInsideTheVisibleMapArea() {
        let viewport = CGSize(width: 393, height: 852)
        let transform = PohangGeographicContext.targetTransform(for: .compact, viewport: viewport)
        let canvasSize = PohangGeographicContext.canvasSize(in: viewport)
        let canvasCenter = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        let visibleRect = PohangGeographicContext.visibleRect(for: .compact, viewport: viewport)
        let pinRadius: CGFloat = 36

        for place in PohangPlaceCatalog.places {
            let point = PohangGeographicContext.contextPoint(
                forPohangNormalizedPoint: place.normalizedPoint,
                in: canvasSize
            )
            let screenPoint = CGPoint(
                x: viewport.width / 2 + (point.x - canvasCenter.x) * transform.scale + transform.offset.width,
                y: viewport.height / 2 + (point.y - canvasCenter.y) * transform.scale + transform.offset.height
            )

            XCTAssertTrue(
                visibleRect.insetBy(dx: pinRadius, dy: pinRadius).contains(screenPoint),
                "\(place.name) pin must be fully visible on first compact presentation."
            )
        }
    }

    func testMapFocusedVisibleRectUsesTheMinimumProfileSheetHeight() {
        let viewport = CGSize(width: 393, height: 852)

        XCTAssertEqual(
            PohangGeographicContext.visibleRect(for: .mapFocused, viewport: viewport).height,
            viewport.height - ProfileSheetPresentation.mapFocusedHeight - 56,
            accuracy: 0.001
        )
    }

    func testPlaceDetailDismissalSynchronizesMapBrowseModeWithFocusedRoute() {
        let coordinator = AppExperienceCoordinator()
        let route = ProfileSheetRouteModel()
        let placeID = UUID()

        coordinator.updateMapBrowseMode(for: .expanded)
        coordinator.presentPlaceDetail(placeID)

        XCTAssertTrue(coordinator.dismissPlaceDetail(id: placeID))
        route.restoreAfterPlaceDetail()

        XCTAssertEqual(route.route, .mapFocused)
        XCTAssertEqual(coordinator.mapBrowseMode, .mapFocused)
        XCTAssertEqual(coordinator.phase, .browsingMap(.mapFocused))
    }

    func testInitialMapTransformIsAppliedImmediatelyWithoutAutomaticFocus() {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()

        sut.initializeTransform(mode: .compact, viewport: viewport)

        XCTAssertEqual(
            sut.transform,
            PohangGeographicContext.targetTransform(for: .compact, viewport: viewport)
        )
        XCTAssertNil(sut.pendingFocus)
        XCTAssertTrue(sut.pausesAnimationTimeline)
    }

    func testRepeatedInitialTransformDoesNotOverwriteUserGestureTransform() {
        let viewport = CGSize(width: 393, height: 852)
        let sut = MapInteractionModel()

        sut.initializeTransform(mode: .compact, viewport: viewport)
        sut.beginUserGesture(presentationTransform: .init(scale: 1.5, offset: CGSize(width: 60, height: -40)))
        sut.initializeTransform(mode: .compact, viewport: viewport)

        XCTAssertEqual(sut.transform, .init(scale: 1.5, offset: CGSize(width: 60, height: -40)))
    }

    func testFixedPohangMapRemovesGesturesAndExternalContext() {
        XCTAssertFalse(PohangMapPresentation.allowsUserGestures)
        XCTAssertFalse(PohangMapPresentation.rendersExternalContext)
        XCTAssertTrue(PohangMapPresentation.keepsTransformOnPinSelection)
    }

    func testAnimatedBackgroundCapsRefreshAndPausesForAccessibility() {
        XCTAssertEqual(PohangBackgroundAnimationPolicy.maximumFramesPerSecond, 15)
        XCTAssertTrue(
            PohangBackgroundAnimationPolicy.isPaused(
                reduceMotion: true,
                sceneIsActive: true
            )
        )
        XCTAssertTrue(
            PohangBackgroundAnimationPolicy.isPaused(
                reduceMotion: false,
                sceneIsActive: false
            )
        )
        XCTAssertFalse(
            PohangBackgroundAnimationPolicy.isPaused(
                reduceMotion: false,
                sceneIsActive: true
            )
        )
    }

    func testEveryProfileRouteUsesTheSameFixedOverviewTransform() {
        let viewport = CGSize(width: 393, height: 852)
        let fixed = PohangGeographicContext.fixedOverviewTransform(viewport: viewport)

        XCTAssertEqual(PohangGeographicContext.targetTransform(for: .mapFocused, viewport: viewport), fixed)
        XCTAssertEqual(PohangGeographicContext.targetTransform(for: .compact, viewport: viewport), fixed)
        XCTAssertEqual(PohangGeographicContext.targetTransform(for: .expanded, viewport: viewport), fixed)
    }
}

private final class FailingVisitRepository: MapVisitRepository {
    enum Failure: Error {
        case saveFailed
    }

    func fetchAll() throws -> [MapVisitRecord] { [] }

    func save(_ record: MapVisitRecord) throws {
        throw Failure.saveFailed
    }
}

private enum RewardPersistenceFailure: Error {
    case saveFailed
}

private final class CountingVisitRepository: MapVisitRepository {
    private(set) var records: [MapVisitRecord] = []
    private(set) var saveCallCount = 0

    func fetchAll() throws -> [MapVisitRecord] { records }

    func save(_ record: MapVisitRecord) throws {
        saveCallCount += 1
        records.append(record)
    }
}
