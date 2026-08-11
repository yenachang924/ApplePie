import SwiftUI

struct EmojiAvatarView: View {
    let emoji: String
    let backgroundColorHex: String
    let featuredRewardEmojiID: String?
    let size: CGFloat

    var featuredSticker: EarnedEmojiPreset? {
        guard let featuredRewardEmojiID else { return nil }
        return ProfilePresets.earnedEmojiCatalog.first { $0.id == featuredRewardEmojiID }
    }

    var body: some View {
        Circle()
            .fill(backgroundGradient)
            .overlay(alignment: .center) {
                Text(emoji)
                    .font(.system(size: size * 0.44))
            }
            .overlay(alignment: .topTrailing) {
                if let sticker = featuredSticker {
                    Text(sticker.emoji)
                        .font(.system(size: size * AppDesignTokens.Sticker.overlayScale))
                        .padding(size * 0.08)
                        .background(.ultraThinMaterial, in: Circle())
                        .offset(
                            x: size * AppDesignTokens.Sticker.overlayOffsetX,
                            y: size * AppDesignTokens.Sticker.overlayOffsetY
                        )
                }
            }
            .frame(width: size, height: size)
            .accessibilityLabel("\(emoji) 프로필 아바타")
            .accessibilityValue(featuredSticker.map { "대표 스티커 \($0.title)" } ?? "대표 스티커 없음")
    }

    private var backgroundGradient: LinearGradient {
        let baseColor = Color(profileHex: backgroundColorHex) ?? Color.yellow
        return LinearGradient(
            colors: [baseColor.opacity(0.95), baseColor.mix(with: .white, amount: 0.32)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

extension Color {
    init?(profileHex: String) {
        let sanitized = profileHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard sanitized.count == 6, let value = Int(sanitized, radix: 16) else { return nil }

        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self.init(red: red, green: green, blue: blue)
    }

    func mix(with color: Color, amount: Double) -> Color {
        let source = UIColor(self)
        let target = UIColor(color)

        var sourceRed: CGFloat = .zero
        var sourceGreen: CGFloat = .zero
        var sourceBlue: CGFloat = .zero
        var sourceAlpha: CGFloat = .zero
        var targetRed: CGFloat = .zero
        var targetGreen: CGFloat = .zero
        var targetBlue: CGFloat = .zero
        var targetAlpha: CGFloat = .zero

        guard source.getRed(&sourceRed, green: &sourceGreen, blue: &sourceBlue, alpha: &sourceAlpha),
              target.getRed(&targetRed, green: &targetGreen, blue: &targetBlue, alpha: &targetAlpha) else {
            return self
        }

        let ratio = max(0, min(1, amount))
        return Color(
            red: Double(sourceRed + (targetRed - sourceRed) * ratio),
            green: Double(sourceGreen + (targetGreen - sourceGreen) * ratio),
            blue: Double(sourceBlue + (targetBlue - sourceBlue) * ratio)
        )
    }
}
