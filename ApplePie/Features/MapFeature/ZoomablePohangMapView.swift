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

    @GestureState private var gestureDelta = MapGestureDelta()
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
            TimelineView(.animation(
                minimumInterval: 1 / 60,
                paused: interaction.pausesAnimationTimeline
            )) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let presentation = interaction.presentationTransform(at: time)
                let canvasSize = PohangGeographicContext.canvasSize(in: geometry.size)

                ZStack {
                    canvas(in: canvasSize)
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .scaleEffect(displayScale(from: presentation))
                .offset(displayOffset(from: presentation))
                .contentShape(Rectangle())
                .gesture(
                    mapGesture(in: geometry.size, presentation: presentation),
                    including: .gesture
                )
                .simultaneousGesture(
                    TapGesture(count: 2).onEnded {
                        focusAfterDoubleTap(in: geometry.size, at: time)
                    }
                )
                .onChange(of: timeline.date) { _, date in
                    interaction.completeAutomaticFocus(at: date.timeIntervalSinceReferenceDate)
                }
            }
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

    private func displayScale(from presentation: PohangMapTransform) -> CGFloat {
        PohangMapTransform.clampedScale(presentation.scale * gestureDelta.magnification)
    }

    private func displayOffset(from presentation: PohangMapTransform) -> CGSize {
        CGSize(
            width: presentation.offset.width + gestureDelta.translation.width,
            height: presentation.offset.height + gestureDelta.translation.height
        )
    }

    private func mapGesture(
        in viewport: CGSize,
        presentation: PohangMapTransform
    ) -> some Gesture {
        MagnificationGesture()
            .simultaneously(with: DragGesture())
            .onChanged { _ in
                beginGestureIfNeeded(presentation: presentation)
            }
            .updating($gestureDelta) { value, state, _ in
                state = MapGestureDelta(
                    magnification: value.first ?? 1,
                    translation: value.second?.translation ?? .zero
                )
            }
            .onEnded { value in
                finishGesture(
                    delta: MapGestureDelta(
                        magnification: value.first ?? 1,
                        translation: value.second?.translation ?? .zero
                    ),
                    viewport: viewport
                )
            }
    }

    private func finishGesture(delta: MapGestureDelta, viewport: CGSize) {
        guard gestureIsActive else { return }
        let update = {
            interaction.finishUserGesture(
                delta: delta,
                viewport: viewport
            )
            gestureIsActive = false
        }

        if reduceMotion {
            update()
        } else {
            withAnimation(.easeOut(duration: AppDesignTokens.Animation.quickDuration), update)
        }
    }

    private func focusAfterDoubleTap(in viewport: CGSize, at time: TimeInterval) {
        interaction.toggleFocus(viewport: viewport, at: time)
        onBrowseModeChange(interaction.browseMode)
    }

    private func beginGestureIfNeeded(presentation: PohangMapTransform) {
        guard gestureIsActive == false else { return }
        gestureIsActive = true
        interaction.beginUserGesture(presentationTransform: presentation)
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
