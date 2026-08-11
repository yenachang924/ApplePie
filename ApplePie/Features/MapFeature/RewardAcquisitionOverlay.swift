import SwiftUI
import UIKit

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
            Image(systemName: "photo.badge.exclamationmark")
                .font(.system(size: size * 0.42))
                .foregroundStyle(.secondary)
                .frame(width: size, height: size)
                .background(.thinMaterial, in: Circle())
                .accessibilityLabel("\(place.name) 보상 이미지를 불러올 수 없어요")
        }
    }
}
