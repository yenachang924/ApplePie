import SwiftUI

enum MapPinSelectionFeedbackPhase: Equatable, Sendable {
    case resting
    case pulse
}

struct MapPinPresentation: Equatable, Sendable {
    let visitCount: Int

    init(visitCount: Int) {
        self.visitCount = max(visitCount, 0)
    }

    var ringCount: Int {
        min(visitCount + 1, 3)
    }

    var badgeText: String? {
        guard visitCount > 0 else { return nil }
        return visitCount > 9 ? "9+" : "\(visitCount)"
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
        phase == .pulse ? -10 : 0
    }

    var rotationDegrees: Double {
        phase == .pulse ? 4 : 0
    }
}

struct PohangMapPinView: View {
    let isSelected: Bool
    let visitCount: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var feedback = MapPinSelectionFeedbackState()

    var body: some View {
        let presentation = MapPinPresentation(visitCount: visitCount)

        ZStack(alignment: .topTrailing) {
            ForEach(0..<presentation.ringCount, id: \.self) { index in
                Circle()
                    .fill(.white.opacity(0.32 - Double(index) * 0.08))
                    .frame(width: 58 - CGFloat(index * 8), height: 58 - CGFloat(index * 8))
                    .offset(y: -8)
            }

            MapPinStemShape()
                .fill(Color(profileHex: AppDesignTokens.Color.mapPinHex) ?? .red)
                .overlay {
                    MapPinStemShape()
                        .stroke(.white.opacity(0.92), lineWidth: isSelected ? 3 : 1.5)
                }
                .frame(width: 46, height: 60)
                .shadow(color: .black.opacity(0.22), radius: 4, y: 3)

            Image(systemName: "mappin.and.ellipse")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .offset(y: -9)

            if let badgeText = presentation.badgeText {
                Text(badgeText)
                    .font(.caption2.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .frame(minWidth: 22, minHeight: 22)
                    .background(.blue.gradient, in: Capsule())
                    .overlay(Capsule().stroke(.white, lineWidth: 1.5))
                    .offset(x: 7, y: -8)
            }
        }
        .frame(width: 64, height: 72)
        .contentShape(Rectangle())
        .scaleEffect(feedback.phase == .pulse ? 1.1 : 1)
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

private struct MapPinStemShape: Shape {
    func path(in rect: CGRect) -> Path {
        let centerX = rect.midX
        let circleDiameter = rect.width
        let circleRect = CGRect(
            x: rect.midX - circleDiameter / 2,
            y: rect.minY,
            width: circleDiameter,
            height: circleDiameter
        )

        var path = Path()
        path.addEllipse(in: circleRect)
        path.move(to: CGPoint(x: rect.minX + 8, y: rect.midY - 2))
        path.addLine(to: CGPoint(x: centerX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - 8, y: rect.midY - 2))
        path.closeSubpath()
        return path
    }
}
