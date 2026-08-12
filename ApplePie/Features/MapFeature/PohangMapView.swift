import SwiftUI
import Observation

struct PohangMapView: View {
    @State private var feature: MapFeatureModel
    @State private var locationProvider = LiveLocationProvider()
    @State private var rewardPresentation = RewardAcquisitionPresentationModel()
    @State private var mapInteraction = MapInteractionModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    private let routeModel: ProfileSheetRouteModel
    private let coordinator: AppExperienceCoordinator
    private let onRewardAcquired: (String) throws -> Void

    init(
        repository: any MapVisitRepository = InMemoryVisitRepository(),
        routeModel: ProfileSheetRouteModel = ProfileSheetRouteModel(),
        coordinator: AppExperienceCoordinator = AppExperienceCoordinator(),
        onRewardAcquired: @escaping (String) throws -> Void = { _ in }
    ) {
        _feature = State(initialValue: MapFeatureModel(repository: repository))
        self.routeModel = routeModel
        self.coordinator = coordinator
        self.onRewardAcquired = onRewardAcquired
    }

    var body: some View {
        @Bindable var routeModel = routeModel
        ZStack {
            PohangMapBackdrop()
                .ignoresSafeArea()

            map

            if let rewardPlace = rewardPresentation.rewardPlace {
                RewardAcquisitionOverlay(place: rewardPlace) {
                    guard coordinator.dismissReward(id: rewardPlace.id) else { return }
                    withAnimation(rewardAnimation, completionCriteria: .removed) {
                        rewardPresentation.dismissReward()
                    } completion: {
                        routeModel.restoreAfterRewardDismissal()
                    }
                }
            }
        }
        .ignoresSafeArea()
        .task {
            try? feature.loadVisits()
            locationProvider.onStateChange = { feature.updateLocationState($0) }
        }
        .onChange(of: routeModel.mapLocationRequestVersion) {
            requestLocationForDetail()
        }
        .sheet(isPresented: $routeModel.isPlaceDetailPresented, onDismiss: {
            guard let place = rewardPresentation.detailPlace else { return }
            let rewardIsPending = coordinator.isRewardPresented(id: place.id)
            guard coordinator.dismissPlaceDetail(id: place.id) else { return }

            withAnimation(rewardAnimation) {
                if rewardIsPending {
                    rewardPresentation.presentPersistedReward()
                } else {
                    rewardPresentation.discardPendingReward()
                }
            }
            routeModel.restoreAfterPlaceDetail(rewardIsPending: rewardIsPending)
        }) {
            if let place = rewardPresentation.detailPlace {
                PlaceDetailSheet(
                    place: place,
                    visitActionState: feature.visitActionState,
                    requestLocation: requestLocationForDetail
                ) {
                    coordinator.beginVisitVerification(id: place.id)
                    do {
                        guard try feature.recordVisit() else {
                            coordinator.failVisitVerification(id: place.id)
                            return
                        }

                        try feature.persistReward {
                            try onRewardAcquired(place.rewardEmojiID)
                        }
                        coordinator.completeRewardPersistence(id: place.id)
                        rewardPresentation.queuePersistedReward(for: coordinator.phase)
                    } catch {
                        coordinator.failVisitVerification(id: place.id)
                        return
                    }

                    if coordinator.isRewardPresented(id: place.id) {
                        routeModel.isPlaceDetailPresented = false
                    }
                }
                .onAppear {
                    coordinator.presentPlaceDetail(place.id)
                }
            } else {
                EmptyView()
            }
        }
    }

    private var map: some View {
        GeometryReader { geometry in
            ZoomablePohangMapView(
                interaction: mapInteraction,
                opacityForDistrict: feature.glassOpacity(for:),
                visitCountForDistrict: feature.visitCount(for:),
                selectedPlaceID: feature.selectedPin?.placeID,
                onMapInteraction: routeModel.prepareForMapInteraction,
                onBrowseModeChange: { mode in
                    routeModel.setRoute(route(for: mode))
                }
            ) { place in
                feature.select(pin: ZoomablePohangMapView.pin(for: place))
                rewardPresentation.select(place)
                coordinator.selectPlace(id: place.id)
                focusMap(on: place, viewport: geometry.size)
                routeModel.beginPlaceDetail()
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .animation(
                reduceMotion
                    ? .none
                    : .easeInOut(duration: AppDesignTokens.Animation.standardDuration),
                value: feature.records.count
            )
            .onAppear {
                mapInteraction.initializeTransform(
                    mode: coordinator.mapBrowseMode,
                    viewport: geometry.size
                )
            }
            .onChange(of: coordinator.mapBrowseMode) { _, mode in
                guard mapInteraction.browseMode != mode else { return }
                focusMap(for: mode, viewport: geometry.size)
            }
        }
    }

    private func focusMap(for mode: MapBrowseMode, viewport: CGSize) {
        let startTime = Date.timeIntervalSinceReferenceDate
        let didStart = mapInteraction.focus(
            mode: mode,
            viewport: viewport,
            experiencePhase: coordinator.phase,
            at: startTime
        )
        guard didStart else { return }

        if reduceMotion {
            mapInteraction.completeAutomaticFocus(
                at: startTime + MapInteractionModel.automaticFocusDuration
            )
        }
    }

    private func focusMap(
        on place: PohangPlaceCatalog.PlaceDefinition,
        viewport: CGSize
    ) {
        let update = {
            mapInteraction.focus(
                place: place,
                viewport: viewport,
                at: Date.timeIntervalSinceReferenceDate
            )
        }
        if reduceMotion {
            update()
        } else {
            withAnimation(.easeInOut(duration: 0.4), update)
        }
    }

    private func route(for mode: MapBrowseMode) -> ProfileSheetRouteModel.Route {
        switch mode {
        case .mapFocused: .compact
        case .compact: .compact
        case .expanded: .expanded
        }
    }

    private func requestLocationForDetail() {
        if feature.locationState == .denied {
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                openURL(settingsURL)
            }
        } else {
            locationProvider.requestWhenInUseAndStart()
        }
    }

    private var rewardAnimation: Animation {
        reduceMotion
            ? .easeInOut(duration: AppDesignTokens.Animation.quickDuration)
            : .spring(response: AppDesignTokens.Animation.standardDuration, dampingFraction: 0.78)
    }

}

private struct PohangMapBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(profileHex: "#081A61")!,
                    Color(profileHex: "#0D53C7")!,
                    Color(profileHex: "#14B9DD")!,
                    Color(profileHex: "#38D6C4")!
                ],
                startPoint: .topTrailing,
                endPoint: .bottomLeading
            )

            RadialGradient(
                colors: [Color(profileHex: "#8CF3DE")!.opacity(0.92), .clear],
                center: .topLeading,
                startRadius: 4,
                endRadius: 420
            )

            RadialGradient(
                colors: [Color(profileHex: "#062E8F")!.opacity(0.92), .clear],
                center: .bottomTrailing,
                startRadius: 8,
                endRadius: 380
            )

            AngularGradient(
                colors: [
                    .clear,
                    Color(profileHex: "#61E8F1")!.opacity(0.42),
                    Color(profileHex: "#182E9A")!.opacity(0.40),
                    .clear
                ],
                center: .center
            )
            .blur(radius: 20)

            LinearGradient(
                colors: [.white.opacity(0.22), .clear, .white.opacity(0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

@MainActor
@Observable
final class RewardAcquisitionPresentationModel {
    private(set) var selectedPlace: PohangPlaceCatalog.PlaceDefinition?
    private(set) var detailPlace: PohangPlaceCatalog.PlaceDefinition?
    private(set) var pendingRewardPlace: PohangPlaceCatalog.PlaceDefinition?
    private(set) var rewardPlace: PohangPlaceCatalog.PlaceDefinition?

    func select(_ place: PohangPlaceCatalog.PlaceDefinition) {
        selectedPlace = place
        detailPlace = place
    }

    func queuePersistedReward(for phase: AppExperiencePhase) {
        guard case let .presentingReward(id) = phase, id == selectedPlace?.id else { return }
        pendingRewardPlace = selectedPlace
        selectedPlace = nil
    }

    func presentPersistedReward() {
        rewardPlace = pendingRewardPlace
        pendingRewardPlace = nil
        selectedPlace = nil
        detailPlace = nil
    }

    func discardPendingReward() {
        pendingRewardPlace = nil
        selectedPlace = nil
        detailPlace = nil
    }

    func dismissReward() {
        rewardPlace = nil
    }
}

#Preview {
    PohangMapView()
}
