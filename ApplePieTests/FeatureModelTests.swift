import XCTest
@testable import ApplePie

final class FeatureModelTests: XCTestCase {
    func testUnifiedProfileSheetUsesLiquidGlassAndCardFriends() {
        XCTAssertTrue(ProfileSheetLayout.usesLiquidGlassSurface)
        XCTAssertTrue(ProfileSheetLayout.showsLargeProfileHero)
        XCTAssertTrue(ProfileSheetLayout.showsCardFriendRows)

        let friends = [
            ProfileFriendCard(nickname: "Mina", introduction: "바다를 좋아해요", avatarEmoji: "🌊", backgroundColorHex: "#8DD7F7", earnedEmojiIDs: ["yeongildae-beach"]),
            ProfileFriendCard(nickname: "Jun", introduction: "시장 탐방 중", avatarEmoji: "🍎", backgroundColorHex: "#FF9F80", earnedEmojiIDs: ["jukdo-market"])
        ]

        XCTAssertEqual(
            ProfileSheetExpandedComposition(profile: .preview, friendCards: friends).rows,
            [.selfHeader(.preview), .friend(friends[0]), .friend(friends[1])]
        )
    }

    @MainActor
    func testProfileSheetLayoutRestoresEditAndQRCardActions() {
        XCTAssertTrue(ProfileSheetLayout.showsProfileEditAction)
        XCTAssertTrue(ProfileSheetLayout.showsQRExchangeAction)
        XCTAssertTrue(ProfileSheetLayout.usesInlineQR)
        XCTAssertEqual(AppExperienceCoordinator.supportedScreenCount, 4)
    }

    func testProfileSheetLayoutUsesLiquidGlassSurface() {
        XCTAssertTrue(ProfileSheetLayout.usesLiquidGlassSurface)
    }

    func testProfileSheetUsesOneAdaptiveSurfaceWithoutASeparatedFooter() {
        XCTAssertTrue(ProfileSheetSurfacePolicy.usesSystemSheetSurface)
        XCTAssertFalse(ProfileSheetSurfacePolicy.usesRootRectangleGlass)
        XCTAssertFalse(ProfileSheetSurfacePolicy.usesClearPresentationBackground)
        XCTAssertFalse(ProfileSheetSurfacePolicy.showsSeparatedFooter)
        XCTAssertTrue(ProfileSheetSurfacePolicy.showsNameInMinimumBar)
    }

    func testFriendCardsDoNotTurnPureWhiteInDarkMode() {
        XCTAssertFalse(FriendCardSurfacePolicy.usesFixedWhiteBackground)
        XCTAssertTrue(FriendCardSurfacePolicy.usesSemanticForeground)
        XCTAssertTrue(FriendCardSurfacePolicy.usesAdaptiveGlass)
    }

    func testPlaceDetailUsesTheSystemSheetGlassSurfaceWithoutBackgroundInteraction() {
        XCTAssertEqual(PlaceDetailSheetPresentation.surface, .systemSheetGlass)
        XCTAssertFalse(PlaceDetailSheetPresentation.allowsBackgroundInteraction)
    }

    func testPlaceDetailCompositionKeepsTitleBeforeTheRewardAndDescriptionLeading() {
        XCTAssertEqual(
            PlaceDetailSheetPresentation.contentOrder,
            [.title, .category, .reward, .visitGuidance, .description, .status, .action]
        )
        XCTAssertEqual(
            PlaceDetailSheetPresentation.visitGuidance,
            "장소를 방문하여 포항 이모지를 획득해보세요!"
        )
        XCTAssertEqual(PlaceDetailSheetPresentation.descriptionAlignment, .leading)
        XCTAssertEqual(PlaceDetailSheetPresentation.closeControlPlacement, .overlayTopTrailing)
    }

    func testPlaceDetailCentersItsPrimaryContentWhileKeepingOverflowScrollable() {
        XCTAssertEqual(PlaceDetailSheetPresentation.verticalContentAlignment, .center)
        XCTAssertEqual(PlaceDetailSheetPresentation.verticalChromeClearance, 72)
        XCTAssertEqual(PlaceDetailSheetPresentation.contentMinimumHeight(for: 844), 844)
    }

    func testPlaceDetailTransitionPolicyUsesMotionOnlyWhenPermitted() {
        XCTAssertEqual(PlaceDetailSheetAnimationPolicy.contentTransition(reduceMotion: false), .moveAndOpacity)
        XCTAssertEqual(PlaceDetailSheetAnimationPolicy.contentTransition(reduceMotion: true), .opacity)
        XCTAssertTrue(PlaceDetailSheetAnimationPolicy.usesAnimation(reduceMotion: false))
        XCTAssertFalse(PlaceDetailSheetAnimationPolicy.usesAnimation(reduceMotion: true))
    }

    func testVisitStatusTransitionPolicyUsesMotionOnlyWhenPermitted() {
        XCTAssertEqual(PlaceVisitStatusAnimationPolicy.symbolTransition(reduceMotion: false), .symbolReplace)
        XCTAssertEqual(PlaceVisitStatusAnimationPolicy.symbolTransition(reduceMotion: true), .opacity)
        XCTAssertFalse(PlaceVisitStatusAnimationPolicy.usesAnimation(reduceMotion: true))
    }

    func testInlineQRTransitionPolicyUsesMotionOnlyWhenPermitted() {
        XCTAssertEqual(ProfileInlineQRAnimationPolicy.transition(reduceMotion: false), .moveAndOpacity)
        XCTAssertEqual(ProfileInlineQRAnimationPolicy.transition(reduceMotion: true), .opacity)
        XCTAssertFalse(ProfileInlineQRAnimationPolicy.usesAnimation(reduceMotion: true))
    }

    func testAvatarDoesNotExposeFeaturedRewardOverlay() {
        let preview = EmojiAvatarView(emoji: "🌊", backgroundColorHex: "#8DD7F7", featuredRewardEmojiID: "yeongildae-beach", size: 156)
        XCTAssertNil(preview.featuredSticker)
    }

    func testProfileEditorConfigurationMatchesMessageStyleRequirements() {
        XCTAssertEqual(ProfileEditorConfiguration.backgroundHex, "#FFD43B")
        XCTAssertGreaterThanOrEqual(ProfileEditorConfiguration.minimumHitTarget, 44)
        XCTAssertEqual(
            ProfileEditorConfiguration.recommendedEmojis,
            ["🐢", "🐶", "🐱", "🐰", "🦊", "🐼", "🐻", "🐸", "🐳", "🐝", "🦋", "🌿", "🌱", "🌵", "🌸", "🌷", "🍀", "🍎", "🌊", "⭐️"]
        )
        XCTAssertTrue(ProfileEditorConfiguration.usesContinuousScrollLayout)
        XCTAssertTrue(ProfileEditorConfiguration.usesFixedMaterialHeader)
    }

    func testProfileEditorSelectionStillCommitsTheDraft() {
        var session = ProfileEditorSession(saved: .preview)
        session.draft.avatarEmoji = "🌅"
        session.draft.backgroundColorHex = "#FF9F80"

        session.commit()

        XCTAssertEqual(session.saved.avatarEmoji, "🌅")
        XCTAssertEqual(session.saved.backgroundColorHex, "#FF9F80")
    }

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
        XCTAssertEqual(draft.featuredRewardEmojiID, ProfilePresets.defaultFeaturedRewardEmojiID)
    }

    func testEditingEmojiChangesOnlyEmoji() {
        var draft = LocalProfileDraft.preview
        let color = draft.backgroundColorHex

        draft.avatarEmoji = "🌊"

        XCTAssertEqual(draft.backgroundColorHex, color)
        XCTAssertEqual(draft.avatarEmoji, "🌊")
    }

    func testAvatarPreviewDoesNotRenderFeaturedStickerOverlay() {
        let preview = EmojiAvatarView(
            emoji: "🌊",
            backgroundColorHex: "#8DD7F7",
            featuredRewardEmojiID: "yeongildae-beach",
            size: 156
        )

        XCTAssertNil(preview.featuredSticker)
    }

    func testLockedRewardIsNotEligibleToBecomeTheFeaturedSticker() {
        let lockedRewardID = "homigot-sunrise"
        let earnedRewardIDs = ["yeongildae-beach"]

        XCTAssertFalse(
            ProfilePresets.isEligibleFeaturedReward(
                lockedRewardID,
                earnedRewardIDs: earnedRewardIDs
            )
        )
        XCTAssertTrue(
            ProfilePresets.isEligibleFeaturedReward(
                "yeongildae-beach",
                earnedRewardIDs: earnedRewardIDs
            )
        )
    }

    func testMapFocusedPresentationUsesThe104PointMinimumDetent() {
        XCTAssertEqual(ProfileSheetPresentation.mapFocusedHeight, 104)
        XCTAssertEqual(
            ProfileSheetPresentation.detent(for: .mapFocused),
            .height(ProfileSheetPresentation.mapFocusedHeight)
        )
        XCTAssertEqual(
            ProfileSheetPresentation.route(for: .height(ProfileSheetPresentation.mapFocusedHeight)),
            .mapFocused
        )
    }

    func testCompactProfileKeepsTheVisibleMapInteractive() {
        XCTAssertEqual(
            ProfileSheetPresentation.backgroundInteractionDetent,
            .height(ProfileSheetPresentation.compactHeight)
        )
    }

    func testSheetPresentationMapsExpandedDetentToExpandedRoute() {
        XCTAssertEqual(
            ProfileSheetPresentation.route(for: .height(ProfileSheetPresentation.expandedHeight)),
            .expanded
        )
    }

    @MainActor
    func testMapInteractionDoesNotChangeTheProfileDetent() {
        let route = ProfileSheetRouteModel()
        route.setRoute(.expanded)

        route.prepareForMapInteraction()

        XCTAssertEqual(route.route, .expanded)
        XCTAssertTrue(route.isPresented)
    }

    func testProfileSheetDoesNotExposeTheFullyCollapsedDetent() {
        XCTAssertFalse(ProfileSheetPresentation.allowsFullyCollapsedDetent)
    }

    @MainActor
    func testMapFocusedQRReturnsToCompactRouteBeforeShowingInlineQR() {
        let route = ProfileSheetRouteModel()
        let coordinator = AppExperienceCoordinator()

        route.focusMap()
        route.showInlineQR()
        coordinator.presentInlineQR()

        XCTAssertEqual(route.route, .compact)
        XCTAssertTrue(coordinator.isInlineQRPresented)
    }

    @MainActor
    func testMapFocusedGPSActionSignalsTheMapLocationProvider() {
        let route = ProfileSheetRouteModel()
        let initialRequestVersion = route.mapLocationRequestVersion

        route.requestMapLocation()

        XCTAssertEqual(route.mapLocationRequestVersion, initialRequestVersion + 1)
    }

    func testExpandedProfileCompositionRendersTheSelfHeaderBeforeTheFriendList() {
        let friends = [
            ProfileFriendCard(
                nickname: "Mina",
                introduction: "바다를 좋아해요",
                avatarEmoji: "🌊",
                backgroundColorHex: "#8DD7F7",
                earnedEmojiIDs: ["yeongildae-beach"]
            ),
            ProfileFriendCard(
                nickname: "Jun",
                introduction: "시장 탐방 중",
                avatarEmoji: "🍎",
                backgroundColorHex: "#FF9F80",
                earnedEmojiIDs: ["jukdo-market"]
            )
        ]

        let composition = ProfileSheetExpandedComposition(profile: .preview, friendCards: friends)

        XCTAssertEqual(
            composition.rows,
            [
                .selfHeader(.preview),
                .friend(friends[0]),
                .friend(friends[1])
            ]
        )
    }

    func testExpandedProfileCompositionKeepsTheEmptyFriendListAfterTheSelfHeader() {
        let composition = ProfileSheetExpandedComposition(profile: .preview, friendCards: [])

        XCTAssertEqual(
            composition.rows,
            [
                .selfHeader(.preview)
            ]
        )
        XCTAssertEqual(ProfileFriendList(friendCards: []).display, .emptyState)
    }

    @MainActor
    func testProfileSheetRouteStartsPresentedAndCompact() {
        let route = ProfileSheetRouteModel()

        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .compact)
    }

    @MainActor
    func testProfileSheetDismissalRestoresPresentedCompactRoute() {
        let route = ProfileSheetRouteModel()
        route.setRoute(.expanded)
        route.isPresented = false

        route.restoreAfterSheetDismissal()

        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .compact)
    }

    @MainActor
    func testProfileCloseCollapsesToTheMapFocusedMinimumInsteadOfDismissing() {
        let route = ProfileSheetRouteModel()

        route.dismissProfile()

        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .mapFocused)
    }

    @MainActor
    func testInlineQRDoesNotDismissTheProfileSheet() {
        let route = ProfileSheetRouteModel()
        let coordinator = AppExperienceCoordinator()
        route.setRoute(.expanded)

        coordinator.toggleInlineQR()

        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .expanded)
        XCTAssertTrue(coordinator.isInlineQRPresented)
        XCTAssertEqual(coordinator.activeScreen, .mapProfile)
    }

    @MainActor
    func testProfileEditorReturnRestoresCompactRoute() {
        let route = ProfileSheetRouteModel()
        route.setRoute(.expanded)

        route.restoreAfterProfileEditing()

        XCTAssertTrue(route.isPresented)
        XCTAssertEqual(route.route, .compact)
    }

    @MainActor
    func testProfileToPlaceDetailToMapFocusedProfileUsesDeterministicPresentationSequence() {
        let route = ProfileSheetRouteModel()
        route.setRoute(.expanded)

        route.beginPlaceDetail()

        XCTAssertFalse(route.isPresented)
        XCTAssertFalse(route.isPlaceDetailPresented)
        XCTAssertTrue(route.presentQueuedPlaceDetail())
        XCTAssertFalse(route.isPresented)
        XCTAssertTrue(route.isPlaceDetailPresented)

        route.restoreAfterPlaceDetail()

        XCTAssertTrue(route.isPresented)
        XCTAssertFalse(route.isPlaceDetailPresented)
        XCTAssertEqual(route.route, .mapFocused)
    }

    @MainActor
    func testProfileAndPlaceDetailAreNeverPresentedAtTheSameTime() {
        let route = ProfileSheetRouteModel()

        XCTAssertFalse(route.isPresented && route.isPlaceDetailPresented)

        route.beginPlaceDetail()
        XCTAssertFalse(route.isPresented && route.isPlaceDetailPresented)

        _ = route.presentQueuedPlaceDetail()
        XCTAssertFalse(route.isPresented && route.isPlaceDetailPresented)

        route.restoreAfterPlaceDetail()
        XCTAssertFalse(route.isPresented && route.isPlaceDetailPresented)
    }

    @MainActor
    func testPinSelectionFromTheProfileMinimumQueuesDetailAfterTheProfileSheetDismisses() {
        let route = ProfileSheetRouteModel()
        route.dismissProfile()

        route.beginPlaceDetail()

        XCTAssertFalse(route.isPresented)
        XCTAssertFalse(route.isPlaceDetailPresented)
        XCTAssertTrue(route.presentQueuedPlaceDetail())
        XCTAssertTrue(route.isPlaceDetailPresented)
    }

    @MainActor
    func testPlaceDismissalReturnsToTheMapFocusedProfileMinimum() {
        let route = ProfileSheetRouteModel()
        route.dismissProfile()
        route.beginPlaceDetail()

        route.restoreAfterPlaceDetail()

        XCTAssertTrue(route.isPresented)
        XCTAssertFalse(route.isPlaceDetailPresented)
        XCTAssertEqual(route.route, .mapFocused)
    }

    func testProfileEditorForcesLegibleLightAppearance() {
        XCTAssertTrue(ProfileEditorConfiguration.usesLegibleLightAppearance)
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

    func testCommitClearsAStaleFeaturedRewardThatIsNotEarned() {
        var session = ProfileEditorSession(saved: LocalProfileDraft.preview)

        session.draft.featuredRewardEmojiID = "homigot-sunrise"
        session.commit()

        XCTAssertNil(session.saved.featuredRewardEmojiID)
        XCTAssertNil(session.draft.featuredRewardEmojiID)
    }

    func testLocalProfileDraftCreatesQRPayloadFromEmojiIdentity() {
        let payload = LocalProfileDraft.preview.qrCardPayload(
            profileID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            updatedAt: Date(timeIntervalSince1970: 1_783_468_800)
        )

        XCTAssertEqual(payload.schemaVersion, 1)
        XCTAssertEqual(payload.nickname, ProfilePresets.defaultDisplayName)
        XCTAssertEqual(payload.introduction, ProfilePresets.defaultIntroduction)
        XCTAssertEqual(payload.backgroundColorHex, ProfilePresets.defaultBackgroundColorHex)
        XCTAssertEqual(payload.avatarEmoji, ProfilePresets.defaultAvatarEmoji)
        XCTAssertEqual(payload.earnedEmojiIDs, ProfilePresets.defaultEarnedEmojiIDs)
        XCTAssertEqual(payload.featuredRewardEmojiID, ProfilePresets.defaultFeaturedRewardEmojiID)
    }

    func testConfirmSaveCallsCallbackExactlyOnce() {
        let original = LocalProfileDraft.preview
        var state = ProfileSheetState(savedDraft: original)
        var savedDrafts: [LocalProfileDraft] = []

        state.beginEditing()
        state.editorSession.draft.name = "Updated"
        state.confirmEditing { savedDrafts.append($0) }

        XCTAssertEqual(savedDrafts.count, 1)
        XCTAssertEqual(savedDrafts.first?.name, "Updated")
    }

    func testConfirmKeepsDraftOpenAndShowsErrorWhenPersistenceFails() {
        let original = LocalProfileDraft.preview
        var state = ProfileSheetState(savedDraft: original)

        state.beginEditing()
        state.editorSession.draft.name = "Unsaved Draft"
        let didSave = state.confirmEditing { _ in
            throw ProfilePersistenceFailure.saveFailed
        }

        XCTAssertFalse(didSave)
        XCTAssertTrue(state.isEditing)
        XCTAssertEqual(state.savedDraft, original)
        XCTAssertEqual(state.editorSession.saved, original)
        XCTAssertEqual(state.editorSession.draft.name, "Unsaved Draft")
        XCTAssertNotNil(state.saveErrorMessage)
    }

    func testCancelEditingDoesNotCallSaveCallback() {
        let original = LocalProfileDraft.preview
        var state = ProfileSheetState(savedDraft: original)
        var saveCallCount = 0

        state.beginEditing()
        state.editorSession.draft.name = "Ignored"
        state.cancelEditing()

        state.confirmEditing { _ in saveCallCount += 1 }

        XCTAssertEqual(saveCallCount, 0)
        XCTAssertEqual(state.savedDraft.name, original.name)
    }

    func testExternalProfileChangeSyncsWhenNotEditing() {
        var state = ProfileSheetState(savedDraft: .preview)
        let updatedDraft = LocalProfileDraft(
            name: "Haru",
            introduction: "새 소개",
            avatarEmoji: "🌊",
            backgroundColorHex: "#8DD7F7",
            earnedEmojiIDs: ["homigot-sunrise"]
        )

        state.receiveExternalProfile(updatedDraft)

        XCTAssertEqual(state.savedDraft, updatedDraft)
        XCTAssertEqual(state.editorSession.saved, updatedDraft)
        XCTAssertEqual(state.editorSession.draft, updatedDraft)
    }

    func testExternalProfileChangeWaitsUntilEditingEnds() {
        let original = LocalProfileDraft.preview
        let incoming = LocalProfileDraft(
            name: "Incoming",
            introduction: "외부 변경",
            avatarEmoji: "⭐️",
            backgroundColorHex: "#FF9F80",
            earnedEmojiIDs: ["jukdo-market"]
        )
        var state = ProfileSheetState(savedDraft: original)

        state.beginEditing()
        state.editorSession.draft.name = "Local Draft"
        state.receiveExternalProfile(incoming)

        XCTAssertEqual(state.savedDraft, original)
        XCTAssertEqual(state.editorSession.draft.name, "Local Draft")

        state.cancelEditing()

        XCTAssertEqual(state.savedDraft, incoming)
        XCTAssertEqual(state.editorSession.draft, incoming)
    }
}

private enum ProfilePersistenceFailure: Error {
    case saveFailed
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
