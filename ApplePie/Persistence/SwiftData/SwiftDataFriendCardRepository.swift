import Foundation
import SwiftData

final class SwiftDataFriendCardRepository: FriendCardRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetch(id: UUID) throws -> FriendCard? {
        try modelContext.fetch(FetchDescriptor<FriendCard>()).first { $0.id == id }
    }

    func fetchAll() throws -> [FriendCard] {
        try modelContext.fetch(FetchDescriptor<FriendCard>())
    }

    func save(_ card: FriendCard) throws {
        modelContext.insert(card)
        try modelContext.save()
    }

    func delete(_ card: FriendCard) throws {
        modelContext.delete(card)
        try modelContext.save()
    }
}
