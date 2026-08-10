import Foundation

/// Feature-local contract used until the shared `VisitRecord` gains map visit fields.
protocol MapVisitRepository {
    func fetchAll() throws -> [MapVisitRecord]
    func save(_ record: MapVisitRecord) throws
}

struct MapVisitRecord: Equatable, Identifiable, Sendable {
    let id: UUID
    let districtID: String
    let visitedAt: Date
    let coordinate: MapCoordinate

    init(
        id: UUID = UUID(),
        districtID: String,
        visitedAt: Date = .now,
        coordinate: MapCoordinate
    ) {
        self.id = id
        self.districtID = districtID
        self.visitedAt = visitedAt
        self.coordinate = coordinate
    }
}

/// Preview and unit-test storage only. It must not be used as an application data store.
final class InMemoryVisitRepository: MapVisitRepository {
    private var records: [MapVisitRecord]

    init(records: [MapVisitRecord] = []) {
        self.records = records
    }

    func fetchAll() throws -> [MapVisitRecord] {
        records
    }

    func save(_ record: MapVisitRecord) throws {
        records.append(record)
    }
}
