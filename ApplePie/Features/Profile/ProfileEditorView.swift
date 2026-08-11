import SwiftUI

struct ProfileEditorView: View {
    @Binding var session: ProfileEditorSession
    let onCancel: () -> Void
    let onConfirm: (LocalProfileDraft) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
                    .accessibilityHint("색상, 대표 이모지, 대표 스티커를 선택하면 즉시 바뀝니다.")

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
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        session.commit()
                        onConfirm(session.saved)
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.headline.weight(.bold))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("확인")
                    .tint(.accentColor)
                    .glassEffect(in: Circle())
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
                    let isSelected = session.draft.avatarEmoji == emoji

                    Button {
                        select {
                            session.draft.avatarEmoji = emoji
                        }
                    } label: {
                        Text(emoji)
                            .font(.system(size: 32))
                            .frame(width: 56, height: 56)
                            .background(isSelected ? Color.accentColor.opacity(0.14) : Color(.secondarySystemBackground), in: Circle())
                            .overlay(Circle().stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .accessibilityLabel("대표 이모지 \(emoji)")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    private var earnedEmojiGrid: some View {
        ProfileEditorSection(title: "획득한 보상") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 12)], spacing: 12) {
                ForEach(ProfilePresets.earnedEmojiCatalog) { item in
                    let isEarned = session.draft.earnedEmojiIDs.contains(item.id)

                    Button {
                        select {
                            session.draft.featuredRewardEmojiID = session.draft.featuredRewardEmojiID == item.id ? nil : item.id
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
                                .stroke(session.draft.featuredRewardEmojiID == item.id ? Color.accentColor : .clear, lineWidth: 2)
                        )
                        .overlay(alignment: .topTrailing) {
                            if session.draft.featuredRewardEmojiID == item.id {
                                Image(systemName: "star.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.yellow)
                                    .padding(8)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(!isEarned)
                    .accessibilityLabel(isEarned ? "\(item.title) 대표 스티커" : "\(item.title) 미획득 스티커")
                    .accessibilityAddTraits(session.draft.featuredRewardEmojiID == item.id ? .isSelected : [])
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
                .frame(width: 52, height: 52)
                .overlay(alignment: .center) {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                    }
                }
                .overlay(Circle().stroke(isSelected ? .white : .clear, lineWidth: 3))
                .shadow(color: isSelected ? .black.opacity(0.15) : .clear, radius: 4, y: 2)
        }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, minHeight: 52)
            .accessibilityLabel("배경색 \(hex)")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func select(_ update: () -> Void) {
        if reduceMotion {
            update()
        } else {
            withAnimation(.snappy(duration: AppDesignTokens.Animation.quickDuration), update)
        }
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
