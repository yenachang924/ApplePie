import SwiftUI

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

    @State private var savedDraft = LocalProfileDraft.preview
    @State private var editorSession = ProfileEditorSession(saved: .preview)
    @State private var isEditing = false
    @State private var selectedDetent: PresentationDetent = .height(ProfileSheetPresentation.compactHeight)

    let friendCards: [ProfileFriendCard]
    let onStartQRExchange: (LocalProfileDraft) -> Void

    init(
        previewDraft: LocalProfileDraft = .preview,
        previewDetent: PresentationDetent = .height(ProfileSheetPresentation.compactHeight),
        friendCards: [ProfileFriendCard] = ProfilePresets.sampleFriendCards,
        onStartQRExchange: @escaping (LocalProfileDraft) -> Void = { _ in }
    ) {
        _savedDraft = State(initialValue: previewDraft)
        _editorSession = State(initialValue: ProfileEditorSession(saved: previewDraft))
        _selectedDetent = State(initialValue: previewDetent)
        self.friendCards = friendCards
        self.onStartQRExchange = onStartQRExchange
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.standard) {
                compactHeader

                if isExpanded {
                    ProfileCardListView(profile: savedDraft, friendCards: friendCards)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .presentationDetents(
            [.height(ProfileSheetPresentation.compactHeight), .height(ProfileSheetPresentation.expandedHeight)],
            selection: $selectedDetent
        )
        .presentationBackgroundInteraction(.enabled(upThrough: .height(ProfileSheetPresentation.compactHeight)))
        .presentationDragIndicator(.visible)
        .animation(reduceMotion ? nil : .snappy(duration: AppDesignTokens.Animation.standardDuration), value: isExpanded)
        .fullScreenCover(isPresented: $isEditing) {
            ProfileEditorView(
                session: $editorSession,
                onCancel: { isEditing = false },
                onConfirm: { confirmedDraft in
                    savedDraft = confirmedDraft
                    isEditing = false
                }
            )
        }
    }

    private var isExpanded: Bool {
        selectedDetent == .height(ProfileSheetPresentation.expandedHeight)
    }

    private var compactHeader: some View {
        HStack(spacing: AppDesignTokens.Spacing.standard) {
            EmojiAvatarView(
                emoji: savedDraft.avatarEmoji,
                backgroundColorHex: savedDraft.backgroundColorHex,
                size: 76
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(savedDraft.name)
                    .font(.headline)
                    .lineLimit(1)

                Text(savedDraft.introduction)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 1)

                if !isExpanded {
                    EarnedEmojiBadgeRow(earnedEmojiIDs: savedDraft.earnedEmojiIDs)
                }
            }

            Spacer(minLength: 0)

            VStack(spacing: 10) {
                Button {
                    editorSession = ProfileEditorSession(saved: savedDraft)
                    isEditing = true
                } label: {
                    Label("편집", systemImage: "slider.horizontal.3")
                        .labelStyle(.iconOnly)
                }
                .accessibilityLabel("프로필 편집")
                .buttonStyle(ProfileIconButtonStyle())

                Button {
                    onStartQRExchange(savedDraft)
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
