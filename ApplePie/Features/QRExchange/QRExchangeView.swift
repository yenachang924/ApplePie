import Observation
import SwiftUI
import UIKit

enum QRExchangeSaveError: LocalizedError, Equatable {
    case stalePayload

    var errorDescription: String? {
        switch self {
        case .stalePayload:
            "이미 더 최신 친구 카드가 저장되어 있어요. 최신 QR로 다시 시도해 주세요."
        }
    }
}

enum QRExchangeVisualState: Equatable {
    case checking
    case success
    case error

    var symbolName: String {
        switch self {
        case .checking: "qrcode.viewfinder"
        case .success: "checkmark.circle.fill"
        case .error: "exclamationmark.triangle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .checking: .blue
        case .success: .green
        case .error: .orange
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .checking: "진행 중"
        case .success: "완료"
        case .error: "문제 발생"
        }
    }
}

struct QRExchangeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel: QRExchangeViewModel
    @State private var isShareSheetPresented = false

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
                VStack(spacing: 24) {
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
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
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
        .sheet(isPresented: $isShareSheetPresented) {
            if let shareItem = viewModel.shareItem {
                SystemShareSheet(activityItems: [shareItem.image, shareItem.text])
            }
        }
    }

    private var myQRSection: some View {
        VStack(spacing: 20) {
            QRExchangeStatusCapsule(
                state: viewModel.qrGenerationVisualState,
                text: qrGenerationStatusText
            )
            profilePreviewCard(payload: viewModel.localPayload)

            Group {
                if let image = viewModel.qrImage {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 264)
                        .padding(24)
                        .background(.white, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
                        .shadow(color: .black.opacity(0.08), radius: 16, y: 8)

                    if viewModel.shareItem != nil {
                        Button {
                            isShareSheetPresented = true
                        } label: {
                            Label("QR 카드 공유", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 48)
                        }
                        .foregroundStyle(.white)
                        .background(Color.blue, in: Capsule())
                        .buttonStyle(PressFeedbackButtonStyle())
                        .accessibilityLabel("QR 카드 공유")
                    }
                } else if viewModel.qrGenerationVisualState == .checking {
                    ProgressView("QR 카드를 만들고 있어요")
                        .frame(maxWidth: .infinity, minHeight: 280)
                } else {
                    ContentUnavailableView(
                        "QR을 만들지 못했어요",
                        systemImage: "qrcode",
                        description: Text(viewModel.qrGenerationErrorMessage ?? "잠시 후 다시 시도해 주세요.")
                    )
                }
            }
        }
        .task { viewModel.generateQRCode() }
    }

    private var scannerSection: some View {
        VStack(spacing: 20) {
            QRExchangeStatusCapsule(state: viewModel.scannerVisualState, text: scannerStatusText)

            if let pendingPayload = viewModel.pendingScannedPayload {
                VStack(spacing: 16) {
                    profilePreviewCard(payload: pendingPayload)

                    Button {
                        viewModel.confirmSave()
                    } label: {
                        if viewModel.isSavingFriend {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text(QRExchangeCopy.addFriendButtonTitle)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(minHeight: 44)
                    .foregroundStyle(.white)
                    .background(Color.blue, in: Capsule())
                    .buttonStyle(PressFeedbackButtonStyle())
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

    private var scannerStatusText: String {
        if let successMessage = viewModel.successMessage { return successMessage }
        if let errorMessage = viewModel.scanErrorMessage { return errorMessage }
        if viewModel.pendingScannedPayload != nil { return "QR을 확인했어요. 친구 카드를 저장해 주세요." }
        return "카메라로 친구 QR을 확인하고 있어요"
    }

    private var qrGenerationStatusText: String {
        switch viewModel.qrGenerationVisualState {
        case .checking: "QR 카드를 만들고 있어요"
        case .success: "QR 카드가 준비됐어요"
        case .error: "QR 카드 생성에 문제가 있어요"
        }
    }

    private func profilePreviewCard(payload: QRCardPayload) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                EmojiAvatarView(
                    emoji: payload.avatarEmoji,
                    backgroundColorHex: payload.backgroundColorHex,
                    featuredRewardEmojiID: payload.featuredRewardEmojiID,
                    size: 64
                )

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
        .shadow(color: .black.opacity(0.08), radius: 14, y: 7)
        .transition(reduceMotion ? .opacity : .scale(scale: 0.96).combined(with: .opacity))
    }

    private func emojiLabel(for rewardID: String) -> String {
        ProfilePresets.earnedEmojiCatalog.first(where: { $0.id == rewardID })?.emoji ?? "✨"
    }
}

private struct SystemShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

@Observable
final class QRExchangeViewModel {
    let localPayload: QRCardPayload
    private(set) var qrImage: UIImage?
    private(set) var qrGenerationErrorMessage: String?
    private(set) var qrGenerationVisualState: QRExchangeVisualState = .checking

    var shareItem: QRShareItem? {
        guard let qrImage else { return nil }
        return QRShareItem(image: qrImage, text: "ApplePie 카드: \(localPayload.nickname)")
    }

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

    var scannerVisualState: QRExchangeVisualState {
        if scanErrorMessage != nil { return .error }
        if pendingScannedPayload != nil || successMessage != nil { return .success }
        return .checking
    }

    private let onSaveFriendCard: (QRCardPayload) throws -> Void
    private let makeQRImage: (QRCardPayload) throws -> UIImage

    init(
        localPayload: QRCardPayload,
        onSaveFriendCard: @escaping (QRCardPayload) throws -> Void,
        makeQRImage: @escaping (QRCardPayload) throws -> UIImage = { try QRCodeImageGenerator.makeImage(from: $0) }
    ) {
        self.localPayload = localPayload
        self.onSaveFriendCard = onSaveFriendCard
        self.makeQRImage = makeQRImage
    }

    convenience init(onSaveFriendCard: @escaping (QRCardPayload) throws -> Void) {
        self.init(
            localPayload: LocalProfileDraft.preview.qrCardPayload(profileID: UUID()),
            onSaveFriendCard: onSaveFriendCard
        )
    }

    func generateQRCode() {
        guard qrGenerationVisualState == .checking else { return }
        do {
            self.qrImage = try makeQRImage(localPayload)
            self.qrGenerationErrorMessage = nil
            self.qrGenerationVisualState = .success
        } catch {
            self.qrImage = nil
            self.qrGenerationErrorMessage = error.localizedDescription
            self.qrGenerationVisualState = .error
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

    func confirmSave() {
        guard let payload = pendingScannedPayload else { return }

        isSavingFriend = true
        defer { isSavingFriend = false }

        do {
            try onSaveFriendCard(payload)
            pendingScannedPayload = nil
            scanErrorMessage = nil
            didSaveFriend = true
            successMessage = QRExchangeCopy.savedFriendMessage
        } catch let error as QRExchangeSaveError {
            scanErrorMessage = error.localizedDescription
            successMessage = nil
            didSaveFriend = false
        } catch {
            scanErrorMessage = QRExchangeCopy.saveFailedMessage
            successMessage = nil
            didSaveFriend = false
        }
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

struct QRShareItem {
    let image: UIImage
    let text: String
}

struct QRExchangeStatusCapsule: View {
    let state: QRExchangeVisualState
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            if state == .checking {
                ProgressView()
                    .controlSize(.small)
                    .tint(state.tint)
            } else {
                Image(systemName: state.symbolName)
            }
            Text(text)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(state.tint)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(state.accessibilityLabel): \(text)")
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

enum QRExchangeCopy {
    static let addFriendButtonTitle = "친구로 추가"
    static let navigationTitle = "QR 카드 교환"
    static let scannerNavigationTitle = "친구 QR 스캔"
    static let savedFriendMessage = "친구 카드를 저장했어요."
    static let saveFailedMessage = "친구 카드를 저장하지 못했어요. 잠시 후 다시 시도해 주세요."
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
