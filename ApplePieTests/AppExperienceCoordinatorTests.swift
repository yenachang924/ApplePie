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
}
