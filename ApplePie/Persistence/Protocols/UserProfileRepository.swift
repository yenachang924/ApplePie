import Foundation

protocol UserProfileRepository {
    func fetch(id: UUID) throws -> UserProfile?
    func fetchAll() throws -> [UserProfile]
    func save(_ profile: UserProfile) throws
    func delete(_ profile: UserProfile) throws
}
