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
    private(set) var isSavingVisit = false
    private(set) var didSaveVisit = false
    private(set) var didFailToSaveVisit = false
    private(set) var didFailToSaveReward = false
    private var hasSavedVisitRecord = false

    var visitActionState: PlaceVisitActionState {
        if isSavingVisit { return .saving }
        if didFailToSaveReward { return .rewardSaveError }
        if didSaveVisit { return .saved }
        if didFailToSaveVisit { return .saveError }
        return PlaceVisitActionState.resolve(locationState: locationState, proximity: proximity)
    }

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
        resetVisitSaveFeedback()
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
        if hasSavedVisitRecord {
            return true
        }
        guard case let .authorized(location) = locationState else {
            visitMessage = "현재 위치를 확인한 후 방문을 기록할 수 있어요."
            return false
        }
        let evaluation = evaluator.evaluate(userLocation: location, pin: pin)
        guard case .eligible = evaluation else {
            if case .locationInaccurate = evaluation {
                visitMessage = "GPS 정확도가 낮아요. 현재 위치를 다시 확인해 주세요."
            } else {
                visitMessage = "핀 반경 100m 안에서만 방문을 기록할 수 있어요."
            }
            return false
        }

        let record = MapVisitRecord(districtID: pin.districtID, coordinate: location.coordinate)
        isSavingVisit = true
        defer { isSavingVisit = false }

        do {
            try repository.save(record)
            records.append(record)
            hasSavedVisitRecord = true
            didSaveVisit = false
            didFailToSaveVisit = false
            didFailToSaveReward = false
            visitMessage = "방문 기록을 저장했어요. 보상을 저장하고 있어요."
            return true
        } catch {
            hasSavedVisitRecord = false
            didSaveVisit = false
            didFailToSaveVisit = true
            visitMessage = "방문 기록을 저장하지 못했어요. 다시 시도해 주세요."
            throw error
        }
    }

    func persistReward(_ persistence: () throws -> Void) throws {
        do {
            try persistence()
            didSaveVisit = true
            didFailToSaveReward = false
            visitMessage = "방문 기록과 보상을 저장했어요."
        } catch {
            didSaveVisit = false
            didFailToSaveReward = true
            visitMessage = "보상을 저장하지 못했어요. 다시 시도해 주세요."
            throw error
        }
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

    private func resetVisitSaveFeedback() {
        isSavingVisit = false
        didSaveVisit = false
        didFailToSaveVisit = false
        didFailToSaveReward = false
        hasSavedVisitRecord = false
    }
}
