import SwiftUI

struct ProfileEditorView: View {
    @Binding var session: ProfileEditorSession
    let saveErrorMessage: String?
    let onCancel: () -> Void
    let onConfirm: (LocalProfileDraft) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var colorControlSize = 56
    @ScaledMetric(relativeTo: .title2) private var emojiControlSize = 60

    var body: some View {
        NavigationStack {
            ZStack {
                identityBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: AppDesignTokens.Spacing.spacious) {
                        if let saveErrorMessage {
                            Label(saveErrorMessage, systemImage: "exclamationmark.triangle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.red)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
                                .accessibilityLabel(saveErrorMessage)
                        }
                        avatarPreview
                        colorGrid
                        emojiGrid
                        earnedEmojiGrid
                        profileFields
                    }
                    .padding(.horizontal, AppDesignTokens.Spacing.standard)
                    .padding(.top, AppDesignTokens.Spacing.standard)
                    .padding(.bottom, AppDesignTokens.Spacing.spacious)
                }
            }
            .navigationTitle("프로필 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        session.cancel()
                        onCancel()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline.weight(.semibold))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("취소")
                    .glassEffect(in: Circle())
                    .buttonStyle(PressFeedbackButtonStyle())
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onConfirm(session.draft)
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.headline.weight(.bold))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("확인")
                    .tint(.accentColor)
                    .glassEffect(in: Circle())
                    .buttonStyle(PressFeedbackButtonStyle())
                }
            }
        }
    }

    private var identityBackground: Color {
        Color(profileHex: session.draft.backgroundColorHex) ?? .yellow
    }

    private var avatarPreview: some View {
        EmojiAvatarView(
            emoji: session.draft.avatarEmoji,
            backgroundColorHex: session.draft.backgroundColorHex,
            featuredRewardEmojiID: session.draft.featuredRewardEmojiID,
            size: 184
        )
        .overlay {
            Circle()
                .stroke(.white.opacity(0.9), lineWidth: 4)
                .padding(4)
        }
        .shadow(color: .black.opacity(0.16), radius: 16, y: 8)
        .accessibilityHint("색상, 대표 이모지, 대표 스티커를 선택하면 즉시 바뀝니다.")
        .animation(selectionAnimation, value: session.draft.avatarEmoji)
        .animation(selectionAnimation, value: session.draft.backgroundColorHex)
        .animation(selectionAnimation, value: session.draft.featuredRewardEmojiID)
    }

    private var colorGrid: some View {
        ProfileEditorSection(title: "배경색") {
            LazyVGrid(columns: colorSuggestionColumns, spacing: 12) {
                ForEach(ProfilePresets.backgroundColorHexes, id: \.self) { hex in
                    colorSwatch(for: hex)
                }
            }
        }
    }

    private var emojiGrid: some View {
        ProfileEditorSection(title: "대표 이모지") {
            LazyVGrid(columns: emojiSuggestionColumns, spacing: 12) {
                ForEach(ProfilePresets.avatarEmojis, id: \.self) { emoji in
                    let isSelected = session.draft.avatarEmoji == emoji

                    Button {
                        select {
                            session.draft.avatarEmoji = emoji
                        }
                    } label: {
                        Text(emoji)
                            .font(.system(size: emojiControlSize * 0.52))
                            .frame(width: emojiControlSize, height: emojiControlSize)
                            .background(.thinMaterial, in: Circle())
                            .overlay(Circle().stroke(isSelected ? Color.primary : .white.opacity(0.45), lineWidth: isSelected ? 3 : 1))
                            .overlay(alignment: .bottomTrailing) {
                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(Color.primary, .white)
                                        .offset(x: 2, y: 2)
                                }
                            }
                    }
                    .buttonStyle(PressFeedbackButtonStyle())
                    .frame(maxWidth: .infinity, minHeight: max(44, emojiControlSize))
                    .accessibilityLabel("대표 이모지 \(emoji)")
                    .accessibilityValue(isSelected ? "선택됨" : "선택 안 됨")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    private var earnedEmojiGrid: some View {
        ProfileEditorSection(title: "획득한 보상") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 12)], spacing: 12) {
                ForEach(ProfilePresets.earnedEmojiCatalog) { item in
                    let isEarned = ProfilePresets.isEligibleFeaturedReward(
                        item.id,
                        earnedRewardIDs: session.draft.earnedEmojiIDs
                    )
                    let isSelected = session.draft.featuredRewardEmojiID == item.id

                    Button {
                        select {
                            session.draft.featuredRewardEmojiID = isSelected ? nil : item.id
                        }
                    } label: {
                        VStack(spacing: 6) {
                        Text(item.emoji)
                            .font(.system(size: 28))
                        Text(item.title)
                            .font(.caption.weight(.medium))
                            .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 86)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(isEarned ? Color.accentColor.opacity(0.12) : Color(.secondarySystemBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(isSelected ? Color.primary : .clear, lineWidth: 2)
                        )
                        .overlay(alignment: .topTrailing) {
                            if isSelected {
                                Image(systemName: "star.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.yellow)
                                    .padding(8)
                            }
                        }
                    }
                    .buttonStyle(PressFeedbackButtonStyle())
                    .disabled(!isEarned)
                    .accessibilityLabel(isEarned ? "\(item.title) 대표 스티커" : "\(item.title) 미획득 스티커")
                    .accessibilityValue(isSelected ? "선택됨" : (isEarned ? "선택 안 됨" : "잠김"))
                    .accessibilityHint(isEarned ? "두 번 탭하여 대표 스티커로 선택" : "획득 후 선택할 수 있습니다.")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    private var profileFields: some View {
        ProfileEditorSection(title: "프로필") {
            VStack(spacing: 12) {
                TextField("이름", text: $session.draft.name)
                    .textInputAutocapitalization(.words)
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .onChange(of: session.draft.name) { _, newValue in
                        session.draft.name = String(newValue.prefix(ProfilePresets.editorNameLimit))
                    }

                TextField("한 줄 소개", text: $session.draft.introduction, axis: .vertical)
                    .lineLimit(3...5)
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .onChange(of: session.draft.introduction) { _, newValue in
                        session.draft.introduction = String(newValue.prefix(ProfilePresets.editorIntroductionLimit))
                    }
            }
        }
    }

    private func colorSwatch(for hex: String) -> some View {
        let isSelected = session.draft.backgroundColorHex == hex

        return Button {
            select {
                session.draft.backgroundColorHex = hex
            }
        } label: {
            Circle()
                .fill(Color(profileHex: hex) ?? .yellow)
                .frame(width: colorControlSize, height: colorControlSize)
                .overlay(alignment: .center) {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                    }
                }
                .overlay(Circle().stroke(isSelected ? .white : .white.opacity(0.45), lineWidth: isSelected ? 3 : 1))
                .shadow(color: isSelected ? .black.opacity(0.15) : .clear, radius: 4, y: 2)
        }
            .buttonStyle(PressFeedbackButtonStyle())
            .frame(maxWidth: .infinity, minHeight: max(44, colorControlSize))
            .accessibilityLabel("배경색 \(hex)")
            .accessibilityValue(isSelected ? "선택됨" : "선택 안 됨")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func select(_ update: () -> Void) {
        withAnimation(selectionAnimation, update)
    }

    private var selectionAnimation: Animation {
        reduceMotion
            ? .easeOut(duration: AppDesignTokens.Animation.quickDuration)
            : .snappy(duration: AppDesignTokens.Animation.quickDuration)
    }

    // Adaptive tracks the Dynamic Type-scaled circular control, preserving a
    // minimum 44pt hit target while allowing the number of columns to shrink.
    private var colorSuggestionColumns: [GridItem] {
        [GridItem(.adaptive(minimum: max(44, colorControlSize)), spacing: 12)]
    }

    private var emojiSuggestionColumns: [GridItem] {
        [GridItem(.adaptive(minimum: max(44, emojiControlSize)), spacing: 12)]
    }
}

private struct ProfileEditorSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Profile Editor") {
    ProfileEditorView(
        session: .constant(ProfileEditorSession(saved: .preview)),
        saveErrorMessage: nil,
        onCancel: {},
        onConfirm: { _ in }
    )
}
