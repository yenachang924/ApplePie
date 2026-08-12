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

    @GestureState private var gestureScale: CGFloat = 1
    @GestureState private var dragTranslation: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let interaction: MapInteractionModel
    private let opacityForDistrict: (String) -> Double
    private let visitCountForDistrict: (String) -> Int
    private let places: [PohangPlaceCatalog.PlaceDefinition]
    private let selectedPlaceID: UUID?
    private let onMapInteraction: () -> Void
    private let onBrowseModeChange: (MapBrowseMode) -> Void
    private let onPlaceSelected: (PohangPlaceCatalog.PlaceDefinition) -> Void

    @State private var gestureIsActive = false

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
            .scaleEffect(displayScale)
            .offset(displayOffset)
            .contentShape(Rectangle())
            .simultaneousGesture(magnificationGesture(in: geometry.size), including: .gesture)
            .gesture(dragGesture(in: geometry.size), including: .gesture)
            .simultaneousGesture(
                TapGesture(count: 2).onEnded {
                    focusAfterDoubleTap(in: geometry.size)
                }
            )
        }
        .clipped()
    }

    private func canvas(in size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            PohangContextBackdrop()
                .frame(width: size.width, height: size.height)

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

    private var displayScale: CGFloat {
        PohangMapTransform.clampedScale(interaction.transform.scale * gestureScale)
    }

    private var displayOffset: CGSize {
        CGSize(
            width: interaction.transform.offset.width + dragTranslation.width,
            height: interaction.transform.offset.height + dragTranslation.height
        )
    }

    private func magnificationGesture(in viewport: CGSize) -> some Gesture {
        MagnificationGesture()
            .onChanged { _ in
                beginGestureIfNeeded()
            }
            .updating($gestureScale) { value, state, _ in
                state = value
            }
            .onEnded { value in
                let scale = interaction.transform.scale * value
                correctBounds(scale: scale, offset: interaction.transform.offset, viewport: viewport)
                gestureIsActive = false
            }
    }

    private func dragGesture(in viewport: CGSize) -> some Gesture {
        DragGesture()
            .onChanged { _ in
                beginGestureIfNeeded()
            }
            .updating($dragTranslation) { value, state, _ in
                state = value.translation
            }
            .onEnded { value in
                let offset = PohangMapTransform.clampedOffset(
                    CGSize(
                        width: interaction.transform.offset.width + value.translation.width,
                        height: interaction.transform.offset.height + value.translation.height
                    ),
                    scale: interaction.transform.scale,
                    viewport: viewport,
                    contentSize: PohangGeographicContext.canvasSize(in: viewport)
                )
                correctBounds(scale: interaction.transform.scale, offset: offset, viewport: viewport)
                gestureIsActive = false
            }
    }

    private func correctBounds(scale: CGFloat, offset: CGSize, viewport: CGSize) {
        let update = {
            interaction.finishUserGesture(
                scale: scale,
                offset: offset,
                viewport: viewport
            )
        }

        if reduceMotion {
            update()
        } else {
            withAnimation(.easeOut(duration: AppDesignTokens.Animation.quickDuration), update)
        }
    }

    private func focusAfterDoubleTap(in viewport: CGSize) {
        let update = {
            interaction.toggleFocus(viewport: viewport)
        }
        if reduceMotion {
            update()
        } else {
            withAnimation(.spring(duration: 0.5, bounce: 0.18), update)
        }
        onBrowseModeChange(interaction.browseMode)
    }

    private func beginGestureIfNeeded() {
        guard gestureIsActive == false else { return }
        gestureIsActive = true
        interaction.beginUserGesture()
        onMapInteraction()
    }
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
