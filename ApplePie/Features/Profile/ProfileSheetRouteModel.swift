import Observation

@MainActor
@Observable
final class ProfileSheetRouteModel {
    enum Route: Equatable {
        case mapFocused
        case compact
        case expanded
    }

    var isPresented = true
    var isPlaceDetailPresented = false
    private(set) var mapLocationRequestVersion = 0
    private(set) var route: Route = .compact
    private var pendingPresentation: PendingPresentation?
    private var restoresAfterDismissal = true
    private var defersProfileRestoreUntilRewardDismissal = false

    private enum PendingPresentation {
        case placeDetail
        case qrScanner
    }

    func setRoute(_ route: Route) {
        self.route = route
    }

    func focusMap() {
        guard route != .mapFocused else { return }
        route = .mapFocused
    }

    func prepareForMapInteraction() {
        // Map gestures belong to the map transform; they never select a sheet detent.
    }

    func requestMapLocation() {
        mapLocationRequestVersion += 1
    }

    func showInlineQR() {
        route = .compact
    }

    func beginQRScanner() {
        restoresAfterDismissal = true
        route = .compact
        isPlaceDetailPresented = false
        pendingPresentation = .qrScanner
        isPresented = false
    }

    func consumeQueuedQRScanner() -> Bool {
        guard pendingPresentation == .qrScanner else { return false }
        pendingPresentation = nil
        return true
    }

    func beginPlaceDetail() {
        if isPresented {
            restoresAfterDismissal = true
            pendingPresentation = .placeDetail
            isPlaceDetailPresented = false
            isPresented = false
        } else {
            pendingPresentation = nil
            isPlaceDetailPresented = true
        }
    }

    func presentQueuedPlaceDetail() -> Bool {
        guard pendingPresentation == .placeDetail else { return false }
        pendingPresentation = nil
        isPresented = false
        isPlaceDetailPresented = true
        return true
    }

    func restoreAfterSheetDismissal() {
        route = .compact

        guard restoresAfterDismissal else {
            restoresAfterDismissal = true
            return
        }

        isPresented = true
    }

    func dismissProfile() {
        pendingPresentation = nil
        isPlaceDetailPresented = false
        route = .mapFocused
        restoresAfterDismissal = true
        isPresented = true
    }

    func restoreAfterPlaceDetail(rewardIsPending: Bool = false) {
        pendingPresentation = nil
        isPlaceDetailPresented = false
        route = .mapFocused

        guard rewardIsPending else {
            isPresented = true
            return
        }

        defersProfileRestoreUntilRewardDismissal = true
    }

    func restoreAfterRewardDismissal() {
        guard defersProfileRestoreUntilRewardDismissal else { return }
        defersProfileRestoreUntilRewardDismissal = false
        isPresented = true
        route = .mapFocused
    }

    func restoreAfterQRScanner() {
        pendingPresentation = nil
        isPlaceDetailPresented = false
        restoreAfterSheetDismissal()
    }

    func restoreAfterProfileEditing() {
        restoreAfterSheetDismissal()
    }
}
