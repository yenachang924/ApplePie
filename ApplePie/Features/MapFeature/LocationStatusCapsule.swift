import SwiftUI

enum LocationVisualPhase: Equatable, Sendable {
    case idle
    case checking
    case success
    case error

    static func resolve(
        locationState: MapLocationState,
        proximity: ProximityEvaluation
    ) -> LocationVisualPhase {
        switch locationState {
        case .requestingPermission:
            .checking
        case .denied, .unavailable, .failed:
            .error
        case .authorized:
            if case .eligible = proximity {
                .success
            } else if case .locationInaccurate = proximity {
                .error
            } else {
                .idle
            }
        case .idle:
            .idle
        }
    }

    var symbolName: String {
        switch self {
        case .idle: "location.fill"
        case .checking: "location.magnifyingglass"
        case .success: "checkmark.circle.fill"
        case .error: "exclamationmark.triangle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .idle, .checking: .primary
        case .success: .green
        case .error: .red
        }
    }
}

struct LocationStatusCapsule: View {
    let text: String
    let phase: LocationVisualPhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            if phase == .checking {
                ProgressView()
                    .controlSize(.small)
                    .tint(phase.tint)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: phase.symbolName)
                    .contentTransition(.symbolEffect(.replace))
            }

            Text(text)
                .contentTransition(.opacity)
        }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(phase.tint)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
            .animation(
                reduceMotion
                    ? .easeInOut(duration: AppDesignTokens.Animation.quickDuration)
                    : .spring(response: AppDesignTokens.Animation.standardDuration, dampingFraction: 0.82),
                value: phase
            )
            .animation(.easeInOut(duration: AppDesignTokens.Animation.quickDuration), value: text)
    }
}
