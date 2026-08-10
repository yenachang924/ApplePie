import XCTest
@testable import ApplePie

final class FeatureModelTests: XCTestCase {
    func testPlacesFeatureLoadsPlacesThroughRepositoryProtocol() throws {
        let feature = PlacesFeatureModel(
            repository: PlaceRepositoryStub(places: [Place(name: "Gyeongbokgung")])
        )

        try feature.load()

        XCTAssertEqual(feature.places.map(\.name), ["Gyeongbokgung"])
    }

    func testProfileFeatureLoadsProfileThroughRepositoryProtocol() throws {
        let profile = UserProfile(displayName: "Alex")
        let feature = ProfileFeatureModel(repository: UserProfileRepositoryStub(profile: profile))

        try feature.load(id: profile.id)

        XCTAssertEqual(feature.profile?.displayName, "Alex")
    }
}

private final class PlaceRepositoryStub: PlaceRepository {
    private let places: [Place]

    init(places: [Place]) {
        self.places = places
    }

    func fetch(id: UUID) throws -> Place? {
        places.first { $0.id == id }
    }

    func fetchAll() throws -> [Place] {
        places
    }

    func save(_ place: Place) throws {}

    func delete(_ place: Place) throws {}
}

private final class UserProfileRepositoryStub: UserProfileRepository {
    private let profile: UserProfile

    init(profile: UserProfile) {
        self.profile = profile
    }

    func fetch(id: UUID) throws -> UserProfile? {
        profile.id == id ? profile : nil
    }

    func fetchAll() throws -> [UserProfile] {
        [profile]
    }

    func save(_ profile: UserProfile) throws {}

    func delete(_ profile: UserProfile) throws {}
}
