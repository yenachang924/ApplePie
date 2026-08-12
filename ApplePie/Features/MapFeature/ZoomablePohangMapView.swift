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

    @Binding private var transform: PohangMapTransform
    @GestureState private var gestureScale: CGFloat = 1
    @GestureState private var dragTranslation: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let opacityForDistrict: (String) -> Double
    private let visitCountForDistrict: (String) -> Int
    private let places: [PohangPlaceCatalog.PlaceDefinition]
    private let selectedPlaceID: UUID?
    private let onMapInteraction: () -> Void
    private let onPlaceSelected: (PohangPlaceCatalog.PlaceDefinition) -> Void

    init(
        transform: Binding<PohangMapTransform>,
        opacityForDistrict: @escaping (String) -> Double,
        visitCountForDistrict: @escaping (String) -> Int = { _ in 0 },
        places: [PohangPlaceCatalog.PlaceDefinition] = PohangPlaceCatalog.places,
        selectedPlaceID: UUID? = nil,
        onMapInteraction: @escaping () -> Void = {},
        onPlaceSelected: @escaping (PohangPlaceCatalog.PlaceDefinition) -> Void
    ) {
        _transform = transform
        self.opacityForDistrict = opacityForDistrict
        self.visitCountForDistrict = visitCountForDistrict
        self.places = places
        self.selectedPlaceID = selectedPlaceID
        self.onMapInteraction = onMapInteraction
        self.onPlaceSelected = onPlaceSelected
    }

    var body: some View {
        GeometryReader { geometry in
            let canvasSize = PohangMapCanvas.fittedSize(in: geometry.size)

            ZStack {
                canvas(in: canvasSize)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .scaleEffect(displayScale)
            .offset(displayOffset)
            .contentShape(Rectangle())
            .simultaneousGesture(magnificationGesture(in: geometry.size), including: .gesture)
            .gesture(dragGesture(in: geometry.size), including: .gesture)
        }
        .clipped()
    }

    private func canvas(in size: CGSize) -> some View {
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
        PohangMapTransform.clampedScale(transform.scale * gestureScale)
    }

    private var displayOffset: CGSize {
        CGSize(
            width: transform.offset.width + dragTranslation.width,
            height: transform.offset.height + dragTranslation.height
        )
    }

    private func magnificationGesture(in viewport: CGSize) -> some Gesture {
        MagnificationGesture()
            .onChanged { _ in
                onMapInteraction()
            }
            .updating($gestureScale) { value, state, _ in
                state = value
            }
            .onEnded { value in
                let scale = PohangMapTransform.clampedScale(transform.scale * value)
                let offset = PohangMapTransform.clampedOffset(
                    transform.offset,
                    scale: scale,
                    viewport: viewport,
                    contentSize: PohangMapCanvas.fittedSize(in: viewport)
                )
                correctBounds(scale: scale, offset: offset)
            }
    }

    private func dragGesture(in viewport: CGSize) -> some Gesture {
        DragGesture()
            .onChanged { _ in
                onMapInteraction()
            }
            .updating($dragTranslation) { value, state, _ in
                state = value.translation
            }
            .onEnded { value in
                let offset = PohangMapTransform.clampedOffset(
                    CGSize(
                        width: transform.offset.width + value.translation.width,
                        height: transform.offset.height + value.translation.height
                    ),
                    scale: transform.scale,
                    viewport: viewport,
                    contentSize: PohangMapCanvas.fittedSize(in: viewport)
                )
                correctBounds(scale: transform.scale, offset: offset)
            }
    }

    private func correctBounds(scale: CGFloat, offset: CGSize) {
        let update = {
            transform = PohangMapTransform(scale: scale, offset: offset)
        }

        if reduceMotion {
            update()
        } else {
            withAnimation(.easeOut(duration: AppDesignTokens.Animation.quickDuration), update)
        }
    }
}

#Preview {
    @Previewable @State var transform = PohangMapTransform()

    ZoomablePohangMapView(
        transform: $transform,
        opacityForDistrict: { _ in 0.2 },
        onPlaceSelected: { _ in }
    )
    .frame(width: 360, height: 308)
}
