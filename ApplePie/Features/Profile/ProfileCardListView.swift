import SwiftUI

struct ProfileCardListView: View {
    let friendList: ProfileFriendList

    var body: some View {
        VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.standard) {
            switch friendList.display {
            case .emptyState:
                ContentUnavailableView(
                    ProfilePresets.emptyFriendCardTitle,
                    systemImage: "person.crop.circle.badge.plus",
                    description: Text(ProfilePresets.emptyFriendCardMessage)
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppDesignTokens.Spacing.spacious)
            case let .rows(friendCards):
                ForEach(friendCards) { friend in
                    FriendProfileCard(friend: friend)
                }
            }
        }
    }
}

struct FriendProfileCard: View {
    let friend: ProfileFriendCard

    var body: some View {
        HStack(spacing: 18) {
            EmojiAvatarView(
                emoji: friend.avatarEmoji,
                backgroundColorHex: friend.backgroundColorHex,
                featuredRewardEmojiID: nil,
                size: 84
            )

            VStack(alignment: .leading, spacing: 5) {
                Text(friend.nickname)
                    .font(.title2.weight(.bold))
                Text(friend.introduction)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
        .frame(minHeight: 116)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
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
