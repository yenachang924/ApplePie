import SwiftData
import XCTest
@testable import ApplePie

final class SwiftDataRepositoryTests: XCTestCase {
    func testUserProfileRepositoryPersistsAndFetchesProfile() throws {
        let repository = SwiftDataUserProfileRepository(modelContext: try makeInMemoryContext())
        let profile = UserProfile(displayName: "Alex")

        try repository.save(profile)

        XCTAssertEqual(try repository.fetch(id: profile.id)?.displayName, "Alex")
    }

    func testFriendCardRepositoryPersistsAndFetchesCard() throws {
        let repository = SwiftDataFriendCardRepository(modelContext: try makeInMemoryContext())
        let card = FriendCard(ownerProfileID: UUID(), friendProfileID: UUID())

        try repository.save(card)

        XCTAssertEqual(try repository.fetch(id: card.id)?.id, card.id)
    }

    func testPlaceRepositoryPersistsAndFetchesPlace() throws {
        let repository = SwiftDataPlaceRepository(modelContext: try makeInMemoryContext())
        let place = Place(name: "Seoul Forest")

        try repository.save(place)

        XCTAssertEqual(try repository.fetch(id: place.id)?.name, "Seoul Forest")
    }

    func testVisitRecordRepositoryPersistsAndFetchesRecord() throws {
        let repository = SwiftDataVisitRecordRepository(modelContext: try makeInMemoryContext())
        let record = VisitRecord(profileID: UUID(), placeID: UUID())

        try repository.save(record)

        XCTAssertEqual(try repository.fetch(id: record.id)?.placeID, record.placeID)
    }

    func testMapVisitRepositoryPersistsDistrictVisit() throws {
        let repository = SwiftDataMapVisitRepository(modelContext: try makeInMemoryContext())
        let record = MapVisitRecord(
            districtID: "nam",
            coordinate: MapCoordinate(latitude: 36.0190, longitude: 129.3435)
        )

        try repository.save(record)

        XCTAssertEqual(try repository.fetchAll(), [record])
    }

    private func makeInMemoryContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: UserProfile.self,
            FriendCard.self,
            MapVisitEntry.self,
            Place.self,
            VisitRecord.self,
            configurations: configuration
        )

        return ModelContext(container)
    }
}
