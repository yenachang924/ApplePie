import SwiftUI

struct PohangContextBackdrop: View {
    private struct Geography: Decodable {
        let source: String
        let polygons: [[[CGFloat]]]
    }

    private static let geography: Geography = {
        guard
            let url = Bundle.main.url(forResource: "southeast-korea-context", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let geography = try? JSONDecoder().decode(Geography.self, from: data)
        else {
            assertionFailure("Bundled southeast Korea geography is missing or malformed.")
            return Geography(source: "missing", polygons: [])
        }
        return geography
    }()

    var body: some View {
        Canvas { context, size in
            for polygon in Self.geography.polygons {
                var path = Path()
                for (index, coordinate) in polygon.enumerated() where coordinate.count == 2 {
                    let point = CGPoint(
                        x: coordinate[0] * size.width,
                        y: coordinate[1] * size.height
                    )
                    if index == 0 {
                        path.move(to: point)
                    } else {
                        path.addLine(to: point)
                    }
                }
                path.closeSubpath()
                context.fill(path, with: .color(Color(profileHex: "#83B9B5")!.opacity(0.22)))
                context.stroke(
                    path,
                    with: .color(Color(profileHex: "#C4E4DE")!.opacity(0.48)),
                    lineWidth: 1
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
