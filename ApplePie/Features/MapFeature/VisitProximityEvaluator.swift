import Foundation

struct VisitProximityEvaluator: Sendable {
    static let visitRadiusMeters = 100.0
    static let maximumHorizontalAccuracyMeters = visitRadiusMeters

    func evaluate(userLocation: MapLocationSample?, pin: MapPin) -> ProximityEvaluation {
        guard let userLocation else {
            return .locationUnavailable
        }

        let accuracy = userLocation.horizontalAccuracyMeters
        guard accuracy.isFinite, accuracy >= 0 else {
            return .locationInaccurate(accuracyMeters: nil)
        }
        guard accuracy <= Self.maximumHorizontalAccuracyMeters else {
            return .locationInaccurate(accuracyMeters: Int(accuracy.rounded()))
        }

        let distance = distanceMeters(from: userLocation.coordinate, to: pin.coordinate)
        let roundedDistance = Int(distance.rounded())

        if distance <= Self.visitRadiusMeters {
            return .eligible(distanceMeters: roundedDistance)
        }

        return .outsideRadius(distanceMeters: roundedDistance)
    }

    private func distanceMeters(from first: MapCoordinate, to second: MapCoordinate) -> Double {
        let earthRadiusMeters = 6_371_000.0
        let latitudeDelta = radians(second.latitude - first.latitude)
        let longitudeDelta = radians(second.longitude - first.longitude)
        let latitude1 = radians(first.latitude)
        let latitude2 = radians(second.latitude)

        let haversine = sin(latitudeDelta / 2) * sin(latitudeDelta / 2)
            + cos(latitude1) * cos(latitude2)
            * sin(longitudeDelta / 2) * sin(longitudeDelta / 2)
        return 2 * earthRadiusMeters * asin(sqrt(haversine))
    }

    private func radians(_ degrees: Double) -> Double {
        degrees * .pi / 180
    }
}
