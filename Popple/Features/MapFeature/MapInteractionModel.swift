import CoreGraphics
import Foundation
import Observation

struct MapGestureDelta: Equatable {
    var magnification: CGFloat = 1
    var translation: CGSize = .zero
}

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
    private var hasInitializedTransform = false

    var pausesAnimationTimeline: Bool {
        pendingFocus == nil
    }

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

    func initializeTransform(mode: MapBrowseMode, viewport: CGSize) {
        guard hasInitializedTransform == false else { return }
        hasInitializedTransform = true
        browseMode = mode
        transform = PohangGeographicContext.targetTransform(for: mode, viewport: viewport)
        automaticFocus = nil
        pendingFocus = nil
    }

    func beginUserGesture(presentationTransform: PohangMapTransform) {
        automaticFocus = nil
        pendingFocus = nil
        transform = presentationTransform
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

    @discardableResult
    func focus(
        mode: MapBrowseMode,
        viewport: CGSize,
        experiencePhase: AppExperiencePhase,
        at startTime: TimeInterval = Date.timeIntervalSinceReferenceDate
    ) -> Bool {
        guard case .browsingMap = experiencePhase else { return false }
        focus(mode: mode, viewport: viewport, at: startTime)
        return true
    }

    func presentationTransform(at time: TimeInterval) -> PohangMapTransform {
        guard let focus = automaticFocus else { return transform }
        let progress = MapFocusSpring.progress(
            elapsed: time - focus.startTime,
            duration: Self.automaticFocusDuration
        )
        return PohangMapTransform.interpolate(
            from: focus.source,
            to: focus.target,
            progress: progress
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
        viewport: CGSize,
        at time: TimeInterval = Date.timeIntervalSinceReferenceDate
    ) {
        transform = presentationTransform(at: time)
        automaticFocus = nil
        pendingFocus = nil
        browseMode = .compact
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

    func finishUserGesture(
        delta: MapGestureDelta,
        viewport: CGSize
    ) {
        transform = PohangMapTransform.clamped(
            scale: transform.scale * delta.magnification,
            offset: CGSize(
                width: transform.offset.width + delta.translation.width,
                height: transform.offset.height + delta.translation.height
            ),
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

enum MapFocusSpring {
    static func progress(elapsed: TimeInterval, duration: TimeInterval) -> CGFloat {
        guard duration > 0 else { return 1 }
        let time = max(elapsed / duration, 0)
        guard time < 1 else { return 1 }

        // Underdamped spring response with zero initial velocity. The decay
        // settles the bounce within the specified 0.5-second focus duration.
        let decay = 8.0
        let frequency = 12.0
        let response = 1 - exp(-decay * time) * (
            cos(frequency * time) + (decay / frequency) * sin(frequency * time)
        )
        return CGFloat(response)
    }
}
