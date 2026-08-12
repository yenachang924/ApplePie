import Foundation

enum ProfilePresets {
    static let defaultDisplayName = "Pola"
    static let defaultIntroduction = "포항에서 좋아하는 순간을 모으고 있어요."
    static let defaultAvatarEmoji = "🐢"
    static let defaultBackgroundColorHex = "#FFD43B"
    static let defaultEarnedEmojiIDs = ["yeongildae-beach"]
    static let defaultFeaturedRewardEmojiID = "yeongildae-beach"
    static let peerCompatibilityHair = "short-bob"
    static let peerCompatibilityHeadband = "coral"

    /// One shared allow-list keeps profile editing and QR validation in sync.
    static let avatarEmojis = ["🐢", "🐶", "🐱", "🐰", "🦊", "🐼", "🐻", "🐸", "🐳", "🐝", "🦋", "🌿", "🌱", "🌵", "🌸", "🌷", "🍀", "🍎", "🌊", "⭐️", "🌅", "🫧", "🗺️", "✨"]
    static let backgroundColorHexes = ["#FFD43B", "#FF9F80", "#80D9B5", "#B3A1F2", "#8DD7F7", "#FF7A90"]

    static let earnedEmojiCatalog: [EarnedEmojiPreset] = [
        EarnedEmojiPreset(id: "naeyeonsan-12-falls", emoji: "💧", title: "내연산 12폭포"),
        EarnedEmojiPreset(id: "guryongpo-japanese-house-street", emoji: "🏯", title: "구룡포 가옥거리"),
        EarnedEmojiPreset(id: "homigot-sunrise", emoji: "🌅", title: "호미곶"),
        EarnedEmojiPreset(id: "yeongildae-beach", emoji: "🌊", title: "영일대"),
        EarnedEmojiPreset(id: "posco-history-museum", emoji: "🏭", title: "포스코역사관"),
        EarnedEmojiPreset(id: "jukdo-market", emoji: "🦀", title: "죽도시장"),
        EarnedEmojiPreset(id: "pohang-canal", emoji: "🚲", title: "포항운하"),
        EarnedEmojiPreset(id: "academy-postech-cbl", emoji: "🎓", title: "Apple Developer Academy @ POSTECH")
    ]

    static let supportedRewardEmojiIDs = Set(earnedEmojiCatalog.map(\.id))

    static let sampleFriendCards: [ProfileFriendCard] = [
        ProfileFriendCard(
            nickname: "Mina",
            introduction: "바다 냄새 나는 산책을 제일 좋아해요.",
            avatarEmoji: "🐳",
            backgroundColorHex: "#8DD7F7",
            earnedEmojiIDs: ["yeongildae-beach", "homigot-sunrise"],
            featuredRewardEmojiID: "yeongildae-beach"
        ),
        ProfileFriendCard(
            nickname: "Jun",
            introduction: "시장 골목 사진을 모으는 중입니다.",
            avatarEmoji: "🦊",
            backgroundColorHex: "#FF9F80",
            earnedEmojiIDs: ["guryongpo-japanese-house-street"],
            featuredRewardEmojiID: "guryongpo-japanese-house-street"
        ),
        ProfileFriendCard(
            nickname: "Hana",
            introduction: "다음엔 내연산 12폭포까지 같이 가요.",
            avatarEmoji: "🐰",
            backgroundColorHex: "#B3A1F2",
            earnedEmojiIDs: ["naeyeonsan-12-falls", "posco-history-museum"],
            featuredRewardEmojiID: "naeyeonsan-12-falls"
        )
    ]

    static let editorNameLimit = 30
    static let editorIntroductionLimit = 120
    static let emptyFriendCardTitle = "아직 교환한 카드가 없어요"
    static let emptyFriendCardMessage = "파란 버튼으로 첫 QR 교환을 시작해 보세요."

    static func isEligibleFeaturedReward(_ rewardID: String, earnedRewardIDs: [String]) -> Bool {
        earnedRewardIDs.contains(rewardID)
    }

    static func normalizedFeaturedRewardID(_ rewardID: String?, earnedRewardIDs: [String]) -> String? {
        guard let rewardID, isEligibleFeaturedReward(rewardID, earnedRewardIDs: earnedRewardIDs) else {
            return nil
        }
        return rewardID
    }
}

struct EarnedEmojiPreset: Identifiable, Equatable {
    let id: String
    let emoji: String
    let title: String
}
