import SwiftUI

struct PohangMapView: View {
    @State private var feature: MapFeatureModel
    @State private var locationProvider = LiveLocationProvider()
    @State private var selectedPlace: PohangPlaceCatalog.PlaceDefinition?
    @State private var rewardPlace: PohangPlaceCatalog.PlaceDefinition?

    init(repository: any MapVisitRepository = InMemoryVisitRepository()) {
        _feature = State(initialValue: MapFeatureModel(repository: repository))
    }

    var body: some View {
        ZStack {
            map

            VStack {
                LocationStatusCapsule(text: locationStatusText, isEligible: isEligible)
                    .padding(.top, AppDesignTokens.Spacing.standard)
                Spacer()
            }
            .padding(.horizontal, AppDesignTokens.Spacing.standard)

            if let rewardPlace {
                RewardAcquisitionOverlay(place: rewardPlace) {
                    self.rewardPlace = nil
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
        .sheet(item: $selectedPlace) { place in
            PlaceDetailSheet(place: place) {
                do {
                    if try feature.recordVisit() {
                        rewardPlace = place
                    }
                } catch {
                    // The feature model keeps the sheet open and exposes no success state on save failure.
                }
            }
        }
    }

    private var map: some View {
        GeometryReader { geometry in
            ZStack {
                Image("pohang-local-map")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()

                ForEach(Array(zip(PohangPlaceCatalog.places, MapPlacePinFactory.makePins(from: PohangPlaceCatalog.places))), id: \.0.id) { place, pin in
                    Button {
                        feature.select(pin: pin)
                        selectedPlace = place
                    } label: {
                        PohangMapPinView()
                    }
                    .position(
                        x: geometry.size.width * place.normalizedPoint.x,
                        y: geometry.size.height * place.normalizedPoint.y
                    )
                    .accessibilityLabel("\(place.name) 방문 핀")
                }
            }
        }
    }

    private var isEligible: Bool {
        if case .eligible = feature.proximity { true } else { false }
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
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color.blue)
            .background(.ultraThinMaterial, in: Circle())
            .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
    }
}

#Preview {
    PohangMapView()
}
