import SwiftUI

enum ProfileSheetLayout {
    static let usesLiquidGlassSurface = true
    static let showsLargeProfileHero = true
    static let showsCardFriendRows = true
    static let showsProfileEditAction = true
    static let showsQRExchangeAction = true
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
    let previewDetent: PresentationDetent
    @State private var state: ProfileSheetState
    @State private var isEditing = false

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
        self.previewDetent = previewDetent
        _state = State(initialValue: ProfileSheetState(savedDraft: profile))
        self.friendCards = friendCards
        self.onSaveProfile = onSaveProfile
        self.onStartQRExchange = onStartQRExchange
    }

    var body: some View {
        let expandedComposition = ProfileSheetExpandedComposition(profile: state.savedDraft, friendCards: friendCards)
        let detentBinding = Binding<PresentationDetent>(
            get: {
                ProfileSheetPresentation.detent(for: routeModel.route)
            },
            set: { newDetent in
                routeModel.setRoute(ProfileSheetPresentation.route(for: newDetent))
            }
        )

        Group {
            if isMapFocused {
                mapFocusedActionBar
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 12)
            } else {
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
            }
        }
        .background(.white.opacity(0.18), in: Rectangle())
        .glassEffect(in: Rectangle())
        .presentationBackground(.clear)
        .presentationCornerRadius(isMapFocused ? 30 : 38)
        .presentationDetents(
            [
                .height(ProfileSheetPresentation.mapFocusedHeight),
                .height(ProfileSheetPresentation.compactHeight),
                .height(ProfileSheetPresentation.expandedHeight)
            ],
            selection: detentBinding
        )
        .presentationBackgroundInteraction(.enabled(upThrough: .height(ProfileSheetPresentation.mapFocusedHeight)))
        .presentationDragIndicator(isMapFocused ? .hidden : .visible)
        .interactiveDismissDisabled()
        .animation(reduceMotion ? nil : .snappy(duration: AppDesignTokens.Animation.standardDuration), value: isExpanded)
        .onChange(of: profile) { _, newProfile in
            state.receiveExternalProfile(newProfile)
        }
        .onAppear {
            let targetRoute = ProfileSheetPresentation.route(for: previewDetent)
            if routeModel.route != targetRoute {
                routeModel.setRoute(targetRoute)
            }
        }
        .fullScreenCover(isPresented: $isEditing, onDismiss: routeModel.restoreAfterProfileEditing) {
            ProfileEditorView(
                session: $state.editorSession,
                saveErrorMessage: state.saveErrorMessage,
                onCancel: {
                    state.cancelEditing()
                    isEditing = false
                    routeModel.restoreAfterProfileEditing()
                },
                onConfirm: { _ in
                    if state.confirmEditing(onSaveProfile: onSaveProfile) {
                        isEditing = false
                        routeModel.restoreAfterProfileEditing()
                    }
                }
            )
        }
        .environment(\.colorScheme, .light)
    }

    private var isExpanded: Bool {
        routeModel.route == .expanded
    }

    private var isMapFocused: Bool {
        routeModel.route == .mapFocused
    }

    private var mapFocusedActionBar: some View {
        HStack(spacing: 10) {
            Button {
                routeModel.setRoute(.compact)
            } label: {
                EmojiAvatarView(
                    emoji: state.savedDraft.avatarEmoji,
                    backgroundColorHex: state.savedDraft.backgroundColorHex,
                    featuredRewardEmojiID: nil,
                    size: 48
                )
            }
            .accessibilityLabel("프로필 펼치기")

            Spacer(minLength: 0)

            Button {
                routeModel.requestMapLocation()
            } label: {
                Image(systemName: "location.fill")
                    .frame(width: 48, height: 48)
                    .background(.white.opacity(0.22), in: Circle())
            }
            .accessibilityLabel("현재 GPS 위치 확인")

            Button {
                onStartQRExchange(state.savedDraft)
            } label: {
                Image(systemName: "qrcode")
                    .frame(width: 48, height: 48)
                    .background(.white.opacity(0.22), in: Circle())
            }
            .accessibilityLabel("QR 카드 교환")
        }
        .font(.title3.weight(.semibold))
        .foregroundStyle(.primary)
        .buttonStyle(PressFeedbackButtonStyle())
        .frame(maxWidth: .infinity)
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
        VStack(spacing: 16) {
            EmojiAvatarView(
                emoji: profile.avatarEmoji,
                backgroundColorHex: profile.backgroundColorHex,
                featuredRewardEmojiID: profile.featuredRewardEmojiID,
                size: 168
            )

            Text(profile.name)
                .font(.system(size: 54, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            profileActionBar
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
                    profileActionBar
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

    private var profileActionBar: some View {
        HStack(spacing: 12) {
            Button {
                state.beginEditing()
                isEditing = true
            } label: {
                Label("프로필 편집", systemImage: "pencil")
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
            }
            .accessibilityLabel("프로필 편집")

            Button {
                onStartQRExchange(state.savedDraft)
            } label: {
                Label("QR 카드", systemImage: "qrcode")
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
            }
            .accessibilityLabel("QR 카드 교환")
        }
        .font(.subheadline.weight(.semibold))
        .buttonStyle(PressFeedbackButtonStyle())
        .padding(6)
        .background(.white.opacity(0.2), in: Capsule())
        .glassEffect(in: Capsule())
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
