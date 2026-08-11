import Foundation

/// Learner-editable values shared by the Hi-Fi feature views.
enum AppDesignTokens {
    enum Color {
        static let accentHex = "#007AFF"
        static let avatarDefaultHex = "#FFD43B"
        static let mapPinHex = "#FF6B35"
        static let surfaceHex = "#FFFFFF"
    }

    enum Spacing {
        static let compact: CGFloat = 8
        static let standard: CGFloat = 16
        static let spacious: CGFloat = 24
    }

    enum Radius {
        static let card: CGFloat = 24
        static let control: CGFloat = 22
        static let avatar: CGFloat = 999
    }

    enum Sheet {
        static let compactHeight: CGFloat = 148
        static let expandedHeight: CGFloat = 520
    }

    enum Animation {
        static let quickDuration: TimeInterval = 0.2
        static let standardDuration: TimeInterval = 0.35
    }

    enum Sticker {
        static let overlayScale: CGFloat = 0.22
        static let overlayOffsetX: CGFloat = 0.16
        static let overlayOffsetY: CGFloat = -0.16
    }
}
