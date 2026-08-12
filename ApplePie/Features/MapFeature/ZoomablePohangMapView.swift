import SwiftUI

struct ZoomablePohangMapView: View {
    static let stableBaseAssetName = "pohang-map-complete"

    static func pinPosition(for normalizedPoint: CGPoint, in canvasSize: CGSize) -> CGPoint {
        PohangMapCanvas.point(
            forNormalizedContentPoint: normalizedPoint,
            in: canvasSize
        )
    }

    static func pin(for place: PohangPlaceCatalog.PlaceDefinition) -> MapPin {
        let pins = MapPlacePinFactory.makePins(from: [place])
        precondition(pins.count == 1, "Every selectable place must produce one map pin.")
        return pins[0]
    }

    private let interaction: MapInteractionModel
    private let opacityForDistrict: (String) -> Double
    private let visitCountForDistrict: (String) -> Int
    private let places: [PohangPlaceCatalog.PlaceDefinition]
    private let selectedPlaceID: UUID?
    private let onMapInteraction: () -> Void
    private let onBrowseModeChange: (MapBrowseMode) -> Void
    private let onPlaceSelected: (PohangPlaceCatalog.PlaceDefinition) -> Void

    init(
        interaction: MapInteractionModel,
        opacityForDistrict: @escaping (String) -> Double,
        visitCountForDistrict: @escaping (String) -> Int = { _ in 0 },
        places: [PohangPlaceCatalog.PlaceDefinition] = PohangPlaceCatalog.places,
        selectedPlaceID: UUID? = nil,
        onMapInteraction: @escaping () -> Void = {},
        onBrowseModeChange: @escaping (MapBrowseMode) -> Void = { _ in },
        onPlaceSelected: @escaping (PohangPlaceCatalog.PlaceDefinition) -> Void
    ) {
        self.interaction = interaction
        self.opacityForDistrict = opacityForDistrict
        self.visitCountForDistrict = visitCountForDistrict
        self.places = places
        self.selectedPlaceID = selectedPlaceID
        self.onMapInteraction = onMapInteraction
        self.onBrowseModeChange = onBrowseModeChange
        self.onPlaceSelected = onPlaceSelected
    }

    var body: some View {
        GeometryReader { geometry in
            let canvasSize = PohangGeographicContext.canvasSize(in: geometry.size)
            ZStack {
                canvas(in: canvasSize)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .scaleEffect(interaction.transform.scale)
            .offset(interaction.transform.offset)
        }
        .clipped()
    }

    private func canvas(in size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            pohangCanvas(in: PohangGeographicContext.pohangFrame(in: size).size)
                .frame(
                    width: PohangGeographicContext.pohangFrame(in: size).width,
                    height: PohangGeographicContext.pohangFrame(in: size).height
                )
                .position(PohangGeographicContext.pohangFrame(in: size).center)
        }
        .frame(width: size.width, height: size.height)
    }

    private func pohangCanvas(in size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            Image(Self.stableBaseAssetName)
                .resizable()
                .scaledToFit()
                .frame(width: size.width, height: size.height)

            PohangDistrictMapView(opacityForDistrict: opacityForDistrict)
                .frame(width: size.width, height: size.height)

            PohangUnifiedGlassOverlay()
                .frame(width: size.width, height: size.height)
                .allowsHitTesting(false)

            ForEach(places) { place in
                Button {
                    onPlaceSelected(place)
                } label: {
                    PohangMapPinView(
                        isSelected: selectedPlaceID == place.id,
                        visitCount: visitCountForDistrict(place.districtID)
                    )
                }
                .buttonStyle(PressFeedbackButtonStyle())
                .position(Self.pinPosition(for: place.normalizedPoint, in: size))
                .accessibilityLabel("\(place.name) 방문 핀")
            }
        }
        .frame(width: size.width, height: size.height)
    }

}

enum PohangMapPresentation {
    static let allowsUserGestures = false
    static let rendersExternalContext = false
    static let keepsTransformOnPinSelection = true
}

#Preview {
    @Previewable @State var interaction = MapInteractionModel()

    ZoomablePohangMapView(
        interaction: interaction,
        opacityForDistrict: { _ in 0.2 },
        onPlaceSelected: { _ in }
    )
    .frame(width: 360, height: 308)
}
