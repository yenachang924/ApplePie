import SwiftUI

enum ProfileSheetLayout {
    static let usesOpaqueModalSurface = true
    static let showsLargeProfileHero = true
    static let showsCardFriendRows = true
}

struct ProfileSheetHost<Background: View>: View {
    private let background: Background
    @State private var routeModel = ProfileSheetRouteModel()

    init(@ViewBuilder background: () -> Background) {
        self.background = background()
    }

    var body: some View {
        @Bindable var routeModel = routeModel
        background
            .sheet(isPresented: $routeModel.isPresented, onDismiss: routeModel.restoreAfterSheetDismissal) {
                ProfileSheetView(routeModel: routeModel)
            }
    }
}

struct ProfileSheetView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let profile: LocalProfileDraft
    let routeModel: ProfileSheetRouteModel
    @State private var state: ProfileSheetState
    @State private var selectedDetent: PresentationDetent = .height(ProfileSheetPresentation.compactHeight)

    let friendCards: [ProfileFriendCard]
    let onSaveProfile: (LocalProfileDraft) throws -> Void
    let onStartQRExchange: (LocalProfileDraft) -> Void

    init(
        profile: LocalProfileDraft = .preview,
        routeModel: ProfileSheetRouteModel = ProfileSheetRouteModel(),
        previewDetent: PresentationDetent = .height(ProfileSheetPresentation.compactHeight),
        friendCards: [ProfileFriendCard] = ProfilePresets.sampleFriendCards,
        onSaveProfile: @escaping (LocalProfileDraft) throws -> Void = { _ in },
        onStartQRExchange: @escaping (LocalProfileDraft) -> Void = { _ in }
    ) {
        self.profile = profile
        self.routeModel = routeModel
        _state = State(initialValue: ProfileSheetState(savedDraft: profile))
        _selectedDetent = State(initialValue: previewDetent)
        self.friendCards = friendCards
        self.onSaveProfile = onSaveProfile
        self.onStartQRExchange = onStartQRExchange
    }

    var body: some View {
        let expandedComposition = ProfileSheetExpandedComposition(profile: state.savedDraft, friendCards: friendCards)

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                sheetHeader

                if isExpanded {
                    expandedProfileContent(composition: expandedComposition)
                } else {
                    compactProfileContent(profile: state.savedDraft)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .presentationBackground(Color(uiColor: .systemGroupedBackground))
        .presentationCornerRadius(38)
        .presentationDetents(
            [.height(ProfileSheetPresentation.compactHeight), .height(ProfileSheetPresentation.expandedHeight)],
            selection: $selectedDetent
        )
        .presentationBackgroundInteraction(.enabled(upThrough: .height(ProfileSheetPresentation.compactHeight)))
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled()
        .animation(reduceMotion ? nil : .snappy(duration: AppDesignTokens.Animation.standardDuration), value: isExpanded)
        .onAppear {
            selectedDetent = ProfileSheetPresentation.detent(for: routeModel.route)
        }
        .onChange(of: selectedDetent) { _, newDetent in
            routeModel.setRoute(ProfileSheetPresentation.route(for: newDetent))
        }
        .onChange(of: routeModel.route) { _, newRoute in
            selectedDetent = ProfileSheetPresentation.detent(for: newRoute)
        }
        .onChange(of: profile) { _, newProfile in
            state.receiveExternalProfile(newProfile)
        }
    }

    private var isExpanded: Bool {
        selectedDetent == .height(ProfileSheetPresentation.expandedHeight)
    }

    private var sheetHeader: some View {
        ZStack {
            Text("나")
                .font(.headline.weight(.semibold))

            HStack {
                Button {
                    routeModel.dismissProfile()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 48, height: 48)
                        .background(Color.black.opacity(0.06), in: Circle())
                }
                .buttonStyle(PressFeedbackButtonStyle())
                .accessibilityLabel("프로필 닫기")

                Spacer()

                Button {
                    routeModel.setRoute(isExpanded ? .compact : .expanded)
                } label: {
                    Image(systemName: isExpanded ? "chevron.down" : "arrow.up")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(Color.accentColor, in: Circle())
                }
                .buttonStyle(PressFeedbackButtonStyle())
                .accessibilityLabel(isExpanded ? "프로필 접기" : "친구 목록 보기")
            }
        }
    }

    private func compactProfileContent(profile: LocalProfileDraft) -> some View {
        VStack(spacing: 22) {
            EmojiAvatarView(
                emoji: profile.avatarEmoji,
                backgroundColorHex: profile.backgroundColorHex,
                featuredRewardEmojiID: profile.featuredRewardEmojiID,
                size: 214
            )

            Text(profile.name)
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private func expandedProfileContent(composition: ProfileSheetExpandedComposition) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(composition.rows) { row in
                switch row {
                case let .selfHeader(profile):
                    expandedProfileHero(profile: profile)
                case let .friend(friend):
                    FriendProfileCard(friend: friend)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    private func expandedProfileHero(profile: LocalProfileDraft) -> some View {
        HStack(alignment: .center, spacing: 24) {
            EmojiAvatarView(
                emoji: profile.avatarEmoji,
                backgroundColorHex: profile.backgroundColorHex,
                featuredRewardEmojiID: profile.featuredRewardEmojiID,
                size: 136
            )

            VStack(alignment: .leading, spacing: 8) {
                Text(profile.name)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .lineLimit(1)

                Text(profile.introduction)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
    }
}

struct ProfileSheetExpandedComposition: Equatable {
    let rows: [ProfileSheetExpandedRow]

    init(profile: LocalProfileDraft, friendCards: [ProfileFriendCard]) {
        rows = [.selfHeader(profile)] + friendCards.map(ProfileSheetExpandedRow.friend)
    }
}

enum ProfileSheetExpandedRow: Identifiable, Equatable {
    case selfHeader(LocalProfileDraft)
    case friend(ProfileFriendCard)

    var id: String {
        switch self {
        case .selfHeader:
            "self-header"
        case let .friend(card):
            "friend-\(card.id.uuidString)"
        }
    }
}

struct ProfileFriendList: Equatable {
    let friendCards: [ProfileFriendCard]

    var display: Display {
        friendCards.isEmpty ? .emptyState : .rows(friendCards)
    }

    enum Display: Equatable {
        case rows([ProfileFriendCard])
        case emptyState
    }
}

#Preview("Profile Compact") {
    ProfileSheetView()
}

#Preview("Profile Expanded") {
    ProfileSheetView(previewDetent: .height(ProfileSheetPresentation.expandedHeight))
}

#Preview("Profile Empty Friends") {
    ProfileSheetView(friendCards: [])
}
