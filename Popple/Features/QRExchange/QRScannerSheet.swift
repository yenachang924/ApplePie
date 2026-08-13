import SwiftUI

enum QRScannerResultTransitionPolicy {
    enum ContentTransition: Equatable {
        case opacity
        case moveAndOpacity
    }

    static func transition(reduceMotion: Bool) -> ContentTransition {
        reduceMotion ? .opacity : .moveAndOpacity
    }

    static func usesAnimation(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }
}

struct QRScannerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel: QRExchangeViewModel
    let onDismiss: () -> Void

    init(
        onSaveFriendCard: @escaping (QRCardPayload) throws -> Void,
        onDismiss: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: QRExchangeViewModel(onSaveFriendCard: onSaveFriendCard))
        self.onDismiss = onDismiss
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                QRExchangeStatusCapsule(state: viewModel.scannerVisualState, text: scannerStatusText)

                Group {
                    if let pendingPayload = viewModel.pendingScannedPayload {
                        scannedProfileCard(payload: pendingPayload)

                        Button {
                            viewModel.confirmSave()
                            if viewModel.didSaveFriend {
                                close()
                            }
                        } label: {
                            if viewModel.isSavingFriend {
                                ProgressView().frame(maxWidth: .infinity)
                            } else {
                                Text(QRExchangeCopy.addFriendButtonTitle).frame(maxWidth: .infinity)
                            }
                        }
                        .frame(minHeight: 48)
                        .foregroundStyle(.white)
                        .background(Color.accentColor, in: Capsule())
                        .buttonStyle(PressFeedbackButtonStyle())
                        .disabled(viewModel.isSavingFriend)

                        if viewModel.didSaveFriend {
                            Button("완료", action: close)
                                .frame(minHeight: 44)
                        }
                    } else {
                        QRScannerView(
                            screenState: $viewModel.scannerScreenState,
                            onResult: viewModel.handleScanResult,
                            onCancel: close
                        )
                    }
                }
                .transition(scannerResultTransition)
            }
            .padding(20)
            .navigationTitle(QRExchangeCopy.scannerNavigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기", action: close)
                }
            }
        }
        .animation(
            QRScannerResultTransitionPolicy.usesAnimation(reduceMotion: reduceMotion)
                ? .snappy(duration: AppDesignTokens.Animation.standardDuration)
                : nil,
            value: viewModel.pendingScannedPayload
        )
    }

    private var scannerStatusText: String {
        if let successMessage = viewModel.successMessage { return successMessage }
        if let errorMessage = viewModel.scanErrorMessage { return errorMessage }
        if viewModel.pendingScannedPayload != nil { return "QR을 확인했어요. 친구 카드를 저장해 주세요." }
        return "카메라로 친구 QR을 확인하고 있어요"
    }

    private var scannerResultTransition: AnyTransition {
        switch QRScannerResultTransitionPolicy.transition(reduceMotion: reduceMotion) {
        case .opacity:
            .opacity
        case .moveAndOpacity:
            .move(edge: .bottom).combined(with: .opacity)
        }
    }

    private func scannedProfileCard(payload: QRCardPayload) -> some View {
        HStack(spacing: 12) {
            EmojiAvatarView(
                emoji: payload.avatarEmoji,
                backgroundColorHex: payload.backgroundColorHex,
                featuredRewardEmojiID: payload.featuredRewardEmojiID,
                size: 64
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(payload.nickname).font(.title3.weight(.semibold))
                Text(payload.introduction).font(.subheadline).foregroundStyle(.secondary).lineLimit(3)
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func close() {
        onDismiss()
        dismiss()
    }
}
