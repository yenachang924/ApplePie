import SwiftUI

struct PlaceDetailSheet: View {
    let place: PohangPlaceCatalog.PlaceDefinition
    let recordVisit: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: AppDesignTokens.Spacing.standard) {
            HStack {
                Button(action: dismiss.callAsFunction) {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                        .background(.thinMaterial, in: Circle())
                }
                .buttonStyle(PressFeedbackButtonStyle())
                Spacer()
                VStack(spacing: 2) {
                    Text(place.name).font(.headline)
                    Text(place.category).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }

            VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.compact) {
                Text("소개").font(.headline)
                Text(place.description).font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            RewardVisual(place: place, size: 92)

            Button("방문 인증 하고 이모지 획득하기", action: recordVisit)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .padding(.vertical, 15)
                .foregroundStyle(.white)
                .background(Color.blue.opacity(0.82), in: Capsule())
                .buttonStyle(PressFeedbackButtonStyle())
        }
        .padding(AppDesignTokens.Spacing.standard)
        .presentationDetents([.height(AppDesignTokens.Sheet.expandedHeight), .large])
        .presentationDragIndicator(.visible)
    }
}
