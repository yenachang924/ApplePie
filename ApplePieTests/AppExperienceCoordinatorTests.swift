import XCTest
@testable import ApplePie

@MainActor
final class AppExperienceCoordinatorTests: XCTestCase {
    func testInlineQRDoesNotCreateAFifthScreen() {
        let sut = AppExperienceCoordinator()

        sut.toggleInlineQR()

        XCTAssertTrue(sut.isInlineQRPresented)
        XCTAssertEqual(sut.activeScreen, .mapProfile)
    }

    func testScannerIsTheOnlyQRModal() {
        let sut = AppExperienceCoordinator()

        sut.presentQRScanner()
        XCTAssertEqual(sut.activeScreen, .qrScanner)

        sut.dismissQRScanner()
        XCTAssertEqual(sut.activeScreen, .mapProfile)
    }

    func testScannerWaitsForProfileDismissalThenRestoresCompactProfile() {
        let coordinator = AppExperienceCoordinator()
        let route = ProfileSheetRouteModel()
        route.setRoute(.expanded)

        route.beginQRScanner()

        XCTAssertFalse(route.isPresented)
        XCTAssertEqual(coordinator.activeScreen, .mapProfile)
        XCTAssertTrue(route.consumeQueuedQRScanner())

        coordinator.presentQRScanner()
        XCTAssertEqual(coordinator.activeScreen, .qrScanner)

        coordinator.dismissQRScanner()
        route.restoreAfterQRScanner()

        XCTAssertEqual(coordinator.activeScreen, .mapProfile)
        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .compact)
    }

    func testPlaceDetailSelectionAndDismissalUseCoordinatorScreen() {
        let sut = AppExperienceCoordinator()
        let placeID = UUID()

        sut.presentPlaceDetail(placeID)
        XCTAssertEqual(sut.activeScreen, .placeDetail(placeID))

        sut.dismissPlaceDetail()
        XCTAssertEqual(sut.activeScreen, .mapProfile)
    }

    func testRewardCannotPresentBeforeBothStoresSucceed() {
        let id = UUID()
        let sut = AppExperienceCoordinator()

        sut.selectPlace(id: id)
        sut.beginVisitVerification(id: id)

        XCTAssertEqual(sut.phase, .verifyingVisit(id))
        XCTAssertFalse(sut.isRewardPresented)
    }

    func testPersistedRewardTransitionsToPresentation() {
        let id = UUID()
        let sut = AppExperienceCoordinator()

        sut.selectPlace(id: id)
        sut.beginVisitVerification(id: id)
        sut.completeRewardPersistence(id: id)

        XCTAssertEqual(sut.phase, .presentingReward(id))
        XCTAssertTrue(sut.isRewardPresented)
    }

    func testFailedVisitVerificationReturnsToRetryablePlaceDetail() {
        let id = UUID()
        let sut = AppExperienceCoordinator()

        sut.selectPlace(id: id)
        sut.beginVisitVerification(id: id)
        sut.failVisitVerification(id: id)

        XCTAssertEqual(sut.phase, .viewingPlace(id))
        XCTAssertFalse(sut.isRewardPresented)
        XCTAssertEqual(sut.activeScreen, .placeDetail(id))
    }

    func testVisitVerificationIgnoresAStalePlaceEvent() {
        let selectedID = UUID()
        let staleID = UUID()
        let sut = AppExperienceCoordinator()

        sut.selectPlace(id: selectedID)
        sut.beginVisitVerification(id: staleID)

        XCTAssertEqual(sut.phase, .selectingPlace(selectedID))
        XCTAssertEqual(sut.activeScreen, .mapProfile)
    }
}
