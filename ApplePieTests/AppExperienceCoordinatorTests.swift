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

        sut.dismissPlaceDetail(id: placeID)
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

    func testStaleRewardEventsCannotChangeTheActivePlaceExperience() {
        let activeID = UUID()
        let staleID = UUID()
        let sut = AppExperienceCoordinator()

        sut.selectPlace(id: activeID)
        sut.beginVisitVerification(id: activeID)
        sut.completeRewardPersistence(id: staleID)
        sut.failVisitVerification(id: staleID)
        sut.dismissPlaceDetail(id: staleID)

        XCTAssertEqual(sut.activeScreen, .placeDetail(activeID))
        XCTAssertEqual(sut.phase, .verifyingVisit(activeID))
        XCTAssertFalse(sut.isRewardPresented)
    }

    func testStaleRewardDismissCannotCloseTheActiveReward() {
        let activeID = UUID()
        let staleID = UUID()
        let sut = AppExperienceCoordinator()

        sut.selectPlace(id: activeID)
        sut.beginVisitVerification(id: activeID)
        sut.completeRewardPersistence(id: activeID)
        sut.dismissPlaceDetail(id: activeID)
        sut.dismissReward(id: staleID)

        XCTAssertEqual(sut.phase, .presentingReward(activeID))
    }

    func testRewardDismissalDefersProfileRestoreUntilOverlayCompletes() {
        let route = ProfileSheetRouteModel()

        route.beginPlaceDetail()
        XCTAssertTrue(route.presentQueuedPlaceDetail())

        route.restoreAfterPlaceDetail(rewardIsPending: true)

        XCTAssertFalse(route.isPresented)
        XCTAssertFalse(route.isPlaceDetailPresented)

        route.restoreAfterRewardDismissal()

        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .mapFocused)
    }

    func testOrdinaryPlaceDismissalRestoresProfileImmediately() {
        let route = ProfileSheetRouteModel()

        route.beginPlaceDetail()
        XCTAssertTrue(route.presentQueuedPlaceDetail())

        route.restoreAfterPlaceDetail(rewardIsPending: false)

        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .mapFocused)
    }
}
