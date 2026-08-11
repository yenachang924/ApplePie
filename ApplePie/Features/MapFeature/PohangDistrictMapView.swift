import SwiftUI

struct PohangDistrictMapView: View {
    let opacityForDistrict: (String) -> Double

    init(opacityForDistrict: @escaping (String) -> Double = { _ in 0.10 }) {
        self.opacityForDistrict = opacityForDistrict
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                ForEach(PohangDistrictLayout.segments) { segment in
                    let resolvedFrame = PohangMapCanvas.frame(
                        forNormalizedContentFrame: segment.frame,
                        in: geometry.size
                    )

                    DistrictSegmentView(
                        segment: segment,
                        opacityForDistrict: opacityForDistrict
                    )
                    .frame(
                        width: resolvedFrame.width,
                        height: resolvedFrame.height
                    )
                    .position(
                        x: resolvedFrame.midX,
                        y: resolvedFrame.midY
                    )
                    .zIndex(segment.zIndex)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}

private struct DistrictSegmentView: View {
    let segment: PohangDistrictSegment
    let opacityForDistrict: (String) -> Double

    private var fillColor: Color {
        Color(profileHex: segment.fillHex) ?? Color.cyan
    }

    var body: some View {
        Image(segment.assetName)
            .renderingMode(.template)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .foregroundStyle(fillColor.opacity(segment.resolvedOpacity(opacityForDistrict)))
    }
}

#Preview {
    ZStack {
        Color(red: 0.92, green: 0.95, blue: 0.99)
        PohangDistrictMapView()
    }
}
