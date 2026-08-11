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
                LocationStatusCapsule(text: locationStatusText, phase: locationVisualPhase)
                    .padding(.top, AppDesignTokens.Spacing.standard)
                Spacer()
            }
            .padding(.horizontal, AppDesignTokens.Spacing.standard)

            VStack {
                HStack {
                    Spacer()
                    Button {
                        locationProvider.requestWhenInUseAndStart()
                    } label: {
                        Image(systemName: "location.fill")
                            .font(.headline)
                            .frame(width: 44, height: 44)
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
        .ignoresSafeArea(edges: .bottom)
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
                    do {
                        if try feature.recordVisit() {
                            try rewardPresentation.recordVisitSucceeded(afterPersistingReward: {
                                try onRewardAcquired(place.rewardEmojiID)
                            })
                            routeModel.isPlaceDetailPresented = false
                        }
                    } catch {
                        // The feature model keeps the sheet open and exposes no success state on save failure.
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

    private var locationVisualPhase: LocationVisualPhase {
        LocationVisualPhase.resolve(
            locationState: feature.locationState,
            proximity: feature.proximity
        )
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

    private var locationStatusText: String {
        switch feature.locationState {
        case .idle, .requestingPermission:
            "GPS로 방문 위치를 확인해 주세요"
        case .denied:
            "위치 권한이 거부되었어요"
        case .unavailable, .failed:
            "현재 위치를 가져올 수 없어요"
        case .authorized:
            switch feature.proximity {
            case let .eligible(distanceMeters): "핀까지 \(distanceMeters)m · 방문 가능"
            case let .outsideRadius(distanceMeters): "핀까지 \(distanceMeters)m · 100m 안으로 이동해 주세요"
            case let .locationInaccurate(accuracyMeters):
                if let accuracyMeters {
                    "GPS 정확도 \(accuracyMeters)m · 다시 확인해 주세요"
                } else {
                    "GPS 정확도를 확인할 수 없어요"
                }
            case .locationUnavailable: "방문할 장소 핀을 선택해 주세요"
            }
        }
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
