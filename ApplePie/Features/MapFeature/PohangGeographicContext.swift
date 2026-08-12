import CoreGraphics

enum PohangGeographicContext {
    /// A portrait canvas wide enough to reveal the southeast Korean coast
    /// around the existing Pohang artwork while it is panned.
    static let canvasAspectRatio: CGFloat = 0.72

    /// Normalized placement of the existing 865 × 730 Pohang composition.
    /// The ratio is chosen so the local map keeps its exact source aspect.
    static let pohangRect = CGRect(x: 0.26, y: 0.12, width: 0.48, height: 0.2916)

    static func canvasSize(in viewport: CGSize) -> CGSize {
        guard viewport.width > 0, viewport.height > 0 else { return .zero }
        let widthFromHeight = viewport.height * canvasAspectRatio
        if widthFromHeight >= viewport.width {
            return CGSize(width: widthFromHeight, height: viewport.height)
        }
        return CGSize(width: viewport.width, height: viewport.width / canvasAspectRatio)
    }

    static func pohangFrame(in canvasSize: CGSize) -> CGRect {
        CGRect(
            x: canvasSize.width * pohangRect.minX,
            y: canvasSize.height * pohangRect.minY,
            width: canvasSize.width * pohangRect.width,
            height: canvasSize.height * pohangRect.height
        )
    }

    static func targetTransform(
        for mode: MapBrowseMode,
        viewport: CGSize
    ) -> PohangMapTransform {
        let scale: CGFloat
        switch mode {
        case .mapFocused:
            scale = 1.5
        case .compact:
            scale = 1.08
        case .expanded:
            scale = 1
        }

        let canvasSize = canvasSize(in: viewport)
        let pohangCenter = pohangFrame(in: canvasSize).center
        let canvasCenter = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        let visibleCenter = CGPoint(
            x: viewport.width / 2,
            y: visibleHeight(for: mode, viewport: viewport) / 2
        )
        let proposedOffset = CGSize(
            width: visibleCenter.x - viewport.width / 2 - (pohangCenter.x - canvasCenter.x) * scale,
            height: visibleCenter.y - viewport.height / 2 - (pohangCenter.y - canvasCenter.y) * scale
        )

        return PohangMapTransform(
            scale: scale,
            offset: PohangMapTransform.clampedOffset(
                proposedOffset,
                scale: scale,
                viewport: viewport,
                contentSize: canvasSize
            )
        )
    }

    static func visibleRect(for mode: MapBrowseMode, viewport: CGSize) -> CGRect {
        CGRect(
            x: 28,
            y: 28,
            width: max(viewport.width - 56, 0),
            height: max(visibleHeight(for: mode, viewport: viewport) - 56, 0)
        )
    }

    static func placeDetailVisibleRect(in viewport: CGSize) -> CGRect {
        let visibleHeight = viewport.height * 0.6
        let pinClearance: CGFloat = 52
        return CGRect(
            x: 28 + pinClearance,
            y: 28,
            width: max(viewport.width - 56 - (pinClearance * 2), 0),
            height: max(visibleHeight - 56, 0)
        )
    }

    static func contextPoint(
        forPohangNormalizedPoint point: CGPoint,
        in canvasSize: CGSize
    ) -> CGPoint {
        let frame = pohangFrame(in: canvasSize)
        let localPoint = PohangMapCanvas.point(
            forNormalizedContentPoint: point,
            in: frame.size
        )
        return CGPoint(x: frame.minX + localPoint.x, y: frame.minY + localPoint.y)
    }

    private static func visibleHeight(for mode: MapBrowseMode, viewport: CGSize) -> CGFloat {
        let occludedHeight: CGFloat
        switch mode {
        case .mapFocused:
            occludedHeight = ProfileSheetPresentation.mapFocusedHeight
        case .compact:
            occludedHeight = ProfileSheetPresentation.compactHeight
        case .expanded:
            occludedHeight = ProfileSheetPresentation.expandedHeight
        }
        return max(viewport.height - occludedHeight, 0)
    }
}

extension CGRect {
    var center: CGPoint {
        CGPoint(x: midX, y: midY)
    }
}
