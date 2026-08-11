import SwiftUI

struct PlaceDetailSheet: View {
    let place: PohangPlaceCatalog.PlaceDefinition
    let visitActionState: PlaceVisitActionState
    let recordVisit: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.standard) {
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

            RewardVisual(place: place, size: 184)
                .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.compact) {
                Text(place.category.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(place.name)
                    .font(.title2.weight(.bold))
                Text(place.description).font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            PlaceVisitStatusCapsule(state: visitActionState)

            Button(action: recordVisit) {
                Label(visitActionState.actionTitle, systemImage: visitActionState.symbolName)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 52)
            }
                .foregroundStyle(.white)
                .background(visitActionState.tint, in: Capsule())
                .frame(maxWidth: .infinity)
                .buttonStyle(PressFeedbackButtonStyle())
                .disabled(!visitActionState.isRecordEnabled)
                .accessibilityLabel(visitActionState.accessibilityLabel)
            }
        }
        .padding(AppDesignTokens.Spacing.standard)
        .presentationDetents([.height(AppDesignTokens.Sheet.expandedHeight), .large])
        .presentationDragIndicator(.visible)
    }
}

enum PlaceVisitActionState: Equatable {
    case idle
    case checking
    case outside
    case eligible
    case saving
    case saved
    case error

    static func resolve(locationState: MapLocationState, proximity: ProximityEvaluation) -> Self {
        switch locationState {
        case .requestingPermission:
            .checking
        case .denied, .unavailable, .failed:
            .error
        case .authorized:
            switch proximity {
            case .eligible: .eligible
            case .outsideRadius: .outside
            case .locationUnavailable: .idle
            }
        case .idle:
            .idle
        }
    }

    var actionTitle: String {
        switch self {
        case .idle: "GPS 위치를 확인해 주세요"
        case .checking: "GPS 위치 확인 중"
        case .outside: "100m 안으로 이동해 주세요"
        case .eligible: "방문 인증하고 보상 받기"
        case .saving: "방문 기록 저장 중"
        case .saved: "방문이 저장됐어요"
        case .error: "방문 기록을 다시 시도해 주세요"
        }
    }

    var statusText: String {
        switch self {
        case .idle: "GPS를 켜고 현재 위치를 확인해 주세요"
        case .checking: "현재 위치를 확인하고 있어요"
        case .outside: "장소 반경 100m 안에서 인증할 수 있어요"
        case .eligible: "방문 인증이 가능해요"
        case .saving: "방문 기록을 안전하게 저장하고 있어요"
        case .saved: "방문 기록이 저장됐어요"
        case .error: "저장하지 못했어요. 다시 시도해 주세요"
        }
    }

    var symbolName: String {
        switch self {
        case .idle: "location.fill"
        case .checking: "location.magnifyingglass"
        case .outside: "figure.walk"
        case .eligible, .saved: "checkmark.circle.fill"
        case .saving: "arrow.triangle.2.circlepath"
        case .error: "exclamationmark.triangle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .eligible, .saved: .green
        case .outside: .orange
        case .error: .red
        case .idle, .checking, .saving: .blue
        }
    }

    var isRecordEnabled: Bool {
        self == .eligible || self == .error
    }

    var accessibilityLabel: String { "\(actionTitle). \(statusText)" }
}

private struct PlaceVisitStatusCapsule: View {
    let state: PlaceVisitActionState

    var body: some View {
        HStack(spacing: 8) {
            if state == .checking || state == .saving {
                ProgressView()
                    .controlSize(.small)
                    .tint(state.tint)
            } else {
                Image(systemName: state.symbolName)
            }
            Text(state.statusText)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(state.tint)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}
