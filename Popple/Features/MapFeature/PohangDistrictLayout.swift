import CoreGraphics
import Foundation

enum PohangMapCanvas {
    /// Pixel dimensions of `pohang-map-complete.png`, the shared geometry for
    /// the base image, district masks, and normalized pin positions.
    static let pixelSize = CGSize(width: 865, height: 730)
    static let contentPixelSize = CGSize(width: 800, height: 685)
    // The exported Keynote PNG has a 34×15 px transparent border on the
    // left/top; masks and pins must use the measured alpha bounds, not a
    // mathematically centered approximation.
    static let contentPixelOrigin = CGPoint(x: 34, y: 15)
    static let aspectRatio = pixelSize.width / pixelSize.height

    static func contentRect(in canvasSize: CGSize) -> CGRect {
        return CGRect(
            x: canvasSize.width * (contentPixelOrigin.x / pixelSize.width),
            y: canvasSize.height * (contentPixelOrigin.y / pixelSize.height),
            width: canvasSize.width * (contentPixelSize.width / pixelSize.width),
            height: canvasSize.height * (contentPixelSize.height / pixelSize.height)
        )
    }

    static func point(forNormalizedContentPoint point: CGPoint, in canvasSize: CGSize) -> CGPoint {
        let contentRect = contentRect(in: canvasSize)
        return CGPoint(
            x: contentRect.minX + (point.x * contentRect.width),
            y: contentRect.minY + (point.y * contentRect.height)
        )
    }

    static func frame(
        forNormalizedContentFrame frame: CGRect,
        in canvasSize: CGSize
    ) -> CGRect {
        let contentRect = contentRect(in: canvasSize)
        return CGRect(
            x: contentRect.minX + (frame.minX * contentRect.width),
            y: contentRect.minY + (frame.minY * contentRect.height),
            width: frame.width * contentRect.width,
            height: frame.height * contentRect.height
        )
    }

    static func fittedSize(in availableSize: CGSize) -> CGSize {
        guard availableSize.width > 0, availableSize.height > 0 else { return .zero }

        let widthFromHeight = availableSize.height * aspectRatio
        if widthFromHeight <= availableSize.width {
            return CGSize(width: widthFromHeight, height: availableSize.height)
        }

        return CGSize(width: availableSize.width, height: availableSize.width / aspectRatio)
    }

    static func filledSize(in availableSize: CGSize) -> CGSize {
        guard availableSize.width > 0, availableSize.height > 0 else { return .zero }
        let scale = max(
            availableSize.width / pixelSize.width,
            availableSize.height / pixelSize.height
        )
        return CGSize(width: pixelSize.width * scale, height: pixelSize.height * scale)
    }
}

struct PohangDistrictSegment: Identifiable, Equatable, Sendable {
    let id: String
    let districtID: String
    let assetName: String
    let frame: CGRect
    let zIndex: Double
    let fillHex: String

    func resolvedOpacity(_ provider: (String) -> Double) -> Double {
        PohangDistrictLayout.resolvedVisualOpacity(from: provider(districtID))
    }
}

enum PohangDistrictLayout {
    /// Learner-editable district composition tuned against Keynote `slide-3-11284.jpeg`,
    /// `slide-6-11209.jpeg`, and `cctv_map-8313.png`.
    /// Frames are normalized to the full map view canvas.
    /// Edit `districtID` if a place visit should darken a different visual segment.
    static let segments: [PohangDistrictSegment] = [
        segment("03", districtID: "district-03", x: 0.1537, y: 0.0219, w: 0.1550, h: 0.0993, z: 3, fillHex: "#74D8F7"),
        segment("04", districtID: "district-04", x: 0.3500, y: 0.0861, w: 0.1575, h: 0.1197, z: 4, fillHex: "#83DDF7"),
        segment("05", districtID: "district-05", x: 0.4450, y: 0.0000, w: 0.1725, h: 0.1372, z: 5, fillHex: "#5ED4F4"),
        segment("06", districtID: "district-06", x: 0.2462, y: 0.1942, w: 0.1812, h: 0.1737, z: 6, fillHex: "#61D4F2"),
        segment("07", districtID: "district-07", x: 0.1537, y: 0.2891, w: 0.2575, h: 0.2161, z: 7, fillHex: "#5DCCEE"),
        segment("08", districtID: "district-08", x: 0.4675, y: 0.3124, w: 0.2900, h: 0.2263, z: 8, fillHex: "#6FD8F6"),
        segment("09", districtID: "district-09", x: 0.4975, y: 0.1562, w: 0.2250, h: 0.2190, z: 9, fillHex: "#7DDCF7"),
        segment("10", districtID: "district-10", x: 0.4813, y: 0.1022, w: 0.2500, h: 0.1898, z: 10, fillHex: "#67D1F1"),
        segment("11", districtID: "district-11", x: 0.4462, y: 0.4876, w: 0.1437, h: 0.2161, z: 11, fillHex: "#5BC9EC"),
        segment("12", districtID: "district-12", x: 0.5050, y: 0.4569, w: 0.2162, h: 0.2438, z: 12, fillHex: "#73DAF6"),
        segment("13", districtID: "district-13", x: 0.4825, y: 0.6496, w: 0.1425, h: 0.1547, z: 13, fillHex: "#57C7EA"),
        segment("14", districtID: "district-14", x: 0.4963, y: 0.6715, w: 0.2137, h: 0.2263, z: 14, fillHex: "#7ADCF7"),
        segment("15", districtID: "district-15", x: 0.8938, y: 0.5533, w: 0.1037, h: 0.1036, z: 15, fillHex: "#61D0F1"),
        segment("16", districtID: "district-16", x: 0.6950, y: 0.6000, w: 0.2350, h: 0.1606, z: 16, fillHex: "#68D2F2"),
        segment("17", districtID: "district-17", x: 0.6412, y: 0.7168, w: 0.2125, h: 0.2555, z: 17, fillHex: "#55C8EA"),
        segment("18", districtID: "district-18", x: 0.6212, y: 0.7708, w: 0.0475, h: 0.0774, z: 18, fillHex: "#8BE0F9"),
        segment("19", districtID: "district-19", x: 0.7937, y: 0.6482, w: 0.1950, h: 0.1620, z: 19, fillHex: "#73D8F5"),
        // The lower central vertical piece was not isolated cleanly from the reference export,
        // so this frame is a manual approximation aligned to the slide silhouette.
        segment("20", districtID: "district-20", x: 0.4950, y: 0.6044, w: 0.1450, h: 0.2672, z: 20, fillHex: "#62CEEF")
    ]

    static let canvasAspectRatio = PohangMapCanvas.aspectRatio
    static let backgroundHex = "#DDF6FD"
    static let maxCanvasWidthRatio: CGFloat = 0.94
    static let maxCanvasHeightRatio: CGFloat = 0.72
    static let topInsetRatio: CGFloat = 0.055
    static let backgroundCornerRadius: CGFloat = 42

    /// Single learner-editable mapping from visit state to visible district tint.
    /// Keeping this direct avoids hidden extra opacity from stacked fill layers.
    static func resolvedVisualOpacity(from glassOpacity: Double) -> Double {
        glassOpacity
    }

    static func canvasRect(in container: CGSize) -> CGRect {
        let availableSize = CGSize(
            width: container.width * maxCanvasWidthRatio,
            height: container.height * maxCanvasHeightRatio
        )
        let fittedSize = PohangMapCanvas.fittedSize(in: availableSize)
        let origin = CGPoint(
            x: (container.width - fittedSize.width) / 2,
            y: container.height * topInsetRatio
        )
        return CGRect(origin: origin, size: fittedSize)
    }

    private static func segment(
        _ id: String,
        districtID: String,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        z: Double,
        fillHex: String
    ) -> PohangDistrictSegment {
        PohangDistrictSegment(
            id: "district-\(id)",
            districtID: districtID,
            assetName: "pohang-district-piece-\(id)",
            frame: CGRect(x: x, y: y, width: w, height: h),
            zIndex: z,
            fillHex: fillHex
        )
    }
}
