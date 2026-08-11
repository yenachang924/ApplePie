import SwiftUI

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
    @State private var isEditing = false
    @State private var selectedDetent: PresentationDetent = .height(ProfileSheetPresentation.compactHeight)

    let friendCards: [ProfileFriendCard]
    let onSaveProfile: (LocalProfileDraft) -> Void
    let onStartQRExchange: (LocalProfileDraft) -> Void

    init(
        profile: LocalProfileDraft = .preview,
        routeModel: ProfileSheetRouteModel = ProfileSheetRouteModel(),
        previewDetent: PresentationDetent = .height(ProfileSheetPresentation.compactHeight),
        friendCards: [ProfileFriendCard] = ProfilePresets.sampleFriendCards,
        onSaveProfile: @escaping (LocalProfileDraft) -> Void = { _ in },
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
            VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.standard) {
                if isExpanded {
                    ForEach(expandedComposition.rows) { row in
                        switch row {
                        case let .selfHeader(profile):
                            compactHeader(profile: profile)
                        case let .friendList(friendList):
                            ProfileCardListView(friendList: friendList)
                                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                } else {
                    compactHeader(profile: state.savedDraft)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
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
        .fullScreenCover(isPresented: $isEditing, onDismiss: routeModel.restoreAfterProfileEditing) {
            ProfileEditorView(
                session: $state.editorSession,
                onCancel: {
                    state.cancelEditing()
                    isEditing = false
                    routeModel.restoreAfterProfileEditing()
                },
                onConfirm: { _ in
                    state.confirmEditing(onSaveProfile: onSaveProfile)
                    isEditing = false
                    routeModel.restoreAfterProfileEditing()
                }
            )
        }
    }

    private var isExpanded: Bool {
        selectedDetent == .height(ProfileSheetPresentation.expandedHeight)
    }

    @ViewBuilder
    private func compactHeader(profile: LocalProfileDraft) -> some View {
        if isExpanded {
            compactHeaderContent(profile: profile)
                .padding(AppDesignTokens.Spacing.standard)
                .profileCardSurface()
        } else {
            compactHeaderContent(profile: profile)
        }
    }

    private func compactHeaderContent(profile: LocalProfileDraft) -> some View {
        HStack(spacing: AppDesignTokens.Spacing.standard) {
            EmojiAvatarView(
                emoji: profile.avatarEmoji,
                backgroundColorHex: profile.backgroundColorHex,
                featuredRewardEmojiID: profile.featuredRewardEmojiID,
                size: 76
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(profile.name)
                    .font(.headline)
                    .lineLimit(1)

                Text(profile.introduction)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 1)

                if !isExpanded {
                    EarnedEmojiBadgeRow(earnedEmojiIDs: profile.earnedEmojiIDs)
                }
            }

            Spacer(minLength: 0)

            VStack(spacing: 10) {
                Button {
                    state.beginEditing()
                    isEditing = true
                } label: {
                    Label("편집", systemImage: "slider.horizontal.3")
                        .labelStyle(.iconOnly)
                }
                .accessibilityLabel("프로필 편집")
                .buttonStyle(ProfileIconButtonStyle())

                Button {
                    onStartQRExchange(profile)
                } label: {
                    Image(systemName: "qrcode")
                        .font(.headline)
                }
                .accessibilityLabel("QR 교환 시작")
                .buttonStyle(ProfilePrimaryIconButtonStyle())
            }
        }
    }
}

struct ProfileSheetExpandedComposition: Equatable {
    let rows: [ProfileSheetExpandedRow]

    init(profile: LocalProfileDraft, friendCards: [ProfileFriendCard]) {
        rows = [
            .selfHeader(profile),
            .friendList(ProfileFriendList(friendCards: friendCards))
        ]
    }
}

enum ProfileSheetExpandedRow: Identifiable, Equatable {
    case selfHeader(LocalProfileDraft)
    case friendList(ProfileFriendList)

    var id: String {
        switch self {
        case .selfHeader:
            "self-header"
        case .friendList:
            "friend-list"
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

private struct ProfileIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 44, height: 44)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

private struct ProfilePrimaryIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}
