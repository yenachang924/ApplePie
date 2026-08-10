import SwiftUI

struct PohangMapView: View {
    @State private var feature: MapFeatureModel
    @State private var locationProvider = LiveLocationProvider()
    @State private var selectedPlace: MapPin?

    init(repository: any MapVisitRepository = InMemoryVisitRepository()) {
        _feature = State(initialValue: MapFeatureModel(repository: repository))
    }

    var body: some View {
        VStack(spacing: 16) {
            map
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 24))

            status

            Button("현재 위치로 방문 기록") {
                try? feature.recordVisit()
            }
            .buttonStyle(.borderedProminent)
            .disabled(!isEligible)
        }
        .padding()
        .task {
            try? feature.loadVisits()
            locationProvider.onStateChange = { feature.updateLocationState($0) }
            locationProvider.requestWhenInUseAndStart()
        }
        .sheet(item: $selectedPlace) { pin in
            PlaceDetailPlaceholderView(pin: pin)
        }
    }

    private var map: some View {
        GeometryReader { geometry in
            ZStack {
                Image("pohang-local-map")
                    .resizable()
                    .scaledToFill()

                ForEach(PohangDistrict.allCases) { district in
                    PohangDistrictShape(district: district)
                        .fill(.blue.opacity(feature.glassOpacity(for: district.id)))
                        .overlay(PohangDistrictShape(district: district).stroke(.white.opacity(0.75), lineWidth: 1))
                        .contentShape(PohangDistrictShape(district: district))
                        .onTapGesture { select(district.pin) }
                }

                ForEach(PohangDistrict.allCases) { district in
                    let point = pinPosition(for: district, in: geometry.size)
                    Button {
                        select(district.pin)
                    } label: {
                        Image(systemName: "mappin.circle.fill")
                            .font(.title)
                            .foregroundStyle(.red, .white)
                            .accessibilityLabel("\(district.displayName) 방문 핀")
                    }
                    .position(point)
                }
            }
        }
    }

    @ViewBuilder
    private var status: some View {
        switch locationStatusText {
        case let text:
            Text(text)
                .font(.footnote)
                .foregroundStyle(isEligible ? .green : .secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }

        if let visitMessage = feature.visitMessage {
            Text(visitMessage)
                .font(.footnote)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var isEligible: Bool {
        if case .eligible = feature.proximity { true } else { false }
    }

    private var locationStatusText: String {
        switch feature.locationState {
        case .idle, .requestingPermission:
            "방문 기록을 위해 위치 권한을 요청하고 있어요."
        case .denied:
            "위치 권한이 거부되었어요. 설정에서 '앱 사용 중' 위치 권한을 허용해 주세요."
        case .unavailable, .failed:
            "현재 위치를 가져올 수 없어요. 잠시 후 다시 시도해 주세요."
        case .authorized:
            switch feature.proximity {
            case let .eligible(distanceMeters): "핀까지 \(distanceMeters)m — 방문을 기록할 수 있어요."
            case let .outsideRadius(distanceMeters): "핀까지 \(distanceMeters)m — 100m 안으로 이동해 주세요."
            case .locationUnavailable: "방문할 핀을 선택해 주세요."
            }
        }
    }

    private func pinPosition(for district: PohangDistrict, in size: CGSize) -> CGPoint {
        switch district {
        case .buk: CGPoint(x: size.width * 0.52, y: size.height * 0.30)
        case .nam: CGPoint(x: size.width * 0.52, y: size.height * 0.68)
        }
    }

    private func select(_ pin: MapPin) {
        feature.select(pin: pin)
        selectedPlace = pin
    }
}

private struct PlaceDetailPlaceholderView: View {
    let pin: MapPin

    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "\(pin.districtName) 장소 상세",
                systemImage: "mappin.and.ellipse",
                description: Text("이 핀에 연결된 장소 상세 정보가 여기에 표시됩니다.")
            )
            .navigationTitle("장소 상세")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    PohangMapView()
}
