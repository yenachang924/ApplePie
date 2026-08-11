import SwiftUI

struct PohangMapPinView: View {
    var body: some View {
        ZStack {
            Circle().fill(.white).frame(width: 52, height: 52)
            Circle().fill(.pink.gradient).frame(width: 44, height: 44)
            Image(systemName: "mappin")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
        }
        .shadow(color: .black.opacity(0.22), radius: 5, y: 3)
    }
}
