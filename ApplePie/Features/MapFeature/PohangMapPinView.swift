import SwiftUI

enum MapPinSelectionFeedbackPhase: Equatable, Sendable {
    case resting
    case pulse
}

struct MapPinSelectionFeedbackState: Equatable, Sendable {
    private(set) var phase: MapPinSelectionFeedbackPhase = .resting

    mutating func updateSelection(isSelected: Bool, reduceMotion: Bool) {
        guard isSelected, reduceMotion == false else {
            finishPulse()
            return
        }

        phase = .pulse
    }

    mutating func finishPulse() {
        phase = .resting
    }
}

struct PohangMapPinView: View {
    let isSelected: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var feedback = MapPinSelectionFeedbackState()

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white, lineWidth: isSelected ? 3 : 0)
                .frame(width: 38, height: 38)
            Circle().fill(.white).frame(width: 32, height: 32)
            Circle().fill(.pink.gradient).frame(width: 26, height: 26)
            Image(systemName: "mappin")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
        }
        .frame(width: 44, height: 44)
        .scaleEffect(feedback.phase == .pulse ? 1.14 : 1)
        .opacity(reduceMotion && !isSelected ? 0.86 : 1)
        .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
        .animation(
            reduceMotion
                ? .easeInOut(duration: AppDesignTokens.Animation.quickDuration)
                : .spring(response: 0.24, dampingFraction: 0.52),
            value: feedback.phase
        )
        .animation(.easeInOut(duration: AppDesignTokens.Animation.quickDuration), value: isSelected)
        .task(id: isSelected) {
            feedback.updateSelection(isSelected: isSelected, reduceMotion: reduceMotion)
            guard feedback.phase == .pulse else { return }

            try? await Task.sleep(for: .milliseconds(420))
            guard !Task.isCancelled else { return }
            feedback.finishPulse()
        }
    }
}
