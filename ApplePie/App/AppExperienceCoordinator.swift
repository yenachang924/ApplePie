import Foundation
import Observation

enum AppScreen: Equatable {
    case mapProfile
    case placeDetail(UUID)
    case profileEditor
    case qrScanner
}

enum MapBrowseMode: Equatable {
    case mapFocused
    case compact
    case expanded
}

@MainActor
@Observable
final class AppExperienceCoordinator {
    private(set) var activeScreen: AppScreen = .mapProfile
    static let supportedScreenCount = 4
    var mapBrowseMode: MapBrowseMode = .compact
    var isInlineQRPresented = false

    func toggleInlineQR() {
        guard activeScreen == .mapProfile else { return }
        isInlineQRPresented.toggle()
    }

    func presentInlineQR() {
        guard activeScreen == .mapProfile else { return }
        isInlineQRPresented = true
    }

    func presentQRScanner() {
        isInlineQRPresented = false
        activeScreen = .qrScanner
    }

    func dismissQRScanner() {
        activeScreen = .mapProfile
    }

    func presentPlaceDetail(_ id: UUID) {
        isInlineQRPresented = false
        activeScreen = .placeDetail(id)
    }

    func dismissPlaceDetail() {
        activeScreen = .mapProfile
    }

    func presentProfileEditor() {
        activeScreen = .profileEditor
    }

    func dismissProfileEditor() {
        activeScreen = .mapProfile
    }

    func updateMapBrowseMode(for route: ProfileSheetRouteModel.Route) {
        switch route {
        case .mapFocused:
            mapBrowseMode = .mapFocused
        case .compact:
            mapBrowseMode = .compact
        case .expanded:
            mapBrowseMode = .expanded
        }
    }
}
