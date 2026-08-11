import Observation

@MainActor
@Observable
final class ProfileSheetRouteModel {
    enum Route: Equatable {
        case compact
        case expanded
    }

    var isPresented = true
    private(set) var route: Route = .compact
    private var isQRExchangeQueued = false

    func setRoute(_ route: Route) {
        self.route = route
    }

    func beginQRExchange() {
        route = .compact
        isQRExchangeQueued = true
        isPresented = false
    }

    func consumeQueuedQRExchange() -> Bool {
        guard isQRExchangeQueued else { return false }
        isQRExchangeQueued = false
        return true
    }

    func restoreAfterSheetDismissal() {
        route = .compact
        isPresented = true
    }

    func restoreAfterQRExchange() {
        isQRExchangeQueued = false
        restoreAfterSheetDismissal()
    }

    func restoreAfterProfileEditing() {
        restoreAfterSheetDismissal()
    }
}
