import SwiftUI

struct PohangDistrictMapView: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                ForEach(PohangDistrictLayout.segments) { segment in
                    DistrictSegmentView(segment: segment)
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
                .foregroundStyle(.white)
                .scaleEffect(PohangDistrictLayout.whiteGapScale)

            Image(segment.assetName)
                .resizable()
                .renderingMode(.template)
                .foregroundStyle(fillColor)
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
