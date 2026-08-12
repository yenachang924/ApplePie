import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var profileSheetRoute = ProfileSheetRouteModel()
    @State private var coordinator = AppExperienceCoordinator()
    @State private var profileDraft = LocalProfileDraft.preview
    @State private var friendCards: [ProfileFriendCard] = []
    @State private var currentProfileID = UUID()
    @State private var currentProfileUpdatedAt = Date()
    @State private var hasLoaded = false

    var body: some View {
        @Bindable var profileSheetRoute = profileSheetRoute
        @Bindable var coordinator = coordinator
        let userProfileRepository = SwiftDataUserProfileRepository(modelContext: modelContext)
        let friendCardRepository = SwiftDataFriendCardRepository(modelContext: modelContext)
        let qrPayload = profileDraft.qrCardPayload(profileID: currentProfileID, updatedAt: currentProfileUpdatedAt)

        PohangMapView(
            repository: SwiftDataMapVisitRepository(modelContext: modelContext),
            routeModel: profileSheetRoute,
            coordinator: coordinator,
            onRewardAcquired: { rewardEmojiID in
                try mergeEarnedReward(
                    rewardEmojiID,
                    userProfileRepository: userProfileRepository
                )
            }
        )
        .sheet(isPresented: $profileSheetRoute.isPresented, onDismiss: handleProfileSheetDismissal) {
            ProfileSheetView(
                profile: profileDraft,
                routeModel: profileSheetRoute,
                friendCards: friendCards,
                qrPayload: qrPayload,
                isInlineQRPresented: coordinator.isInlineQRPresented,
                onSaveProfile: { draft in
                    try saveProfile(draft, userProfileRepository: userProfileRepository)
                },
                onToggleInlineQR: coordinator.toggleInlineQR,
                onShowInlineQR: {
                    profileSheetRoute.showInlineQR()
                    coordinator.presentInlineQR()
                },
                onScanQR: profileSheetRoute.beginQRScanner,
                coordinator: coordinator
            )
        }
        .sheet(isPresented: Binding(
            get: { coordinator.activeScreen == .qrScanner },
            set: { isPresented in
                if !isPresented { coordinator.dismissQRScanner() }
            }
        ), onDismiss: handleQRScannerDismissal) {
            QRScannerSheet(onSaveFriendCard: { payload in
                try saveFriendCard(
                    payload,
                    friendCardRepository: friendCardRepository
                )
            }, onDismiss: coordinator.dismissQRScanner)
        }
        .task {
            guard hasLoaded == false else { return }
            loadCurrentProfile(
                userProfileRepository: userProfileRepository,
                friendCardRepository: friendCardRepository
            )
            hasLoaded = true
        }
    }

    private func loadCurrentProfile(
        userProfileRepository: any UserProfileRepository,
        friendCardRepository: any FriendCardRepository
    ) {
        do {
            let profile = try RootViewPersistence.loadOrCreateCurrentUser(
                userProfileRepository: userProfileRepository
            )
            applyProfile(profile)
            try reloadFriendCards(friendCardRepository: friendCardRepository)
        } catch {
            // The session falls back to preview content if persistence fails.
        }
    }

    private func saveProfile(
        _ draft: LocalProfileDraft,
        userProfileRepository: any UserProfileRepository
    ) throws {
        let profile = try RootViewPersistence.saveCurrentUserDraft(
            draft,
            currentProfileID: currentProfileID,
            userProfileRepository: userProfileRepository
        )
        applyProfile(profile)
    }

    private func mergeEarnedReward(
        _ rewardEmojiID: String,
        userProfileRepository: any UserProfileRepository
    ) throws {
        let profile = try RootViewPersistence.mergeEarnedReward(
            id: rewardEmojiID,
            currentProfileID: currentProfileID,
            userProfileRepository: userProfileRepository
        )
        applyProfile(profile)
    }

    private func saveFriendCard(
        _ payload: QRCardPayload,
        friendCardRepository: any FriendCardRepository
    ) throws {
        try RootViewPersistence.saveScannedFriendCardForQRExchange(
            payload,
            ownerProfileID: currentProfileID,
            friendCardRepository: friendCardRepository
        )
        try reloadFriendCards(friendCardRepository: friendCardRepository)
    }

    private func reloadFriendCards(friendCardRepository: any FriendCardRepository) throws {
        let cards = try friendCardRepository.fetchAll()
            .filter { $0.ownerProfileID == currentProfileID }
            .sorted { lhs, rhs in
                if lhs.sortOrder == rhs.sortOrder {
                    return lhs.updatedAt > rhs.updatedAt
                }

                return lhs.sortOrder < rhs.sortOrder
            }
        friendCards = RootViewPersistence.makeProfileFriendCards(from: cards)
    }

    private func applyProfile(_ profile: UserProfile) {
        profileDraft = RootViewPersistence.makeLocalProfileDraft(from: profile)
        currentProfileID = profile.id
        currentProfileUpdatedAt = profile.updatedAt
    }

    private func handleProfileSheetDismissal() {
        if profileSheetRoute.consumeQueuedQRScanner() {
            coordinator.presentQRScanner()
        } else if profileSheetRoute.presentQueuedPlaceDetail() {
            // The map observes the route model and presents only after this sheet finishes dismissing.
        } else {
            profileSheetRoute.restoreAfterSheetDismissal()
        }
    }

    private func handleQRScannerDismissal() {
        coordinator.dismissQRScanner()
        profileSheetRoute.restoreAfterQRScanner()
    }
}

enum RootViewPersistence {
    /// Character composition policy:
    /// - `avatarEmoji` and `backgroundColorHex` are the user's chosen representative character.
    /// - `earnedEmojiIDs` are additive reward badges only.
    /// - Reward acquisition never auto-maps or overwrites the representative character.
    static func loadOrCreateCurrentUser(
        userProfileRepository: any UserProfileRepository,
        now: Date = .now
    ) throws -> UserProfile {
        if let existing = try userProfileRepository.fetchAll().first(where: \.isCurrentUser) {
            return existing
        }

        let profile = UserProfile(
            displayName: ProfilePresets.defaultDisplayName,
            bio: ProfilePresets.defaultIntroduction,
            avatarEmoji: ProfilePresets.defaultAvatarEmoji,
            backgroundColorHex: ProfilePresets.defaultBackgroundColorHex,
            earnedEmojiIDs: ProfilePresets.defaultEarnedEmojiIDs,
            featuredRewardEmojiID: ProfilePresets.defaultFeaturedRewardEmojiID,
            isCurrentUser: true,
            createdAt: now,
            updatedAt: now
        )
        try userProfileRepository.save(profile)
        return profile
    }

    static func saveCurrentUserDraft(
        _ draft: LocalProfileDraft,
        currentProfileID: UUID,
        userProfileRepository: any UserProfileRepository,
        now: Date = .now
    ) throws -> UserProfile {
        let baseProfile = try currentUserProfile(
            currentProfileID: currentProfileID,
            userProfileRepository: userProfileRepository,
            now: now
        )

        let saved = UserProfile(
            id: baseProfile.id,
            displayName: draft.name,
            bio: draft.introduction,
            avatarEmoji: draft.avatarEmoji,
            backgroundColorHex: draft.backgroundColorHex,
            earnedEmojiIDs: draft.earnedEmojiIDs.uniqued(),
            featuredRewardEmojiID: sanitizedFeaturedRewardID(
                draft.featuredRewardEmojiID,
                earnedEmojiIDs: draft.earnedEmojiIDs
            ),
            isCurrentUser: true,
            createdAt: baseProfile.createdAt,
            updatedAt: now
        )
        try userProfileRepository.save(saved)
        return saved
    }

    static func mergeEarnedReward(
        id rewardEmojiID: String,
        currentProfileID: UUID,
        userProfileRepository: any UserProfileRepository,
        now: Date = .now
    ) throws -> UserProfile {
        let baseProfile = try currentUserProfile(
            currentProfileID: currentProfileID,
            userProfileRepository: userProfileRepository,
            now: now
        )

        let saved = UserProfile(
            id: baseProfile.id,
            displayName: baseProfile.displayName,
            bio: baseProfile.bio,
            avatarEmoji: baseProfile.avatarEmoji,
            backgroundColorHex: baseProfile.backgroundColorHex,
            earnedEmojiIDs: (baseProfile.earnedEmojiIDs + [rewardEmojiID]).uniqued(),
            featuredRewardEmojiID: sanitizedFeaturedRewardID(
                baseProfile.featuredRewardEmojiID,
                earnedEmojiIDs: (baseProfile.earnedEmojiIDs + [rewardEmojiID]).uniqued()
            ),
            isCurrentUser: true,
            createdAt: baseProfile.createdAt,
            updatedAt: now
        )
        try userProfileRepository.save(saved)
        return saved
    }

    @discardableResult
    static func saveScannedFriendCard(
        _ payload: QRCardPayload,
        ownerProfileID: UUID,
        friendCardRepository: any FriendCardRepository,
        referenceDate: Date = .now
    ) throws -> Bool {
        let existingCard = try friendCardRepository.fetchAll().first {
            $0.ownerProfileID == ownerProfileID && $0.friendProfileID == payload.profileID
        }

        if let existingCard,
           try QRCardCodec.shouldAcceptIncomingUpdate(
                payload,
                replacingExistingUpdatedAt: existingCard.updatedAt,
                referenceDate: referenceDate
           ) == false {
            return false
        }

        let saved = FriendCard(
            id: existingCard?.id ?? UUID(),
            ownerProfileID: ownerProfileID,
            friendProfileID: payload.profileID,
            nickname: payload.nickname,
            memo: payload.introduction,
            avatarEmoji: payload.avatarEmoji,
            backgroundColorHex: payload.backgroundColorHex,
            earnedEmojiIDs: payload.earnedEmojiIDs.uniqued(),
            featuredRewardEmojiID: sanitizedFeaturedRewardID(
                payload.featuredRewardEmojiID,
                earnedEmojiIDs: payload.earnedEmojiIDs
            ),
            relationshipStatus: existingCard?.relationshipStatus ?? "active",
            isFavorite: existingCard?.isFavorite ?? false,
            sortOrder: existingCard?.sortOrder ?? 0,
            createdAt: existingCard?.createdAt ?? payload.updatedAt,
            updatedAt: payload.updatedAt
        )
        try friendCardRepository.save(saved)
        return true
    }

    static func saveScannedFriendCardForQRExchange(
        _ payload: QRCardPayload,
        ownerProfileID: UUID,
        friendCardRepository: any FriendCardRepository,
        referenceDate: Date = .now
    ) throws {
        let wasSaved = try saveScannedFriendCard(
            payload,
            ownerProfileID: ownerProfileID,
            friendCardRepository: friendCardRepository,
            referenceDate: referenceDate
        )

        guard wasSaved else {
            throw QRExchangeSaveError.stalePayload
        }
    }

    static func makeLocalProfileDraft(from profile: UserProfile) -> LocalProfileDraft {
        LocalProfileDraft(
            name: profile.displayName,
            introduction: profile.bio,
            avatarEmoji: profile.avatarEmoji,
            backgroundColorHex: profile.backgroundColorHex,
            earnedEmojiIDs: profile.earnedEmojiIDs.uniqued(),
            featuredRewardEmojiID: sanitizedFeaturedRewardID(
                profile.featuredRewardEmojiID,
                earnedEmojiIDs: profile.earnedEmojiIDs
            )
        )
    }

    static func makeProfileFriendCards(from cards: [FriendCard]) -> [ProfileFriendCard] {
        cards.map {
            ProfileFriendCard(
                id: $0.id,
                nickname: $0.nickname,
                introduction: $0.memo,
                avatarEmoji: $0.avatarEmoji,
                backgroundColorHex: $0.backgroundColorHex,
                earnedEmojiIDs: $0.earnedEmojiIDs.uniqued(),
                featuredRewardEmojiID: sanitizedFeaturedRewardID(
                    $0.featuredRewardEmojiID,
                    earnedEmojiIDs: $0.earnedEmojiIDs
                )
            )
        }
    }

    private static func currentUserProfile(
        currentProfileID: UUID,
        userProfileRepository: any UserProfileRepository,
        now: Date
    ) throws -> UserProfile {
        if let existing = try userProfileRepository.fetch(id: currentProfileID) {
            return existing
        }

        if let currentUser = try userProfileRepository.fetchAll().first(where: \.isCurrentUser) {
            return currentUser
        }

        return try loadOrCreateCurrentUser(
            userProfileRepository: userProfileRepository,
            now: now
        )
    }

    private static func sanitizedFeaturedRewardID(
        _ featuredRewardID: String?,
        earnedEmojiIDs: [String]
    ) -> String? {
        guard let featuredRewardID else { return nil }
        return earnedEmojiIDs.contains(featuredRewardID) ? featuredRewardID : nil
    }
}

private extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
