import SwiftUI

enum MapPinSelectionFeedbackPhase: Equatable, Sendable {
    case resting
    case pulse
}

struct MapPinPresentation: Equatable, Sendable {
    let visitCount: Int

    let assetName = "pohang-place-pin"
    let visualSize: CGFloat = 42
    let minimumHitTarget: CGFloat = 44

    init(visitCount: Int) {
        self.visitCount = max(visitCount, 0)
    }

    var ringCount: Int {
        0
    }

    var badgeText: String? {
        nil
    }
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

    var verticalOffset: CGFloat {
        0
    }

    var rotationDegrees: Double {
        0
    }

    func scale(isSelected: Bool, reduceMotion: Bool) -> CGFloat {
        guard isSelected else { return 1 }
        guard reduceMotion == false else { return 1 }
        return phase == .pulse ? 1.25 : 1.15
    }
}

struct PohangMapPinView: View {
    let isSelected: Bool
    let visitCount: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var feedback = MapPinSelectionFeedbackState()

    var body: some View {
        let presentation = MapPinPresentation(visitCount: visitCount)

        Image(presentation.assetName)
            .resizable()
            .scaledToFit()
            .frame(height: presentation.visualSize)
            .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
        .frame(
            minWidth: presentation.minimumHitTarget,
            minHeight: presentation.minimumHitTarget
        )
        .contentShape(Rectangle())
        .scaleEffect(feedback.scale(isSelected: isSelected, reduceMotion: reduceMotion))
        .rotationEffect(.degrees(feedback.rotationDegrees), anchor: .bottom)
        .offset(y: feedback.verticalOffset)
        .opacity(reduceMotion && !isSelected ? 0.86 : 1)
        .animation(
            reduceMotion
                ? .easeInOut(duration: AppDesignTokens.Animation.quickDuration)
                : .spring(response: 0.28, dampingFraction: 0.54),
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
