import Observation
import SwiftUI
import UIKit

struct QRExchangeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: QRExchangeViewModel

    init(
        localPayload: QRCardPayload,
        onSaveFriendCard: @escaping (QRCardPayload) throws -> Void
    ) {
        _viewModel = State(initialValue: QRExchangeViewModel(localPayload: localPayload, onSaveFriendCard: onSaveFriendCard))
    }

    init(
        localDraft: LocalProfileDraft,
        profileID: UUID,
        updatedAt: Date = .now,
        onSaveFriendCard: @escaping (QRCardPayload) throws -> Void
    ) {
        self.init(
            localPayload: localDraft.qrCardPayload(profileID: profileID, updatedAt: updatedAt),
            onSaveFriendCard: onSaveFriendCard
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Picker("", selection: $viewModel.mode) {
                        ForEach(QRExchangeMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if viewModel.mode == .myQR {
                        myQRSection
                    } else {
                        scannerSection
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(QRExchangeCopy.navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var myQRSection: some View {
        VStack(spacing: 16) {
            profilePreviewCard(payload: viewModel.localPayload)

            Group {
                if let image = viewModel.qrImage {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 280)
                        .padding(20)
                        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                } else {
                    ContentUnavailableView(
                        "QR을 만들지 못했어요",
                        systemImage: "qrcode",
                        description: Text(viewModel.qrGenerationErrorMessage ?? "잠시 후 다시 시도해 주세요.")
                    )
                }
            }
        }
    }

    private var scannerSection: some View {
        VStack(spacing: 16) {
            if let successMessage = viewModel.successMessage {
                Label(successMessage, systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let errorMessage = viewModel.scanErrorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let pendingPayload = viewModel.pendingScannedPayload {
                VStack(spacing: 16) {
                    profilePreviewCard(payload: pendingPayload)

                    Button {
                        do {
                            try viewModel.confirmSave()
                        } catch {
                            viewModel.handleScanResult(.failure(.invalidPayload(error.localizedDescription)))
                        }
                    } label: {
                        if viewModel.isSavingFriend {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text(QRExchangeCopy.addFriendButtonTitle)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isSavingFriend)
                }
            } else {
                QRScannerView(
                    screenState: $viewModel.scannerScreenState,
                    onResult: viewModel.handleScanResult,
                    onCancel: viewModel.cancelScanner
                )
            }
        }
    }

    private func profilePreviewCard(payload: QRCardPayload) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(payload.avatarEmoji)
                    .font(.system(size: 42))
                    .frame(width: 64, height: 64)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color(hex: payload.backgroundColorHex, fallback: Color.yellow))
                    )
                    .overlay(alignment: .topTrailing) {
                        if let featuredRewardEmojiID = payload.featuredRewardEmojiID {
                            Text(emojiLabel(for: featuredRewardEmojiID))
                                .font(.title3)
                                .padding(6)
                                .background(.white.opacity(0.8), in: Circle())
                                .offset(x: 10, y: -10)
                        }
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(payload.nickname)
                        .font(.title3.weight(.semibold))

                    Text(payload.introduction)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }

            if !payload.earnedEmojiIDs.isEmpty {
                HStack(spacing: 8) {
                    ForEach(payload.earnedEmojiIDs, id: \.self) { rewardID in
                        Text(emojiLabel(for: rewardID))
                            .font(.title3)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.white.opacity(0.2), in: Capsule())
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(Color(hex: payload.backgroundColorHex, fallback: Color.yellow).gradient)
        )
    }

    private func emojiLabel(for rewardID: String) -> String {
        ProfilePresets.earnedEmojiCatalog.first(where: { $0.id == rewardID })?.emoji ?? "✨"
    }
}

@Observable
final class QRExchangeViewModel {
    let localPayload: QRCardPayload
    let qrImage: UIImage?
    let qrGenerationErrorMessage: String?

    var mode: QRExchangeMode = .myQR {
        didSet {
            if oldValue != mode {
                scanErrorMessage = nil
                successMessage = nil
                scannerScreenState = .checking
                if mode == .scanFriendQR {
                    didSaveFriend = false
                }
            }
        }
    }
    var pendingScannedPayload: QRCardPayload?
    var scanErrorMessage: String?
    var successMessage: String?
    var didSaveFriend = false
    var isSavingFriend = false
    var scannerScreenState: QRScannerScreenState = .checking

    private let onSaveFriendCard: (QRCardPayload) throws -> Void

    init(
        localPayload: QRCardPayload,
        onSaveFriendCard: @escaping (QRCardPayload) throws -> Void
    ) {
        self.localPayload = localPayload
        self.onSaveFriendCard = onSaveFriendCard

        do {
            self.qrImage = try QRCodeImageGenerator.makeImage(from: localPayload)
            self.qrGenerationErrorMessage = nil
        } catch {
            self.qrImage = nil
            self.qrGenerationErrorMessage = error.localizedDescription
        }
    }

    func handleScanResult(_ result: Result<QRCardPayload, QRScannerError>) {
        switch result {
        case .success(let payload):
            pendingScannedPayload = payload
            scanErrorMessage = nil
            successMessage = nil
            mode = .scanFriendQR
        case .failure(let error):
            handleScannerScreenState(for: error)
            scanErrorMessage = error.localizedDescription
            successMessage = nil
        }
    }

    func handleScannerScreenState(_ state: QRScannerScreenState) {
        scannerScreenState = state
    }

    func cancelScanner() {
        pendingScannedPayload = nil
        scanErrorMessage = nil
        successMessage = nil
        scannerScreenState = .checking
        mode = .myQR
    }

    func confirmSave() throws {
        guard let payload = pendingScannedPayload else { return }

        isSavingFriend = true
        defer { isSavingFriend = false }

        try onSaveFriendCard(payload)
        pendingScannedPayload = nil
        scanErrorMessage = nil
        didSaveFriend = true
        successMessage = QRExchangeCopy.savedFriendMessage
    }

    private func handleScannerScreenState(for error: QRScannerError) {
        switch error {
        case .cameraPermissionDenied:
            scannerScreenState = .denied
        case .scannerUnavailable:
            scannerScreenState = .scannerUnavailable
        case .unsupportedDevice:
            scannerScreenState = .unsupportedDevice
        case .invalidPayload:
            break
        }
    }
}

enum QRExchangeMode: String, CaseIterable, Identifiable {
    case myQR
    case scanFriendQR

    var id: String { rawValue }

    var title: String {
        switch self {
        case .myQR:
            "내 QR"
        case .scanFriendQR:
            "친구 QR 스캔"
        }
    }
}

private enum QRExchangeCopy {
    static let addFriendButtonTitle = "친구로 추가"
    static let navigationTitle = "QR 카드 교환"
    static let savedFriendMessage = "친구 카드를 저장했어요."
}

private extension Color {
    init(hex: String, fallback: Color) {
        let sanitized = hex.replacingOccurrences(of: "#", with: "")
        guard sanitized.count == 6, let value = UInt64(sanitized, radix: 16) else {
            self = fallback
            return
        }

        self = Color(
            red: Double((value & 0xFF0000) >> 16) / 255,
            green: Double((value & 0x00FF00) >> 8) / 255,
            blue: Double(value & 0x0000FF) / 255
        )
    }
}
