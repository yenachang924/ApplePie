import SwiftUI

struct ProfileCardListView: View {
    let profile: LocalProfileDraft
    let friendCards: [ProfileFriendCard]

    var body: some View {
        VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.standard) {
            LocalProfileHeroCard(draft: profile)

            Text("친구 카드")
                .font(.title3.weight(.bold))

            if friendCards.isEmpty {
                ContentUnavailableView(
                    ProfilePresets.emptyFriendCardTitle,
                    systemImage: "person.crop.circle.badge.plus",
                    description: Text(ProfilePresets.emptyFriendCardMessage)
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppDesignTokens.Spacing.spacious)
            } else {
                ForEach(friendCards) { friend in
                    FriendProfileCard(friend: friend)
                }
            }
        }
    }
}

private struct LocalProfileHeroCard: View {
    let draft: LocalProfileDraft

    var body: some View {
        HStack(spacing: AppDesignTokens.Spacing.standard) {
            EmojiAvatarView(
                emoji: draft.avatarEmoji,
                backgroundColorHex: draft.backgroundColorHex,
                featuredRewardEmojiID: draft.featuredRewardEmojiID,
                size: 88
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(draft.name)
                    .font(.title3.weight(.bold))
                Text(draft.introduction)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                EarnedEmojiBadgeRow(earnedEmojiIDs: draft.earnedEmojiIDs)
            }

            Spacer(minLength: 0)
        }
        .padding(AppDesignTokens.Spacing.standard)
        .profileCardSurface()
    }
}

private struct FriendProfileCard: View {
    let friend: ProfileFriendCard

    var body: some View {
        HStack(spacing: AppDesignTokens.Spacing.standard) {
            EmojiAvatarView(
                emoji: friend.avatarEmoji,
                backgroundColorHex: friend.backgroundColorHex,
                featuredRewardEmojiID: friend.featuredRewardEmojiID,
                size: 72
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(friend.nickname)
                    .font(.headline)
                Text(friend.introduction)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                EarnedEmojiBadgeRow(earnedEmojiIDs: friend.earnedEmojiIDs)
            }

            Spacer(minLength: 0)
        }
        .padding(AppDesignTokens.Spacing.standard)
        .profileCardSurface()
    }
}

struct EarnedEmojiBadgeRow: View {
    let earnedEmojiIDs: [String]

    private var earnedEmojis: [EarnedEmojiPreset] {
        ProfilePresets.earnedEmojiCatalog.filter { earnedEmojiIDs.contains($0.id) }
    }

    var body: some View {
        if earnedEmojis.isEmpty {
            Text("아직 획득한 이모지가 없어요")
                .font(.caption)
                .foregroundStyle(.tertiary)
        } else {
            HStack(spacing: 8) {
                ForEach(earnedEmojis.prefix(4)) { item in
                    Text(item.emoji)
                        .font(.title3)
                        .accessibilityLabel(item.title)
                }
            }
        }
    }
}

extension View {
    @ViewBuilder
    func profileCardSurface() -> some View {
        if #available(iOS 26.0, *) {
            self
                .background(.white.opacity(0.20), in: RoundedRectangle(cornerRadius: AppDesignTokens.Radius.card, style: .continuous))
                .glassEffect(in: RoundedRectangle(cornerRadius: AppDesignTokens.Radius.card, style: .continuous))
        } else {
            self.background(.thinMaterial, in: RoundedRectangle(cornerRadius: AppDesignTokens.Radius.card, style: .continuous))
        }
    }
}
