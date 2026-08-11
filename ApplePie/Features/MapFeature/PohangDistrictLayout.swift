import CoreGraphics
import Foundation

struct PohangDistrictSegment: Identifiable, Equatable, Sendable {
    let id: String
    let assetName: String
    let frame: CGRect
    let zIndex: Double
    let fillHex: String
}

enum PohangDistrictLayout {
    /// Learner-editable district composition tuned against Keynote `slide-3-11284.jpeg`,
    /// `slide-6-11209.jpeg`, and `cctv_map-8313.png`.
    /// Frames are normalized to the full map view canvas.
    static let segments: [PohangDistrictSegment] = [
        segment("03", x: 0.1537, y: 0.0219, w: 0.1550, h: 0.0993, z: 3, fillHex: "#74D8F7"),
        segment("04", x: 0.3500, y: 0.0861, w: 0.1575, h: 0.1197, z: 4, fillHex: "#83DDF7"),
        segment("05", x: 0.4450, y: 0.0000, w: 0.1725, h: 0.1372, z: 5, fillHex: "#5ED4F4"),
        segment("06", x: 0.2462, y: 0.1942, w: 0.1812, h: 0.1737, z: 6, fillHex: "#61D4F2"),
        segment("07", x: 0.1537, y: 0.2891, w: 0.2575, h: 0.2161, z: 7, fillHex: "#5DCCEE"),
        segment("08", x: 0.4675, y: 0.3124, w: 0.2900, h: 0.2263, z: 8, fillHex: "#6FD8F6"),
        segment("09", x: 0.4975, y: 0.1562, w: 0.2250, h: 0.2190, z: 9, fillHex: "#7DDCF7"),
        segment("10", x: 0.4813, y: 0.1022, w: 0.2500, h: 0.1898, z: 10, fillHex: "#67D1F1"),
        segment("11", x: 0.4462, y: 0.4876, w: 0.1437, h: 0.2161, z: 11, fillHex: "#5BC9EC"),
        segment("12", x: 0.5050, y: 0.4569, w: 0.2162, h: 0.2438, z: 12, fillHex: "#73DAF6"),
        segment("13", x: 0.4825, y: 0.6496, w: 0.1425, h: 0.1547, z: 13, fillHex: "#57C7EA"),
        segment("14", x: 0.4963, y: 0.6715, w: 0.2137, h: 0.2263, z: 14, fillHex: "#7ADCF7"),
        segment("15", x: 0.8938, y: 0.5533, w: 0.1037, h: 0.1036, z: 15, fillHex: "#61D0F1"),
        segment("16", x: 0.6950, y: 0.6000, w: 0.2350, h: 0.1606, z: 16, fillHex: "#68D2F2"),
        segment("17", x: 0.6412, y: 0.7168, w: 0.2125, h: 0.2555, z: 17, fillHex: "#55C8EA"),
        segment("18", x: 0.6212, y: 0.7708, w: 0.0475, h: 0.0774, z: 18, fillHex: "#8BE0F9"),
        segment("19", x: 0.7937, y: 0.6482, w: 0.1950, h: 0.1620, z: 19, fillHex: "#73D8F5"),
        // The lower central vertical piece was not isolated cleanly from the reference export,
        // so this frame is a manual approximation aligned to the slide silhouette.
        segment("20", x: 0.4950, y: 0.6044, w: 0.1450, h: 0.2672, z: 20, fillHex: "#62CEEF")
    ]

    static let whiteGapScale: CGFloat = 1.04
    static let shadowOpacity: Double = 0.20
    static let shadowBlur: CGFloat = 5

    private static func segment(
        _ id: String,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        z: Double,
        fillHex: String
    ) -> PohangDistrictSegment {
        PohangDistrictSegment(
            id: "district-\(id)",
            assetName: "pohang-district-piece-\(id)",
            frame: CGRect(x: x, y: y, width: w, height: h),
            zIndex: z,
            fillHex: fillHex
        )
    }
}
