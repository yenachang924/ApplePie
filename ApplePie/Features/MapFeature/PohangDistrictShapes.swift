import SwiftUI

enum PohangDistrict: String, CaseIterable, Identifiable {
    case buk
    case nam

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .buk: "북구"
        case .nam: "남구"
        }
    }

    var pin: MapPin {
        switch self {
        case .buk:
            MapPin(districtID: rawValue, districtName: displayName, coordinate: .init(latitude: 36.106, longitude: 129.343))
        case .nam:
            MapPin(districtID: rawValue, districtName: displayName, coordinate: .init(latitude: 36.019, longitude: 129.343))
        }
    }
}

struct PohangDistrictShape: Shape {
    let district: PohangDistrict

    func path(in rect: CGRect) -> Path {
        let points: [CGPoint] = switch district {
        case .buk:
            [CGPoint(x: 0.09, y: 0.13), CGPoint(x: 0.60, y: 0.09), CGPoint(x: 0.78, y: 0.41), CGPoint(x: 0.48, y: 0.55), CGPoint(x: 0.14, y: 0.44)]
        case .nam:
            [CGPoint(x: 0.14, y: 0.44), CGPoint(x: 0.48, y: 0.55), CGPoint(x: 0.78, y: 0.41), CGPoint(x: 0.86, y: 0.84), CGPoint(x: 0.33, y: 0.92), CGPoint(x: 0.08, y: 0.68)]
        }

        var path = Path()
        for (index, point) in points.enumerated() {
            let mapped = CGPoint(x: point.x * rect.width, y: point.y * rect.height)
            if index == 0 {
                path.move(to: mapped)
            } else {
                path.addLine(to: mapped)
            }
        }
        path.closeSubpath()
        return path
    }
}
