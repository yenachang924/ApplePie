import Foundation

protocol FriendCardRepository {
    func fetch(id: UUID) throws -> FriendCard?
    func fetchAll() throws -> [FriendCard]
    func save(_ card: FriendCard) throws
    func delete(_ card: FriendCard) throws
}
