import SwiftUI
import Observation

struct PohangMapView: View {
    @State private var feature: MapFeatureModel
    @State private var locationProvider = LiveLocationProvider()
    @State private var rewardPresentation = RewardAcquisitionPresentationModel()
    @State private var mapTransform = PohangMapTransform()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    private let routeModel: ProfileSheetRouteModel
    private let onRewardAcquired: (String) throws -> Void

    init(
        repository: any MapVisitRepository = InMemoryVisitRepository(),
        routeModel: ProfileSheetRouteModel = ProfileSheetRouteModel(),
        onRewardAcquired: @escaping (String) throws -> Void = { _ in }
    ) {
        _feature = State(initialValue: MapFeatureModel(repository: repository))
        self.routeModel = routeModel
        self.onRewardAcquired = onRewardAcquired
    }

    var body: some View {
        @Bindable var routeModel = routeModel
        ZStack {
            (Color(profileHex: PohangDistrictLayout.backgroundHex) ?? Color.cyan.opacity(0.2))
                .ignoresSafeArea()

            map

            VStack {
                HStack {
                    Spacer()
                    Button {
                        locationProvider.requestWhenInUseAndStart()
                    } label: {
                        Image(systemName: "location.fill")
                            .font(.headline)
                            .frame(width: 48, height: 48)
                            .modifier(FloatingMapControlSurface())
                    }
                    .buttonStyle(PressFeedbackButtonStyle())
                    .accessibilityLabel("현재 위치 확인")
                }
                Spacer()
            }
            .padding(.top, AppDesignTokens.Spacing.standard)
            .padding(.horizontal, AppDesignTokens.Spacing.standard)

            if let rewardPlace = rewardPresentation.rewardPlace {
                RewardAcquisitionOverlay(place: rewardPlace) {
                    withAnimation(rewardAnimation) {
                        rewardPresentation.dismissReward()
                    }
                }
            }
        }
        .ignoresSafeArea()
        .task {
            try? feature.loadVisits()
            locationProvider.onStateChange = { feature.updateLocationState($0) }
        }
        .sheet(isPresented: $routeModel.isPlaceDetailPresented, onDismiss: {
            withAnimation(rewardAnimation) {
                rewardPresentation.detailSheetDidDismiss()
            }
            routeModel.restoreAfterPlaceDetail()
        }) {
            if let place = rewardPresentation.detailPlace {
                PlaceDetailSheet(
                    place: place,
                    visitActionState: feature.visitActionState,
                    requestLocation: requestLocationForDetail
                ) {
                    if try feature.recordVisit() {
                        try rewardPresentation.recordVisitSucceeded(afterPersistingReward: {
                            try feature.persistReward {
                                try onRewardAcquired(place.rewardEmojiID)
                            }
                        })
                        routeModel.isPlaceDetailPresented = false
                    }
                }
            } else {
                EmptyView()
            }
        }
    }

    private var map: some View {
        GeometryReader { geometry in
            let canvasRect = PohangDistrictLayout.canvasRect(in: geometry.size)

            ZoomablePohangMapView(
                transform: $mapTransform,
                opacityForDistrict: feature.glassOpacity(for:),
                selectedPlaceID: feature.selectedPin?.placeID
            ) { place in
                feature.select(pin: ZoomablePohangMapView.pin(for: place))
                rewardPresentation.select(place)
                routeModel.beginPlaceDetail()
            }
            .frame(width: canvasRect.width, height: canvasRect.height)
            .position(x: canvasRect.midX, y: canvasRect.midY)
            .animation(
                reduceMotion
                    ? .none
                    : .easeInOut(duration: AppDesignTokens.Animation.standardDuration),
                value: feature.records.count
            )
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

private struct FloatingMapControlSurface: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .foregroundStyle(Color.blue)
                .glassEffect()
        } else {
            content
                .foregroundStyle(Color.blue)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1))
        }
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

    func recordVisitSucceeded(afterPersistingReward persistReward: () throws -> Void) throws {
        try persistReward()
        pendingRewardPlace = selectedPlace
        selectedPlace = nil
    }

    func detailSheetDidDismiss() {
        rewardPlace = pendingRewardPlace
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
