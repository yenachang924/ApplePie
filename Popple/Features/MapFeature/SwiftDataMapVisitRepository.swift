import Foundation
import SwiftData

@Model
final class MapVisitEntry {
    var id: UUID
    var districtID: String
    var visitedAt: Date
    var latitude: Double
    var longitude: Double

    init(record: MapVisitRecord) {
        id = record.id
        districtID = record.districtID
        visitedAt = record.visitedAt
        latitude = record.coordinate.latitude
        longitude = record.coordinate.longitude
    }

    var record: MapVisitRecord {
        MapVisitRecord(
            id: id,
            districtID: districtID,
            visitedAt: visitedAt,
            coordinate: MapCoordinate(latitude: latitude, longitude: longitude)
        )
    }
}

final class SwiftDataMapVisitRepository: MapVisitRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchAll() throws -> [MapVisitRecord] {
        let descriptor = FetchDescriptor<MapVisitEntry>(
            sortBy: [SortDescriptor(\MapVisitEntry.visitedAt)]
        )
        return try modelContext.fetch(descriptor).map(\.record)
    }

    func save(_ record: MapVisitRecord) throws {
        modelContext.insert(MapVisitEntry(record: record))
        try modelContext.save()
    }
}
