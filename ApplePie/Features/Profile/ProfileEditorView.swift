import SwiftUI

enum ProfileEditorConfiguration {
    static let backgroundHex = "#FFD43B"
    static let minimumHitTarget: CGFloat = 44
    static let recommendedEmojis = ["🐢", "🌊", "🌅", "🍎", "⭐️", "🫧", "🗺️", "✨", "🥕", "👀", "🙏", "💚", "🌸", "🎂", "🍏", "🦆", "☁️", "🎉", "👋", "💡", "♡", "⚽️", "🚗", "🚩"]
    static let searchPrompt = "이모지 검색"
}

struct ProfileEditorView: View {
    @Binding var session: ProfileEditorSession
    let saveErrorMessage: String?
    let onCancel: () -> Void
    let onConfirm: (LocalProfileDraft) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var searchText = ""
    @State private var showsEmojiSearch = false
    @ScaledMetric(relativeTo: .body) private var colorControlSize = 52
    @ScaledMetric(relativeTo: .title2) private var emojiControlSize = 88
    @ScaledMetric(relativeTo: .largeTitle) private var avatarPreviewSize = 320

    var body: some View {
        ZStack {
            identityBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                ScrollView {
                    VStack(spacing: 24) {
                        if let saveErrorMessage { errorBanner(saveErrorMessage) }
                        avatarPreview
                        editorControls
                        if showsEmojiSearch {
                            emojiGrid
                        } else {
                            suggestionGrid
                            earnedEmojiGrid
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
            }
        }
    }

    private var topBar: some View {
        HStack {
            Button("취소") {
                session.cancel()
                onCancel()
            }
            .font(.body)
            .frame(minWidth: ProfileEditorConfiguration.minimumHitTarget, minHeight: ProfileEditorConfiguration.minimumHitTarget)
            .accessibilityLabel("취소")
            Spacer()
            Spacer().frame(width: 44)
            Spacer()
            Button("선택") { onConfirm(session.draft) }
                .font(.body.weight(.semibold))
                .frame(minWidth: ProfileEditorConfiguration.minimumHitTarget, minHeight: ProfileEditorConfiguration.minimumHitTarget)
                .accessibilityLabel("선택")
        }
        .foregroundStyle(.black)
    }

    private func errorBanner(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline.weight(.semibold)).foregroundStyle(.red)
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 16))
            .accessibilityLabel(message)
    }

    private var identityBackground: Color {
        Color(profileHex: session.draft.backgroundColorHex) ?? .yellow
    }

    private var avatarPreview: some View {
        EmojiAvatarView(
            emoji: session.draft.avatarEmoji,
            backgroundColorHex: session.draft.backgroundColorHex,
            featuredRewardEmojiID: session.draft.featuredRewardEmojiID,
            size: avatarPreviewSize
        )
        .overlay {
            Circle()
                .stroke(.white.opacity(0.9), lineWidth: 4)
                .padding(4)
        }
        .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
        .padding(.vertical, 12)
        .accessibilityHint("색상, 대표 이모지, 대표 스티커를 선택하면 즉시 바뀝니다.")
        .animation(selectionAnimation, value: session.draft.avatarEmoji)
        .animation(selectionAnimation, value: session.draft.backgroundColorHex)
        .animation(selectionAnimation, value: session.draft.featuredRewardEmojiID)
    }

    private var editorControls: some View {
        HStack(spacing: 12) {
            Button { select { showsEmojiSearch = true } } label: {
                Image(systemName: "face.smiling").frame(width: 78, height: 44)
            }
            Button { select { showsEmojiSearch = false } } label: {
                Image(systemName: "paintpalette.fill").frame(width: 78, height: 44)
            }
        }
        .font(.title3).foregroundStyle(.white)
        .buttonStyle(ProfileEditorPillStyle())
    }

    private var suggestionGrid: some View {
        ProfileEditorSection(title: "제안") {
            LazyVGrid(columns: suggestionColumns, spacing: 14) {
                ForEach(ProfilePresets.backgroundColorHexes, id: \.self) { hex in
                    Button {
                        select { session.draft.backgroundColorHex = hex }
                    } label: {
                        EmojiAvatarView(
                            emoji: session.draft.avatarEmoji,
                            backgroundColorHex: hex,
                            featuredRewardEmojiID: nil,
                            size: 76
                        )
                        .overlay {
                            Circle().stroke(
                                session.draft.backgroundColorHex == hex ? .white : .clear,
                                lineWidth: 3
                            )
                        }
                    }
                    .buttonStyle(PressFeedbackButtonStyle())
                    .accessibilityLabel("아바타 배경색 \(hex)")
                }
            }
        }
    }

    private var emojiGrid: some View {
        ProfileEditorSection(title: "대표 이모지") {
            if showsEmojiSearch {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                    TextField(ProfileEditorConfiguration.searchPrompt, text: $searchText)
                        .textInputAutocapitalization(.never)
                    if !searchText.isEmpty { Button("지우기") { searchText = "" }.font(.caption) }
                }
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(.white.opacity(0.75), in: Capsule())
                .foregroundStyle(.black.opacity(0.65))
                .accessibilityLabel(ProfileEditorConfiguration.searchPrompt)
            }
            LazyVGrid(columns: emojiSuggestionColumns, spacing: 12) {
                ForEach(filteredEmojis, id: \.self) { emoji in
                    let isSelected = session.draft.avatarEmoji == emoji

                    Button {
                        select {
                            session.draft.avatarEmoji = emoji
                        }
                    } label: {
                        Text(emoji)
                            .font(.system(size: emojiControlSize * 0.52))
                            .frame(width: emojiControlSize, height: emojiControlSize)
                            .background(.white.opacity(isSelected ? 0.9 : 0.55), in: Circle())
                            .overlay(Circle().stroke(isSelected ? Color.black : .clear, lineWidth: isSelected ? 3 : 1))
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
            .frame(minWidth: max(44, colorControlSize), minHeight: max(44, colorControlSize))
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
    private var suggestionColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(minimum: 44), spacing: 14), count: 4)
    }

    private var emojiSuggestionColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(minimum: 44), spacing: 12), count: 4)
    }

    private var filteredEmojis: [String] {
        let all = ProfileEditorConfiguration.recommendedEmojis
        guard !searchText.isEmpty else { return all }
        return all.filter { $0.localizedCaseInsensitiveContains(searchText) }
    }
}

private struct ProfileEditorPillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.brown.opacity(configuration.isPressed ? 0.72 : 0.92), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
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
