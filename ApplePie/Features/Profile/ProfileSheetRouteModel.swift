import Observation

@MainActor
@Observable
final class ProfileSheetRouteModel {
    enum Route: Equatable {
        case compact
        case expanded
    }

    var isPresented = true
    var isPlaceDetailPresented = false
    private(set) var route: Route = .compact
    private var pendingPresentation: PendingPresentation?

    private enum PendingPresentation {
        case qrExchange
        case placeDetail
    }

    func setRoute(_ route: Route) {
        self.route = route
    }

    func beginQRExchange() {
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
        route = .compact
        pendingPresentation = .placeDetail
        isPlaceDetailPresented = false
        isPresented = false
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
        isPresented = true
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
