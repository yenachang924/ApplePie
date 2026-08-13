import Foundation
import SwiftData

final class SwiftDataVisitRecordRepository: VisitRecordRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetch(id: UUID) throws -> VisitRecord? {
        try modelContext.fetch(FetchDescriptor<VisitRecord>()).first { $0.id == id }
    }

    func fetchAll() throws -> [VisitRecord] {
        try modelContext.fetch(FetchDescriptor<VisitRecord>())
    }

    func save(_ record: VisitRecord) throws {
        modelContext.insert(record)
        try modelContext.save()
    }

    func delete(_ record: VisitRecord) throws {
        modelContext.delete(record)
        try modelContext.save()
    }
}
