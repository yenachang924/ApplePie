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
}
