import SwiftUI

private enum ProfileSheetLayout {
    static let compactHeight: CGFloat = 184
    static let expandedHeight: CGFloat = 548
}

struct ProfileSheetHost<Background: View>: View {
    private let background: Background
    @State private var isPresented = true

    init(@ViewBuilder background: () -> Background) {
        self.background = background()
    }

    var body: some View {
        background
            .sheet(isPresented: $isPresented) {
                ProfileSheetView()
            }
    }
}

struct ProfileSheetView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let profile: LocalProfileDraft
    @State private var state: ProfileSheetState
    @State private var isEditing = false
    @State private var selectedDetent: PresentationDetent = .height(ProfileSheetLayout.compactHeight)

    let friendCards: [ProfileFriendCard]
    let onSaveProfile: (LocalProfileDraft) -> Void
    let onStartQRExchange: (LocalProfileDraft) -> Void

    init(
        profile: LocalProfileDraft = .preview,
        previewDetent: PresentationDetent = .height(ProfileSheetLayout.compactHeight),
        friendCards: [ProfileFriendCard] = ProfilePresets.sampleFriendCards,
        onSaveProfile: @escaping (LocalProfileDraft) -> Void = { _ in },
        onStartQRExchange: @escaping (LocalProfileDraft) -> Void = { _ in }
    ) {
        self.profile = profile
        _state = State(initialValue: ProfileSheetState(savedDraft: profile))
        _selectedDetent = State(initialValue: previewDetent)
        self.friendCards = friendCards
        self.onSaveProfile = onSaveProfile
        self.onStartQRExchange = onStartQRExchange
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.standard) {
                compactHeader

                if isExpanded {
                    ProfileCardListView(profile: state.savedDraft, friendCards: friendCards)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .presentationDetents(
            [.height(ProfileSheetLayout.compactHeight), .height(ProfileSheetLayout.expandedHeight)],
            selection: $selectedDetent
        )
        .presentationBackgroundInteraction(.enabled(upThrough: .height(ProfileSheetLayout.compactHeight)))
        .presentationDragIndicator(.visible)
        .animation(reduceMotion ? nil : .snappy(duration: AppDesignTokens.Animation.standardDuration), value: isExpanded)
        .onChange(of: profile) { _, newProfile in
            state.receiveExternalProfile(newProfile)
        }
        .fullScreenCover(isPresented: $isEditing) {
            ProfileEditorView(
                session: $state.editorSession,
                onCancel: {
                    state.cancelEditing()
                    isEditing = false
                },
                onConfirm: { confirmedDraft in
                    state.confirmEditing(onSaveProfile: onSaveProfile)
                    isEditing = false
                }
            )
        }
    }

    private var isExpanded: Bool {
        selectedDetent == .height(ProfileSheetLayout.expandedHeight)
    }

    private var compactHeader: some View {
        HStack(spacing: AppDesignTokens.Spacing.standard) {
            EmojiAvatarView(
                emoji: state.savedDraft.avatarEmoji,
                backgroundColorHex: state.savedDraft.backgroundColorHex,
                featuredRewardEmojiID: state.savedDraft.featuredRewardEmojiID,
                size: 76
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(state.savedDraft.name)
                    .font(.headline)
                    .lineLimit(1)

                Text(state.savedDraft.introduction)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 1)

                if !isExpanded {
                    EarnedEmojiBadgeRow(earnedEmojiIDs: state.savedDraft.earnedEmojiIDs)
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
                    onStartQRExchange(state.savedDraft)
                } label: {
                    Image(systemName: "qrcode")
                        .font(.headline)
                }
                .accessibilityLabel("QR 교환 시작")
                .buttonStyle(ProfilePrimaryIconButtonStyle())
            }
        }
        .padding(AppDesignTokens.Spacing.standard)
        .profileCardSurface()
    }
}

#Preview("Profile Compact") {
    ProfileSheetView()
}

#Preview("Profile Expanded") {
    ProfileSheetView(previewDetent: .height(ProfileSheetLayout.expandedHeight))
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
