import CoreGraphics
import Foundation
import Observation

@MainActor
@Observable
final class MapInteractionModel {
    static let automaticFocusDuration: TimeInterval = 0.5

    private struct AutomaticFocus {
        let mode: MapBrowseMode
        let source: PohangMapTransform
        let target: PohangMapTransform
        let startTime: TimeInterval
    }

    private(set) var transform: PohangMapTransform
    private(set) var browseMode: MapBrowseMode
    private(set) var pendingFocus: MapBrowseMode?
    private var automaticFocus: AutomaticFocus?
    private var activeGestureToken: Int?
    private var nextGestureToken = 0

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

    @discardableResult
    func beginUserGesture(presentationTransform: PohangMapTransform) -> Int {
        automaticFocus = nil
        pendingFocus = nil
        transform = presentationTransform
        browseMode = .mapFocused

        if let activeGestureToken { return activeGestureToken }
        nextGestureToken += 1
        activeGestureToken = nextGestureToken
        return nextGestureToken
    }

    func focus(
        mode: MapBrowseMode,
        viewport: CGSize,
        at startTime: TimeInterval = Date.timeIntervalSinceReferenceDate
    ) {
        let target = PohangGeographicContext.targetTransform(for: mode, viewport: viewport)
        pendingFocus = mode
        browseMode = mode
        automaticFocus = AutomaticFocus(
            mode: mode,
            source: presentationTransform(at: startTime),
            target: target,
            startTime: startTime
        )
    }

    func presentationTransform(at time: TimeInterval) -> PohangMapTransform {
        guard let focus = automaticFocus else { return transform }
        let elapsed = max(time - focus.startTime, 0)
        let progress = min(elapsed / Self.automaticFocusDuration, 1)
        let eased = progress * progress * (3 - 2 * progress)
        return PohangMapTransform.interpolate(
            from: focus.source,
            to: focus.target,
            progress: eased
        )
    }

    @discardableResult
    func completeAutomaticFocus(at time: TimeInterval) -> Bool {
        guard
            let focus = automaticFocus,
            time - focus.startTime >= Self.automaticFocusDuration
        else { return false }
        transform = focus.target
        automaticFocus = nil
        pendingFocus = nil
        return true
    }

    func toggleFocus(
        viewport: CGSize,
        at startTime: TimeInterval = Date.timeIntervalSinceReferenceDate
    ) {
        let mode: MapBrowseMode = browseMode == .mapFocused ? .compact : .mapFocused
        focus(mode: mode, viewport: viewport, at: startTime)
    }

    func focus(
        place: PohangPlaceCatalog.PlaceDefinition,
        viewport: CGSize
    ) {
        automaticFocus = nil
        pendingFocus = nil
        let screenPoint = screenPoint(for: place, viewport: viewport)
        let visibleRect = PohangGeographicContext.placeDetailVisibleRect(in: viewport)
        let adjustment = CGSize(
            width: minimumAdjustment(for: screenPoint.x, minimum: visibleRect.minX, maximum: visibleRect.maxX),
            height: minimumAdjustment(for: screenPoint.y, minimum: visibleRect.minY, maximum: visibleRect.maxY)
        )
        transform.offset = PohangMapTransform.clampedOffset(
            CGSize(
                width: transform.offset.width + adjustment.width,
                height: transform.offset.height + adjustment.height
            ),
            scale: transform.scale,
            viewport: viewport,
            contentSize: PohangGeographicContext.canvasSize(in: viewport)
        )
    }

    func screenPoint(
        for place: PohangPlaceCatalog.PlaceDefinition,
        viewport: CGSize
    ) -> CGPoint {
        let canvasSize = PohangGeographicContext.canvasSize(in: viewport)
        let contextPoint = PohangGeographicContext.contextPoint(
            forPohangNormalizedPoint: place.normalizedPoint,
            in: canvasSize
        )
        let canvasCenter = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        return CGPoint(
            x: viewport.width / 2 + (contextPoint.x - canvasCenter.x) * transform.scale + transform.offset.width,
            y: viewport.height / 2 + (contextPoint.y - canvasCenter.y) * transform.scale + transform.offset.height
        )
    }

    @discardableResult
    func finishUserGesture(
        token: Int,
        scale: CGFloat,
        offset: CGSize,
        viewport: CGSize
    ) -> Bool {
        guard activeGestureToken == token else { return false }
        activeGestureToken = nil
        transform = PohangMapTransform.clamped(
            scale: scale,
            offset: offset,
            viewport: viewport,
            contentSize: PohangGeographicContext.canvasSize(in: viewport)
        )
        return true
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
