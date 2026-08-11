import SwiftUI

struct LocationStatusCapsule: View {
    let text: String
    let isEligible: Bool

    var body: some View {
        Label(text, systemImage: isEligible ? "checkmark.circle.fill" : "location.fill")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(isEligible ? .green : .primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
    }
}
