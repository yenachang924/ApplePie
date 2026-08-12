import SwiftUI
import Observation

struct PohangMapView: View {
    @State private var feature: MapFeatureModel
    @State private var locationProvider = LiveLocationProvider()
    @State private var rewardPresentation = RewardAcquisitionPresentationModel()
    @State private var mapInteraction = MapInteractionModel()
    @State private var placeSelectionTask: Task<Void, Never>?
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
                selectPlace(place)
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
        }
    }

    private func selectPlace(_ place: PohangPlaceCatalog.PlaceDefinition) {
        placeSelectionTask?.cancel()
        feature.select(pin: ZoomablePohangMapView.pin(for: place))
        rewardPresentation.select(place)
        coordinator.selectPlace(id: place.id)

        placeSelectionTask = Task { @MainActor in
            let duration = reduceMotion
                ? MapPlaceSelectionHandoff.reduceMotionFeedbackDuration
                : MapPlaceSelectionHandoff.feedbackDuration
            try? await Task.sleep(for: duration)
            guard
                Task.isCancelled == false,
                feature.selectedPin?.placeID == place.id
            else { return }
            routeModel.beginPlaceDetail()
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

enum MapPlaceSelectionHandoff {
    static let feedbackDuration: Duration = .milliseconds(340)
    static let reduceMotionFeedbackDuration: Duration = .milliseconds(120)
    static let presentsDetailAfterFeedback = true
    static let movesMapTransform = false
}

private struct PohangMapBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let paused = PohangBackgroundAnimationPolicy.isPaused(
            reduceMotion: reduceMotion,
            sceneIsActive: scenePhase == .active
        )
        TimelineView(.animation(
            minimumInterval: 1 / Double(PohangBackgroundAnimationPolicy.maximumFramesPerSecond),
            paused: paused
        )) { timeline in
            let phase = paused ? 0 : timeline.date.timeIntervalSinceReferenceDate * 0.10
            MeshGradient(
                width: 3,
                height: 3,
                points: PohangBackgroundAnimationPolicy.points(phase: phase),
                colors: PohangBackgroundAnimationPolicy.colors
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

enum PohangBackgroundAnimationPolicy {
    static let maximumFramesPerSecond = 15

    static let colors: [Color] = [
        Color(profileHex: "#0A245F")!, Color(profileHex: "#205BC8")!, Color(profileHex: "#152F73")!,
        Color(profileHex: "#10B8CF")!, Color(profileHex: "#42D9C5")!, Color(profileHex: "#0E72D4")!,
        Color(profileHex: "#19D4C4")!, Color(profileHex: "#0EA8D4")!, Color(profileHex: "#16489E")!
    ]

    static func isPaused(reduceMotion: Bool, sceneIsActive: Bool) -> Bool {
        reduceMotion || !sceneIsActive
    }

    static func points(phase: TimeInterval) -> [SIMD2<Float>] {
        let x = Float(0.5 + sin(phase) * 0.06)
        let y = Float(0.5 + cos(phase * 0.83) * 0.05)
        return [
            [0, 0], [0.5, 0], [1, 0],
            [0, 0.5], [x, y], [1, 0.5],
            [0, 1], [0.5, 1], [1, 1]
        ]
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
