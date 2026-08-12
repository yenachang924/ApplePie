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

enum AppExperiencePhase: Equatable {
    case launching
    case browsingMap(MapBrowseMode)
    case selectingPlace(UUID)
    case viewingPlace(UUID)
    case verifyingVisit(UUID)
    case presentingReward(UUID)
}

@MainActor
@Observable
final class AppExperienceCoordinator {
    private(set) var activeScreen: AppScreen = .mapProfile
    private(set) var phase: AppExperiencePhase = .browsingMap(.compact)
    static let supportedScreenCount = 4
    var mapBrowseMode: MapBrowseMode = .compact
    var isInlineQRPresented = false

    var isRewardPresented: Bool {
        if case .presentingReward = phase { return true }
        return false
    }

    func isRewardPresented(id: UUID) -> Bool {
        phase == .presentingReward(id)
    }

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
        activeScreen = .placeDetail(id)
        phase = .viewingPlace(id)
    }

    func selectPlace(id: UUID) {
        isInlineQRPresented = false
        phase = .selectingPlace(id)
    }

    func beginVisitVerification(id: UUID) {
        guard phase == .selectingPlace(id) || phase == .viewingPlace(id) else { return }
        activeScreen = .placeDetail(id)
        phase = .verifyingVisit(id)
    }

    func completeRewardPersistence(id: UUID) {
        guard phase == .verifyingVisit(id) else { return }
        phase = .presentingReward(id)
    }

    func failVisitVerification(id: UUID) {
        guard phase == .verifyingVisit(id) else { return }
        activeScreen = .placeDetail(id)
        phase = .viewingPlace(id)
    }

    @discardableResult
    func dismissPlaceDetail(id: UUID) -> Bool {
        guard activeScreen == .placeDetail(id) else { return false }

        if phase == .viewingPlace(id) || phase == .verifyingVisit(id) {
            activeScreen = .mapProfile
            mapBrowseMode = .mapFocused
            phase = .browsingMap(.mapFocused)
            return true
        }

        if phase == .presentingReward(id) {
            activeScreen = .mapProfile
            mapBrowseMode = .mapFocused
            return true
        }

        return false
    }

    @discardableResult
    func dismissReward(id: UUID) -> Bool {
        guard activeScreen == .mapProfile, phase == .presentingReward(id) else { return false }
        mapBrowseMode = .mapFocused
        phase = .browsingMap(.mapFocused)
        return true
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

        guard
            activeScreen == .mapProfile,
            isRewardPresented == false,
            case .browsingMap = phase
        else { return }
        phase = .browsingMap(mapBrowseMode)
    }
}
