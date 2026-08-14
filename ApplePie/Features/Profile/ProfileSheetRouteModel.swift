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

    private enum PendingPresentation {
        case qrExchange
        case placeDetail
    }

    func setRoute(_ route: Route) {
        self.route = route
    }

    func focusMap() {
        guard route != .mapFocused else { return }
        route = .mapFocused
    }

    func requestMapLocation() {
        mapLocationRequestVersion += 1
    }

    func beginQRExchange() {
        restoresAfterDismissal = true
        route = .compact
        isPlaceDetailPresented = false
        pendingPresentation = .qrExchange
        isPresented = false
    }

    func consumeQueuedQRExchange() -> Bool {
        guard pendingPresentation == .qrExchange else { return false }
        pendingPresentation = nil
        return true
    }

    func beginPlaceDetail() {
        restoresAfterDismissal = true
        route = .compact
        if isPresented {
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
        route = .compact
        restoresAfterDismissal = false
        isPresented = false
    }

    func restoreAfterQRExchange() {
        pendingPresentation = nil
        isPlaceDetailPresented = false
        restoreAfterSheetDismissal()
    }

    func restoreAfterPlaceDetail() {
        pendingPresentation = nil
        isPlaceDetailPresented = false
        restoreAfterSheetDismissal()
    }

    func restoreAfterProfileEditing() {
        restoreAfterSheetDismissal()
    }
}
