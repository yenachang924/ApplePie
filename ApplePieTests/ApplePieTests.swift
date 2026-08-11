import XCTest
import SwiftData
@testable import ApplePie

final class ApplePieTests: XCTestCase {
    @MainActor
    func testRootViewCanBeCreated() {
        _ = RootView()
    }

    @MainActor
    func testOrdinaryProfileSheetDismissalDoesNotQueueQRExchange() {
        let route = ProfileSheetRouteModel()

        route.restoreAfterSheetDismissal()

        XCTAssertFalse(route.consumeQueuedQRExchange())
        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .compact)
    }

    func testVisitEligibilityAllowsAnInsideLocationThatRoundsToOneHundredMeters() {
        let pin = MapPin(
            districtID: "nam",
            districtName: "남구",
            coordinate: MapCoordinate(latitude: 36.0, longitude: 129.0)
        )

        let result = VisitProximityEvaluator().evaluate(
            userLocation: MapLocationSample(
                coordinate: MapCoordinate(latitude: 36.000_899, longitude: 129.0),
                horizontalAccuracyMeters: 8
            ),
            pin: pin
        )

        XCTAssertEqual(result, .eligible(distanceMeters: 100))
    }

    func testRootViewPersistenceCreatesCurrentUserProfileWhenMissing() throws {
        let repository = SwiftDataUserProfileRepository(modelContext: try makeInMemoryContext())
        let now = Date(timeIntervalSince1970: 1_783_468_800)

        let profile = try RootViewPersistence.loadOrCreateCurrentUser(
            userProfileRepository: repository,
            now: now
        )

        XCTAssertTrue(profile.isCurrentUser)
        XCTAssertEqual(profile.displayName, ProfilePresets.defaultDisplayName)
        XCTAssertEqual(profile.bio, ProfilePresets.defaultIntroduction)
        XCTAssertEqual(profile.avatarEmoji, ProfilePresets.defaultAvatarEmoji)
        XCTAssertEqual(profile.backgroundColorHex, ProfilePresets.defaultBackgroundColorHex)
        XCTAssertEqual(profile.featuredRewardEmojiID, ProfilePresets.defaultFeaturedRewardEmojiID)
        XCTAssertEqual(try repository.fetchAll().count, 1)
    }

    func testRootViewPersistenceSavesProfileEditsWithoutDuplicatingCurrentUser() throws {
        let repository = SwiftDataUserProfileRepository(modelContext: try makeInMemoryContext())
        let original = UserProfile(
            id: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!,
            displayName: "Pola",
            bio: "원본 소개",
            avatarEmoji: "🐢",
            backgroundColorHex: "#FFD43B",
            earnedEmojiIDs: ["naeyeonsan-12-falls"],
            isCurrentUser: true,
            createdAt: Date(timeIntervalSince1970: 1_783_468_700),
            updatedAt: Date(timeIntervalSince1970: 1_783_468_700)
        )
        try repository.save(original)

        let saved = try RootViewPersistence.saveCurrentUserDraft(
            LocalProfileDraft(
                name: "Haru",
                introduction: "새로운 소개",
                avatarEmoji: "🌊",
                backgroundColorHex: "#8DD7F7",
                earnedEmojiIDs: ["jukdo-market"],
                featuredRewardEmojiID: "jukdo-market"
            ),
            currentProfileID: original.id,
            userProfileRepository: repository,
            now: Date(timeIntervalSince1970: 1_783_468_900)
        )

        let profiles = try repository.fetchAll()
        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(saved.id, original.id)
        XCTAssertEqual(saved.displayName, "Haru")
        XCTAssertEqual(saved.bio, "새로운 소개")
        XCTAssertEqual(saved.avatarEmoji, "🌊")
        XCTAssertEqual(saved.backgroundColorHex, "#8DD7F7")
        XCTAssertEqual(saved.earnedEmojiIDs, ["jukdo-market"])
        XCTAssertEqual(saved.featuredRewardEmojiID, "jukdo-market")
        XCTAssertEqual(saved.updatedAt, Date(timeIntervalSince1970: 1_783_468_900))
    }

    func testRootViewPersistenceUpsertsFriendCardByFriendProfileID() throws {
        let repository = SwiftDataFriendCardRepository(modelContext: try makeInMemoryContext())
        let ownerProfileID = UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!
        let friendProfileID = UUID(uuidString: "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB")!
        try repository.save(
            FriendCard(
                id: UUID(uuidString: "CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC")!,
                ownerProfileID: ownerProfileID,
                friendProfileID: friendProfileID,
                nickname: "Old",
                memo: "예전 소개",
                avatarEmoji: "🐢",
                backgroundColorHex: "#FFD43B",
                earnedEmojiIDs: ["naeyeonsan-12-falls"],
                createdAt: Date(timeIntervalSince1970: 1_783_468_600),
                updatedAt: Date(timeIntervalSince1970: 1_783_468_700)
            )
        )

        try RootViewPersistence.saveScannedFriendCard(
            QRCardPayload(
                schemaVersion: 1,
                profileID: friendProfileID,
                nickname: "New",
                introduction: "업데이트 소개",
                avatarEmoji: "🌊",
                backgroundColorHex: "#8DD7F7",
                earnedEmojiIDs: ["jukdo-market"],
                featuredRewardEmojiID: "jukdo-market",
                updatedAt: Date(timeIntervalSince1970: 1_783_468_900)
            ),
            ownerProfileID: ownerProfileID,
            friendCardRepository: repository,
            referenceDate: Date(timeIntervalSince1970: 1_783_468_900)
        )

        let cards = try repository.fetchAll()
        XCTAssertEqual(cards.count, 1)
        XCTAssertEqual(cards[0].friendProfileID, friendProfileID)
        XCTAssertEqual(cards[0].nickname, "New")
        XCTAssertEqual(cards[0].memo, "업데이트 소개")
        XCTAssertEqual(cards[0].avatarEmoji, "🌊")
        XCTAssertEqual(cards[0].backgroundColorHex, "#8DD7F7")
        XCTAssertEqual(cards[0].earnedEmojiIDs, ["jukdo-market"])
        XCTAssertEqual(cards[0].featuredRewardEmojiID, "jukdo-market")
    }

    func testRootViewPersistenceRejectsOlderFriendCardPayload() throws {
        let repository = SwiftDataFriendCardRepository(modelContext: try makeInMemoryContext())
        let ownerProfileID = UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!
        let friendProfileID = UUID(uuidString: "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB")!
        try repository.save(
            FriendCard(
                ownerProfileID: ownerProfileID,
                friendProfileID: friendProfileID,
                nickname: "Current",
                memo: "최신 소개",
                avatarEmoji: "🌊",
                backgroundColorHex: "#8DD7F7",
                earnedEmojiIDs: ["jukdo-market"],
                updatedAt: Date(timeIntervalSince1970: 1_783_468_900)
            )
        )

        let wasSaved = try RootViewPersistence.saveScannedFriendCard(
            QRCardPayload(
                schemaVersion: 1,
                profileID: friendProfileID,
                nickname: "Old",
                introduction: "오래된 소개",
                avatarEmoji: "🐢",
                backgroundColorHex: "#FFD43B",
                earnedEmojiIDs: ["naeyeonsan-12-falls"],
                featuredRewardEmojiID: "naeyeonsan-12-falls",
                updatedAt: Date(timeIntervalSince1970: 1_783_468_700)
            ),
            ownerProfileID: ownerProfileID,
            friendCardRepository: repository,
            referenceDate: Date(timeIntervalSince1970: 1_783_468_900)
        )

        let cards = try repository.fetchAll()
        XCTAssertFalse(wasSaved)
        XCTAssertEqual(cards.count, 1)
        XCTAssertEqual(cards[0].nickname, "Current")
        XCTAssertEqual(cards[0].memo, "최신 소개")
    }

    func testRootViewPersistenceThrowsStaleSaveErrorAtQRBoundary() throws {
        let repository = SwiftDataFriendCardRepository(modelContext: try makeInMemoryContext())
        let ownerProfileID = UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!
        let friendProfileID = UUID(uuidString: "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB")!
        try repository.save(
            FriendCard(
                ownerProfileID: ownerProfileID,
                friendProfileID: friendProfileID,
                nickname: "Current",
                memo: "최신 소개",
                avatarEmoji: "🌊",
                backgroundColorHex: "#8DD7F7",
                earnedEmojiIDs: ["jukdo-market"],
                updatedAt: Date(timeIntervalSince1970: 1_783_468_900)
            )
        )

        XCTAssertThrowsError(
            try RootViewPersistence.saveScannedFriendCardForQRExchange(
                QRCardPayload(
                    schemaVersion: 1,
                    profileID: friendProfileID,
                    nickname: "Old",
                    introduction: "오래된 소개",
                    avatarEmoji: "🐢",
                    backgroundColorHex: "#FFD43B",
                    earnedEmojiIDs: ["naeyeonsan-12-falls"],
                    featuredRewardEmojiID: "naeyeonsan-12-falls",
                    updatedAt: Date(timeIntervalSince1970: 1_783_468_700)
                ),
                ownerProfileID: ownerProfileID,
                friendCardRepository: repository,
                referenceDate: Date(timeIntervalSince1970: 1_783_468_900)
            )
        ) { error in
            XCTAssertEqual(error as? QRExchangeSaveError, .stalePayload)
        }

        let cards = try repository.fetchAll()
        XCTAssertEqual(cards.count, 1)
        XCTAssertEqual(cards[0].nickname, "Current")
    }

    func testRootViewPersistenceMergesEarnedRewardIntoCurrentProfileWithoutDuplicates() throws {
        let repository = SwiftDataUserProfileRepository(modelContext: try makeInMemoryContext())
        let currentProfile = UserProfile(
            id: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!,
            displayName: "Pola",
            bio: "소개",
            avatarEmoji: "🌊",
            backgroundColorHex: "#8DD7F7",
            earnedEmojiIDs: ["jukdo-market"],
            isCurrentUser: true
        )
        try repository.save(currentProfile)

        let updatedProfile = try RootViewPersistence.mergeEarnedReward(
            id: "naeyeonsan-12-falls",
            currentProfileID: currentProfile.id,
            userProfileRepository: repository,
            now: Date(timeIntervalSince1970: 1_783_468_950)
        )
        let duplicateMerge = try RootViewPersistence.mergeEarnedReward(
            id: "jukdo-market",
            currentProfileID: currentProfile.id,
            userProfileRepository: repository,
            now: Date(timeIntervalSince1970: 1_783_468_960)
        )

        XCTAssertEqual(updatedProfile.earnedEmojiIDs, ["jukdo-market", "naeyeonsan-12-falls"])
        XCTAssertEqual(duplicateMerge.earnedEmojiIDs, ["jukdo-market", "naeyeonsan-12-falls"])
        XCTAssertEqual(duplicateMerge.avatarEmoji, "🌊")
        XCTAssertEqual(duplicateMerge.backgroundColorHex, "#8DD7F7")
        XCTAssertNil(duplicateMerge.featuredRewardEmojiID)
    }

    func testRootViewPersistenceClearsFeaturedStickerWhenItIsNotEarned() throws {
        let repository = SwiftDataUserProfileRepository(modelContext: try makeInMemoryContext())

        let saved = try RootViewPersistence.saveCurrentUserDraft(
            LocalProfileDraft(
                name: "Pola",
                introduction: "소개",
                avatarEmoji: "🐢",
                backgroundColorHex: "#FFD43B",
                earnedEmojiIDs: ["jukdo-market"],
                featuredRewardEmojiID: "naeyeonsan-12-falls"
            ),
            currentProfileID: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!,
            userProfileRepository: repository,
            now: Date(timeIntervalSince1970: 1_783_468_900)
        )

        XCTAssertNil(saved.featuredRewardEmojiID)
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
