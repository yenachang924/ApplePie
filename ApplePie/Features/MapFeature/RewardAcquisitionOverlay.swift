import SwiftUI
import UIKit

struct RewardAcquisitionOverlay: View {
    let place: PohangPlaceCatalog.PlaceDefinition
    let dismiss: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    var body: some View {
        VStack(spacing: 18) {
            ZStack(alignment: .bottomTrailing) {
                RewardVisual(place: place, size: 126)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(.white, .green)
                    .accessibilityHidden(true)
            }
            Text("획득 완료!").font(.title3.weight(.bold))
            Text("\(place.name) 이모지를 획득했어요")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button(action: dismiss) {
                Text("확인")
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
            }
            .buttonStyle(PressFeedbackButtonStyle())
            .foregroundStyle(.white)
            .background(Color.blue, in: Capsule())
            .accessibilityLabel("획득 완료 확인")
        }
        .padding(28)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: AppDesignTokens.Radius.card))
        .shadow(radius: 20)
        .scaleEffect(reduceMotion ? 1 : (hasAppeared ? 1 : 0.86))
        .opacity(hasAppeared ? 1 : 0)
        .animation(
            reduceMotion ? .easeInOut(duration: AppDesignTokens.Animation.quickDuration) : .spring(response: 0.42, dampingFraction: 0.76),
            value: hasAppeared
        )
        .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
        .frame(maxWidth: 280)
        .onAppear {
            hasAppeared = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        .onDisappear { hasAppeared = false }
    }
}

struct RewardVisual: View {
    let place: PohangPlaceCatalog.PlaceDefinition
    let size: CGFloat

    @ViewBuilder
    var body: some View {
        if UIImage(named: place.rewardAssetName) != nil {
            Image(place.rewardAssetName)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .background(.thinMaterial, in: Circle())
                .clipShape(Circle())
                .accessibilityLabel("\(place.name) 보상 이미지")
        } else {
            Image(systemName: place.rewardFallbackSymbolName ?? "photo.badge.exclamationmark")
                .font(.system(size: size * 0.42))
                .foregroundStyle(.secondary)
                .frame(width: size, height: size)
                .background(.thinMaterial, in: Circle())
                .accessibilityLabel(
                    place.rewardFallbackSymbolName == nil
                        ? "\(place.name) 보상 이미지를 불러올 수 없어요"
                        : "\(place.name) 보상 심볼"
                )
        }
    }
}
