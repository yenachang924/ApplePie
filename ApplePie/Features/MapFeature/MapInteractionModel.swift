import CoreGraphics
import Observation

@MainActor
@Observable
final class MapInteractionModel {
    private(set) var transform: PohangMapTransform
    private(set) var browseMode: MapBrowseMode
    private(set) var pendingFocus: MapBrowseMode?

    init(
        transform: PohangMapTransform = PohangMapTransform(),
        browseMode: MapBrowseMode = .compact
    ) {
        self.transform = transform
        self.browseMode = browseMode
    }

    func queueAutomaticFocus(_ mode: MapBrowseMode) {
        pendingFocus = mode
    }

    func beginUserGesture() {
        pendingFocus = nil
        browseMode = .mapFocused
    }

    func focus(mode: MapBrowseMode, viewport: CGSize) {
        queueAutomaticFocus(mode)
        browseMode = mode
        transform = PohangGeographicContext.targetTransform(for: mode, viewport: viewport)
        pendingFocus = nil
    }

    func toggleFocus(viewport: CGSize) {
        let mode: MapBrowseMode = browseMode == .mapFocused ? .compact : .mapFocused
        focus(mode: mode, viewport: viewport)
    }

    func focus(
        place: PohangPlaceCatalog.PlaceDefinition,
        viewport: CGSize
    ) {
        pendingFocus = nil
        browseMode = .compact
        let canvasSize = PohangGeographicContext.canvasSize(in: viewport)
        let contextPoint = PohangGeographicContext.contextPoint(
            forPohangNormalizedPoint: place.normalizedPoint,
            in: canvasSize
        )
        let canvasCenter = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        let screenPoint = CGPoint(
            x: viewport.width / 2 + (contextPoint.x - canvasCenter.x) * transform.scale + transform.offset.width,
            y: viewport.height / 2 + (contextPoint.y - canvasCenter.y) * transform.scale + transform.offset.height
        )
        let visibleRect = PohangGeographicContext.visibleRect(for: browseMode, viewport: viewport)
        let adjustment = CGSize(
            width: minimumAdjustment(for: screenPoint.x, minimum: visibleRect.minX, maximum: visibleRect.maxX),
            height: minimumAdjustment(for: screenPoint.y, minimum: visibleRect.minY, maximum: visibleRect.maxY)
        )
        let proposedOffset = CGSize(
            width: transform.offset.width + adjustment.width,
            height: transform.offset.height + adjustment.height
        )
        transform.offset = PohangMapTransform.clampedOffset(
            proposedOffset,
            scale: transform.scale,
            viewport: viewport,
            contentSize: canvasSize
        )
    }

    func finishUserGesture(
        scale: CGFloat,
        offset: CGSize,
        viewport: CGSize
    ) {
        transform = PohangMapTransform.clamped(
            scale: scale,
            offset: offset,
            viewport: viewport,
            contentSize: PohangGeographicContext.canvasSize(in: viewport)
        )
    }

    private func minimumAdjustment(
        for value: CGFloat,
        minimum: CGFloat,
        maximum: CGFloat
    ) -> CGFloat {
        if value < minimum { return minimum - value }
        if value > maximum { return maximum - value }
        return 0
    }
}
