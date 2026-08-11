import SwiftUI

struct ProfileEditorView: View {
    @Binding var session: ProfileEditorSession
    let onCancel: () -> Void
    let onConfirm: (LocalProfileDraft) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesignTokens.Spacing.spacious) {
                    EmojiAvatarView(
                        emoji: session.draft.avatarEmoji,
                        backgroundColorHex: session.draft.backgroundColorHex,
                        featuredRewardEmojiID: session.draft.featuredRewardEmojiID,
                        size: 156
                    )
                    .padding(.top, AppDesignTokens.Spacing.standard)

                    colorGrid
                    emojiGrid
                    earnedEmojiGrid
                    profileFields
                }
                .padding(.horizontal, AppDesignTokens.Spacing.standard)
                .padding(.bottom, AppDesignTokens.Spacing.spacious)
            }
            .navigationTitle("프로필 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("취소") {
                        session.cancel()
                        onCancel()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("확인") {
                        session.commit()
                        onConfirm(session.saved)
                    }
                }
            }
        }
    }

    private var colorGrid: some View {
        ProfileEditorSection(title: "배경색") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(ProfilePresets.backgroundColorHexes, id: \.self) { hex in
                    colorSwatch(for: hex)
                }
            }
        }
    }

    private var emojiGrid: some View {
        ProfileEditorSection(title: "대표 이모지") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                ForEach(ProfilePresets.avatarEmojis, id: \.self) { emoji in
                    Text(emoji)
                        .font(.system(size: 34))
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(session.draft.avatarEmoji == emoji ? Color.accentColor.opacity(0.14) : Color(.secondarySystemBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(session.draft.avatarEmoji == emoji ? Color.accentColor : .clear, lineWidth: 2)
                        )
                        .onTapGesture {
                            session.draft.avatarEmoji = emoji
                        }
                }
            }
        }
    }

    private var earnedEmojiGrid: some View {
        ProfileEditorSection(title: "획득한 보상") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 12)], spacing: 12) {
                ForEach(ProfilePresets.earnedEmojiCatalog) { item in
                    let isEarned = session.draft.earnedEmojiIDs.contains(item.id)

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
                            .stroke(isEarned ? Color.accentColor : Color.clear, lineWidth: 1.5)
                    )
                    .overlay(alignment: .topTrailing) {
                        if session.draft.featuredRewardEmojiID == item.id {
                            Image(systemName: "star.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.yellow)
                                .padding(8)
                        }
                    }
                    .onTapGesture {
                        guard isEarned else { return }
                        session.draft.featuredRewardEmojiID = session.draft.featuredRewardEmojiID == item.id ? nil : item.id
                    }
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

        return Circle()
            .fill(Color(profileHex: hex) ?? .yellow)
            .frame(height: 52)
            .overlay(alignment: .center) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                }
            }
            .onTapGesture {
                session.draft.backgroundColorHex = hex
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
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
        onCancel: {},
        onConfirm: { _ in }
    )
}
