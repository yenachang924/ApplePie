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

    func testLocalProfileDraftStartsWithEditableEmojiIdentity() {
        let draft = LocalProfileDraft.preview

        XCTAssertEqual(draft.name, ProfilePresets.defaultDisplayName)
        XCTAssertEqual(draft.introduction, ProfilePresets.defaultIntroduction)
        XCTAssertEqual(draft.avatarEmoji, ProfilePresets.defaultAvatarEmoji)
        XCTAssertEqual(draft.backgroundColorHex, ProfilePresets.defaultBackgroundColorHex)
        XCTAssertEqual(draft.earnedEmojiIDs, ProfilePresets.defaultEarnedEmojiIDs)
    }

    func testEditingEmojiChangesOnlyEmoji() {
        var draft = LocalProfileDraft.preview
        let color = draft.backgroundColorHex

        draft.avatarEmoji = "🌊"

        XCTAssertEqual(draft.backgroundColorHex, color)
        XCTAssertEqual(draft.avatarEmoji, "🌊")
    }

    func testSheetStartsInCompactPresentation() {
        XCTAssertEqual(ProfileSheetPresentation.compactHeight, 164)
    }

    func testCancelKeepsSavedProfileValue() {
        let original = LocalProfileDraft.preview
        var session = ProfileEditorSession(saved: original)

        session.draft.name = "Changed"
        session.cancel()

        XCTAssertEqual(session.saved.name, original.name)
        XCTAssertEqual(session.draft.name, original.name)
    }

    func testConfirmCommitsEditingValues() {
        let original = LocalProfileDraft.preview
        var session = ProfileEditorSession(saved: original)

        session.draft.introduction = "새로운 소개"
        session.commit()

        XCTAssertEqual(session.saved.introduction, "새로운 소개")
    }

    func testLocalProfileDraftCreatesPeerPayloadFromEmojiIdentity() {
        let payload = LocalProfileDraft.preview.peerCardPayload

        XCTAssertEqual(payload.nickname, ProfilePresets.defaultDisplayName)
        XCTAssertEqual(payload.introduction, ProfilePresets.defaultIntroduction)
        XCTAssertEqual(payload.hair, ProfilePresets.peerCompatibilityHair)
        XCTAssertEqual(payload.headband, ProfilePresets.peerCompatibilityHeadband)
        XCTAssertEqual(payload.cardColorHex, ProfilePresets.defaultBackgroundColorHex)
        XCTAssertEqual(payload.emoji, ProfilePresets.defaultAvatarEmoji)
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
