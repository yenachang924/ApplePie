import Foundation
import Observation

@MainActor
@Observable
final class MapFeatureModel {
    private let repository: any MapVisitRepository
    private let evaluator: VisitProximityEvaluator

    private(set) var records: [MapVisitRecord] = []
    private(set) var locationState: MapLocationState = .idle
    private(set) var selectedPin: MapPin?
    private(set) var proximity: ProximityEvaluation = .locationUnavailable
    private(set) var visitMessage: String?

    init(
        repository: any MapVisitRepository,
        evaluator: VisitProximityEvaluator = VisitProximityEvaluator()
    ) {
        self.repository = repository
        self.evaluator = evaluator
    }

    func loadVisits() throws {
        records = try repository.fetchAll()
    }

    func select(pin: MapPin) {
        selectedPin = pin
        refreshProximity()
    }

    func updateLocationState(_ newState: MapLocationState) {
        locationState = newState
        refreshProximity()
    }

    @discardableResult
    func recordVisit() throws -> Bool {
        guard let pin = selectedPin else {
            visitMessage = "방문할 핀을 선택해 주세요."
            return false
        }
        guard case let .authorized(location) = locationState else {
            visitMessage = "현재 위치를 확인한 후 방문을 기록할 수 있어요."
            return false
        }
        guard case .eligible = evaluator.evaluate(userLocation: location, pin: pin) else {
            visitMessage = "핀 반경 100m 안에서만 방문을 기록할 수 있어요."
            return false
        }

        let record = MapVisitRecord(districtID: pin.districtID, coordinate: location)
        try repository.save(record)
        records.append(record)
        visitMessage = "\(pin.placeName) 방문을 기록했어요."
        return true
    }

    func visitCount(for districtID: String) -> Int {
        records.lazy.filter { $0.districtID == districtID }.count
    }

    func glassOpacity(for districtID: String) -> Double {
        switch visitCount(for: districtID) {
        case 0: 0.10
        case 1...2: 0.22
        case 3...5: 0.36
        default: 0.52
        }
    }

    private func refreshProximity() {
        guard let selectedPin else {
            proximity = .locationUnavailable
            return
        }

        if case let .authorized(location) = locationState {
            proximity = evaluator.evaluate(userLocation: location, pin: selectedPin)
        } else {
            proximity = .locationUnavailable
        }
    }
}
