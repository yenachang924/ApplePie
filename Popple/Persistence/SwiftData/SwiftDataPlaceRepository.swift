import Foundation
import SwiftData

final class SwiftDataPlaceRepository: PlaceRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetch(id: UUID) throws -> Place? {
        try modelContext.fetch(FetchDescriptor<Place>()).first { $0.id == id }
    }

    func fetchAll() throws -> [Place] {
        try modelContext.fetch(FetchDescriptor<Place>())
    }

    func save(_ place: Place) throws {
        modelContext.insert(place)
        try modelContext.save()
    }

    func delete(_ place: Place) throws {
        modelContext.delete(place)
        try modelContext.save()
    }
}
