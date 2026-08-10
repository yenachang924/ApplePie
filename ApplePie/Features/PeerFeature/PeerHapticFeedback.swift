import CoreHaptics
import UIKit

@MainActor
protocol PeerSuccessFeedback: AnyObject {
    func playSuccess()
}

@MainActor
final class PeerHapticFeedback: PeerSuccessFeedback {
    private var engine: CHHapticEngine?

    func playSuccess() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            playSystemFallback()
            return
        }

        do {
            let engine = try CHHapticEngine()
            engine.isAutoShutdownEnabled = true
            try engine.start()
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
                ],
                relativeTime: 0
            )
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
            self.engine = engine
        } catch {
            playSystemFallback()
        }
    }

    private func playSystemFallback() {
        let feedback = UINotificationFeedbackGenerator()
        feedback.prepare()
        feedback.notificationOccurred(.success)
    }
}
