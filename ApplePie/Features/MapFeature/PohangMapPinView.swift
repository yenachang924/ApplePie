import SwiftUI

struct PohangMapPinView: View {
    var body: some View {
        ZStack {
            Circle().fill(.white).frame(width: 32, height: 32)
            Circle().fill(.pink.gradient).frame(width: 26, height: 26)
            Image(systemName: "mappin")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
        }
        .frame(width: 44, height: 44)
        .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
    }
}
