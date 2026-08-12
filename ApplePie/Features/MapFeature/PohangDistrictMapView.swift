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

struct PohangUnifiedGlassPresentation: Equatable, Sendable {
    static let standard = Self(highlightOpacity: 0.34, textureOpacity: 0.16)

    let highlightOpacity: Double
    let textureOpacity: Double

    var overlayLayerCount: Int { 1 }
    var usesSystemGlassEffect: Bool { true }
    var masksGlassToPohangSilhouette: Bool { true }
}

struct PohangUnifiedGlassOverlay: View {
    let presentation: PohangUnifiedGlassPresentation

    init(presentation: PohangUnifiedGlassPresentation = .standard) {
        self.presentation = presentation
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.white.opacity(presentation.highlightOpacity), .clear, .white.opacity(0.10)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            LinearGradient(
                colors: [.clear, Color.cyan.opacity(presentation.textureOpacity), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .blendMode(.screen)
        }
        .glassEffect(in: Rectangle())
        .mask {
            Image(ZoomablePohangMapView.stableBaseAssetName)
                .resizable()
                .scaledToFit()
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
