import Foundation

protocol PlaceRepository {
    func fetch(id: UUID) throws -> Place?
    func fetchAll() throws -> [Place]
    func save(_ place: Place) throws
    func delete(_ place: Place) throws
}
