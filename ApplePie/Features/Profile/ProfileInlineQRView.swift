import SwiftUI

@MainActor
@Observable
final class ProfileInlineQRState {
    private(set) var payload: QRCardPayload
    private(set) var viewModel: QRExchangeViewModel

    init(payload: QRCardPayload) {
        self.payload = payload
        self.viewModel = QRExchangeViewModel(
            localPayload: payload,
            onSaveFriendCard: { _ in }
        )
    }

    func updatePayload(_ payload: QRCardPayload) {
        guard self.payload != payload else { return }
        self.payload = payload
        viewModel = QRExchangeViewModel(
            localPayload: payload,
            onSaveFriendCard: { _ in }
        )
    }
}

struct ProfileInlineQRView: View {
    let payload: QRCardPayload
    let onScan: () -> Void
    @State private var state: ProfileInlineQRState

    init(payload: QRCardPayload, onScan: @escaping () -> Void) {
        self.payload = payload
        self.onScan = onScan
        _state = State(initialValue: ProfileInlineQRState(payload: payload))
    }

    var body: some View {
        VStack(spacing: 16) {
            QRExchangeStatusCapsule(
                state: state.viewModel.qrGenerationVisualState,
                text: qrGenerationStatusText
            )

            if let image = state.viewModel.qrImage {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 220)
                    .padding(20)
                    .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            } else if state.viewModel.qrGenerationVisualState == .checking {
                ProgressView("QR 카드를 만들고 있어요")
                    .frame(maxWidth: .infinity, minHeight: 220)
            } else {
                ContentUnavailableView(
                    "QR을 만들지 못했어요",
                    systemImage: "qrcode",
                    description: Text(state.viewModel.qrGenerationErrorMessage ?? "잠시 후 다시 시도해 주세요.")
                )
            }

            Button(action: onScan) {
                Label("친구 QR 스캔", systemImage: "qrcode.viewfinder")
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
            }
            .foregroundStyle(.white)
            .background(Color.accentColor, in: Capsule())
            .buttonStyle(PressFeedbackButtonStyle())
            .accessibilityLabel("친구 QR 스캔")
        }
        .padding(16)
        .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .glassEffect(in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .task { state.viewModel.generateQRCode() }
        .onChange(of: payload) { _, newPayload in
            state.updatePayload(newPayload)
            state.viewModel.generateQRCode()
        }
    }

    private var qrGenerationStatusText: String {
        switch state.viewModel.qrGenerationVisualState {
        case .checking: "QR 카드를 만들고 있어요"
        case .success: "QR 카드가 준비됐어요"
        case .error: "QR 카드 생성에 문제가 있어요"
        }
    }
}
