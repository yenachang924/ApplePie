import SwiftUI

struct PohangDistrictMapView: View {
    let opacityForDistrict: (String) -> Double

    init(opacityForDistrict: @escaping (String) -> Double = { _ in 0.10 }) {
        self.opacityForDistrict = opacityForDistrict
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                RoundedRectangle(
                    cornerRadius: PohangDistrictLayout.backgroundCornerRadius,
                    style: .continuous
                )
                .fill(Color(profileHex: PohangDistrictLayout.backgroundHex) ?? Color.cyan.opacity(0.2))

                ForEach(PohangDistrictLayout.segments) { segment in
                    DistrictSegmentView(
                        segment: segment,
                        opacityForDistrict: opacityForDistrict
                    )
                    .frame(
                        width: geometry.size.width * segment.frame.width,
                        height: geometry.size.height * segment.frame.height
                    )
                    .position(
                        x: geometry.size.width * (segment.frame.minX + (segment.frame.width / 2)),
                        y: geometry.size.height * (segment.frame.minY + (segment.frame.height / 2))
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

    private var shadowColor: Color {
        Color.black.opacity(PohangDistrictLayout.shadowOpacity)
    }

    var body: some View {
        ZStack {
            Image(segment.assetName)
                .resizable()
                .renderingMode(.template)
                .aspectRatio(contentMode: .fit)
                .foregroundStyle(.white)
                .scaleEffect(PohangDistrictLayout.whiteGapScale)

            Image(segment.assetName)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .renderingMode(.template)
                .foregroundStyle(fillColor.opacity(PohangDistrictLayout.baseFillOpacity))

            Image(segment.assetName)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .renderingMode(.template)
                .foregroundStyle(fillColor.opacity(segment.resolvedOpacity(opacityForDistrict)))
        }
        .shadow(color: shadowColor, radius: PohangDistrictLayout.shadowBlur, y: 3)
    }
}

#Preview {
    ZStack {
        Color(red: 0.92, green: 0.95, blue: 0.99)
        PohangDistrictMapView()
    }
}
