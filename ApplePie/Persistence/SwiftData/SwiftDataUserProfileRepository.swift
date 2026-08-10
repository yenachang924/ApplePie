import Foundation
import SwiftData

final class SwiftDataUserProfileRepository: UserProfileRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetch(id: UUID) throws -> UserProfile? {
        try modelContext.fetch(FetchDescriptor<UserProfile>()).first { $0.id == id }
    }

    func fetchAll() throws -> [UserProfile] {
        try modelContext.fetch(FetchDescriptor<UserProfile>())
    }

    func save(_ profile: UserProfile) throws {
        modelContext.insert(profile)
        try modelContext.save()
    }

    func delete(_ profile: UserProfile) throws {
        modelContext.delete(profile)
        try modelContext.save()
    }
}
