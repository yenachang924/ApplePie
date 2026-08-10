import Foundation

protocol VisitRecordRepository {
    func fetch(id: UUID) throws -> VisitRecord?
    func fetchAll() throws -> [VisitRecord]
    func save(_ record: VisitRecord) throws
    func delete(_ record: VisitRecord) throws
}
