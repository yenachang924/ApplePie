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

    func testLocalProfileDraftStartsWithComposableAvatarChoices() {
        let draft = LocalProfileDraft.preview

        XCTAssertEqual(draft.avatar.hair, .shortBob)
        XCTAssertEqual(draft.avatar.headband, .coral)
        XCTAssertEqual(draft.avatar.cardColor, .peach)
        XCTAssertEqual(draft.avatar.emoji, "🍎")
    }

    func testAvatarChoiceUpdatesOnlyTheSelectedPart() {
        var draft = LocalProfileDraft.preview
        let originalHeadband = draft.avatar.headband

        draft.avatar.hair = .curly

        XCTAssertEqual(draft.avatar.hair, .curly)
        XCTAssertEqual(draft.avatar.headband, originalHeadband)
    }

    func testSheetStartsInCompactPresentation() {
        XCTAssertEqual(ProfileSheetPresentation.compactHeight, 148)
    }

    func testLocalProfileDraftCreatesPeerPayloadFromItsAvatarChoices() {
        let payload = LocalProfileDraft.preview.peerCardPayload

        XCTAssertEqual(payload.nickname, "애플 파이")
        XCTAssertEqual(payload.introduction, "지도 위에서 좋아하는 순간을 모으고 있어요.")
        XCTAssertEqual(payload.hair, "short-bob")
        XCTAssertEqual(payload.headband, "coral")
        XCTAssertEqual(payload.cardColorHex, "#FFBD9E")
        XCTAssertEqual(payload.emoji, "🍎")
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
