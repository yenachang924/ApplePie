import CoreGraphics

struct PohangMapTransform: Equatable {
    var scale: CGFloat = 1
    var offset: CGSize = .zero

    static func clampedScale(_ scale: CGFloat) -> CGFloat {
        min(max(scale, 1), 3)
    }

    static func clampedOffset(
        _ offset: CGSize,
        scale: CGFloat,
        viewport: CGSize
        ) -> CGSize {
        let clampedScale = Self.clampedScale(scale)
        guard clampedScale > 1 else { return .zero }

        let horizontalLimit = max(viewport.width, 0) * (clampedScale - 1) / 2
        let verticalLimit = max(viewport.height, 0) * (clampedScale - 1) / 2

        return CGSize(
            width: min(max(offset.width, -horizontalLimit), horizontalLimit),
            height: min(max(offset.height, -verticalLimit), verticalLimit)
        )
    }

    static func clampedOffset(
        _ offset: CGSize,
        scale: CGFloat,
        viewport: CGSize,
        contentSize: CGSize
    ) -> CGSize {
        let clampedScale = Self.clampedScale(scale)
        let horizontalLimit = max((contentSize.width * clampedScale - viewport.width) / 2, 0)
        let verticalLimit = max((contentSize.height * clampedScale - viewport.height) / 2, 0)
        return CGSize(
            width: min(max(offset.width, -horizontalLimit), horizontalLimit),
            height: min(max(offset.height, -verticalLimit), verticalLimit)
        )
    }

    static func clamped(
        scale: CGFloat,
        offset: CGSize,
        viewport: CGSize,
        contentSize: CGSize
    ) -> PohangMapTransform {
        let scale = clampedScale(scale)
        return PohangMapTransform(
            scale: scale,
            offset: clampedOffset(
                offset,
                scale: scale,
                viewport: viewport,
                contentSize: contentSize
            )
        )
    }

    static func interpolate(
        from source: PohangMapTransform,
        to target: PohangMapTransform,
        progress: CGFloat
    ) -> PohangMapTransform {
        let progress = min(max(progress, 0), 1)
        return PohangMapTransform(
            scale: source.scale + (target.scale - source.scale) * progress,
            offset: CGSize(
                width: source.offset.width + (target.offset.width - source.offset.width) * progress,
                height: source.offset.height + (target.offset.height - source.offset.height) * progress
            )
        )
    }
}
