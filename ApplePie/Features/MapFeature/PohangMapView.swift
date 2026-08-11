import SwiftUI
import Observation

struct PohangMapView: View {
    @State private var feature: MapFeatureModel
    @State private var locationProvider = LiveLocationProvider()
    @State private var rewardPresentation = RewardAcquisitionPresentationModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let onRewardAcquired: (String) -> Void

    init(
        repository: any MapVisitRepository = InMemoryVisitRepository(),
        onRewardAcquired: @escaping (String) -> Void = { _ in }
    ) {
        _feature = State(initialValue: MapFeatureModel(repository: repository))
        self.onRewardAcquired = onRewardAcquired
    }

    var body: some View {
        ZStack {
            (Color(profileHex: PohangDistrictLayout.backgroundHex) ?? Color.cyan.opacity(0.2))
                .ignoresSafeArea()

            map

            VStack {
                LocationStatusCapsule(text: locationStatusText, isEligible: isEligible)
                    .padding(.top, AppDesignTokens.Spacing.standard)
                Spacer()
            }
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
        .safeAreaInset(edge: .trailing) {
            Button {
                locationProvider.requestWhenInUseAndStart()
            } label: {
                Image(systemName: "location.fill")
                    .font(.headline)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(LiquidGlassButtonStyle())
            .accessibilityLabel("현재 위치 확인")
            .padding(.trailing, AppDesignTokens.Spacing.standard)
        }
        .task {
            try? feature.loadVisits()
            locationProvider.onStateChange = { feature.updateLocationState($0) }
        }
        .sheet(item: selectedPlaceBinding, onDismiss: {
            withAnimation(rewardAnimation) {
                rewardPresentation.detailSheetDidDismiss()
            }
        }) { place in
            PlaceDetailSheet(place: place) {
                do {
                    if try feature.recordVisit() {
                        onRewardAcquired(place.rewardEmojiID)
                        rewardPresentation.recordVisitSucceeded()
                    }
                } catch {
                    // The feature model keeps the sheet open and exposes no success state on save failure.
                }
            }
        }
    }

    private var map: some View {
        GeometryReader { geometry in
            let canvasRect = PohangDistrictLayout.canvasRect(in: geometry.size)

            ZStack(alignment: .topLeading) {
                PohangDistrictMapView(opacityForDistrict: feature.glassOpacity(for:))
                    .frame(width: canvasRect.width, height: canvasRect.height)
                    .position(
                        x: canvasRect.midX,
                        y: canvasRect.midY
                    )
                    .animation(
                        reduceMotion
                            ? .none
                            : .easeInOut(duration: AppDesignTokens.Animation.standardDuration),
                        value: feature.records.count
                    )

                ForEach(Array(zip(PohangPlaceCatalog.places, MapPlacePinFactory.makePins(from: PohangPlaceCatalog.places))), id: \.0.id) { place, pin in
                    Button {
                        feature.select(pin: pin)
                        rewardPresentation.select(place)
                    } label: {
                        PohangMapPinView()
                    }
                    .position(
                        x: canvasRect.minX + (canvasRect.width * place.normalizedPoint.x),
                        y: canvasRect.minY + (canvasRect.height * place.normalizedPoint.y)
                    )
                    .accessibilityLabel("\(place.name) 방문 핀")
                }
            }
        }
    }

    private var isEligible: Bool {
        if case .eligible = feature.proximity { true } else { false }
    }

    private var rewardAnimation: Animation {
        reduceMotion
            ? .easeInOut(duration: AppDesignTokens.Animation.quickDuration)
            : .spring(response: AppDesignTokens.Animation.standardDuration, dampingFraction: 0.78)
    }

    private var selectedPlaceBinding: Binding<PohangPlaceCatalog.PlaceDefinition?> {
        Binding(
            get: { rewardPresentation.selectedPlace },
            set: { rewardPresentation.updateSelectedPlace($0) }
        )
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
            case .locationUnavailable: "방문할 장소 핀을 선택해 주세요"
            }
        }
    }
}

private struct LiquidGlassButtonStyle: ButtonStyle {
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if #available(iOS 26.0, *) {
            configuration.label
                .foregroundStyle(Color.blue)
                .glassEffect()
                .scaleEffect(configuration.isPressed ? 0.92 : 1)
        } else {
            configuration.label
                .foregroundStyle(Color.blue)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1))
                .scaleEffect(configuration.isPressed ? 0.92 : 1)
        }
    }
}

@MainActor
@Observable
final class RewardAcquisitionPresentationModel {
    private(set) var selectedPlace: PohangPlaceCatalog.PlaceDefinition?
    private(set) var pendingRewardPlace: PohangPlaceCatalog.PlaceDefinition?
    private(set) var rewardPlace: PohangPlaceCatalog.PlaceDefinition?

    func select(_ place: PohangPlaceCatalog.PlaceDefinition) {
        selectedPlace = place
    }

    func updateSelectedPlace(_ place: PohangPlaceCatalog.PlaceDefinition?) {
        selectedPlace = place
    }

    func recordVisitSucceeded() {
        pendingRewardPlace = selectedPlace
        selectedPlace = nil
    }

    func detailSheetDidDismiss() {
        rewardPlace = pendingRewardPlace
        pendingRewardPlace = nil
    }

    func dismissReward() {
        rewardPlace = nil
    }
}

#Preview {
    PohangMapView()
}
