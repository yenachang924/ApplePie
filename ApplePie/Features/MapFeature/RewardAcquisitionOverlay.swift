import SwiftUI

struct RewardAcquisitionOverlay: View {
    let place: PohangPlaceCatalog.PlaceDefinition
    let dismiss: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 42))
                .foregroundStyle(.blue)
            Text("획득 완료!").font(.title3.weight(.bold))
            RewardVisual(place: place, size: 110)
            Text("\(place.name) 이모지를 획득했어요")
                .font(.subheadline)
            Button("확인", action: dismiss)
                .buttonStyle(.borderedProminent)
        }
        .padding(28)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: AppDesignTokens.Radius.card))
        .shadow(radius: 20)
        .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
        .frame(maxWidth: 280)
    }
}

struct RewardVisual: View {
    let place: PohangPlaceCatalog.PlaceDefinition
    let size: CGFloat

    private var emoji: String {
        switch place.rewardEmojiID {
        case "naeyeonsan-12-falls": "🏞️"
        case "homigot-sunrise": "🌅"
        case "yeongildae-beach": "🏖️"
        case "jukdo-market": "🦀"
        case "pohang-canal": "🛶"
        default: "🎁"
        }
    }

    var body: some View {
        Text(emoji)
            .font(.system(size: size * 0.7))
            .frame(width: size, height: size)
            .background(.thinMaterial, in: Circle())
            .accessibilityLabel("\(place.name) 보상 이모지")
    }
}
