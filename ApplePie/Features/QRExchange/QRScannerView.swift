import AVFoundation
import SwiftUI
import UIKit
import VisionKit

enum QRScannerScreenTransitionPolicy {
    enum ContentTransition: Equatable {
        case opacity
        case scaleAndOpacity
    }

    static func transition(reduceMotion: Bool) -> ContentTransition {
        reduceMotion ? .opacity : .scaleAndOpacity
    }

    static func usesAnimation(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }
}

enum QRScannerScreenState: Equatable {
    case checking
    case denied
    case ready
    case scannerUnavailable
    case unsupportedDevice

    var showsOpenSettingsAction: Bool {
        if case .denied = self { return true }
        return false
    }

    var showsCancelAction: Bool {
        switch self {
        case .denied, .scannerUnavailable, .unsupportedDevice:
            true
        case .checking, .ready:
            false
        }
    }
}

enum QRScannerError: Error, Equatable {
    case cameraPermissionDenied
    case invalidPayload(String)
    case scannerUnavailable
    case unsupportedDevice
}

extension QRScannerError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .cameraPermissionDenied:
            "카메라 권한이 필요해요."
        case .invalidPayload(let message):
            message
        case .scannerUnavailable:
            "지금은 QR 스캐너를 사용할 수 없어요."
        case .unsupportedDevice:
            "이 기기에서는 QR 스캐너를 지원하지 않아요."
        }
    }
}

struct QRScannerView: View {
    @Binding var screenState: QRScannerScreenState
    let onResult: (Result<QRCardPayload, QRScannerError>) -> Void
    var onCancel: () -> Void = {}

    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch screenState {
            case .checking:
                ProgressView("카메라 준비 중")
                    .frame(maxWidth: .infinity, minHeight: 260)
                    .accessibilityLabel("카메라 권한을 확인하고 있어요")
                    .task { await resolvePermissionState() }
            case .denied:
                scannerActionView(
                    state: .denied,
                    title: "카메라 권한이 필요해요",
                    systemImage: "camera.fill.badge.ellipsis",
                    description: "설정에서 ApplePie의 카메라 접근을 허용해 주세요."
                )
            case .ready:
                QRScannerCameraView(screenState: $screenState, onResult: onResult)
            case .scannerUnavailable:
                scannerActionView(
                    state: .scannerUnavailable,
                    title: "QR 스캔을 사용할 수 없어요",
                    systemImage: "qrcode.viewfinder",
                    description: QRScannerError.scannerUnavailable.localizedDescription
                )
            case .unsupportedDevice:
                scannerActionView(
                    state: .unsupportedDevice,
                    title: "QR 스캔을 사용할 수 없어요",
                    systemImage: "qrcode.viewfinder",
                    description: QRScannerError.unsupportedDevice.localizedDescription
                )
            }
        }
        .id(screenState)
        .transition(screenTransition)
        .animation(
            QRScannerScreenTransitionPolicy.usesAnimation(reduceMotion: reduceMotion)
                ? .snappy(duration: AppDesignTokens.Animation.standardDuration)
                : nil,
            value: screenState
        )
    }

    @MainActor
    private func resolvePermissionState() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            screenState = .ready
        case .denied, .restricted:
            screenState = .denied
            onResult(.failure(.cameraPermissionDenied))
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            screenState = granted ? .ready : .denied
            if !granted {
                onResult(.failure(.cameraPermissionDenied))
            }
        @unknown default:
            screenState = .denied
            onResult(.failure(.cameraPermissionDenied))
        }
    }

    private func scannerActionView(
        state: QRScannerScreenState,
        title: String,
        systemImage: String,
        description: String
    ) -> some View {
        VStack(spacing: 16) {
            ContentUnavailableView(
                title,
                systemImage: systemImage,
                description: Text(description)
            )

            HStack(spacing: 12) {
                if state.showsOpenSettingsAction {
                    Button("설정 열기") {
                        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                            openURL(settingsURL)
                        }
                    }
                    .frame(minHeight: 44)
                    .foregroundStyle(.white)
                    .background(Color.blue, in: Capsule())
                    .buttonStyle(PressFeedbackButtonStyle())
                    .accessibilityLabel("카메라 권한 설정 열기")
                }

                if state.showsCancelAction {
                    Button("취소") {
                        onCancel()
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .foregroundStyle(.primary)
                    .background(.thinMaterial, in: Capsule())
                    .buttonStyle(PressFeedbackButtonStyle())
                    .accessibilityLabel("QR 스캔 취소")
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 260)
    }

    private var screenTransition: AnyTransition {
        switch QRScannerScreenTransitionPolicy.transition(reduceMotion: reduceMotion) {
        case .opacity:
            .opacity
        case .scaleAndOpacity:
            .scale(scale: 0.96).combined(with: .opacity)
        }
    }
}

private struct QRScannerCameraView: View {
    @Binding var screenState: QRScannerScreenState
    let onResult: (Result<QRCardPayload, QRScannerError>) -> Void

    var body: some View {
        if #available(iOS 17.0, *) {
            if DataScannerViewController.isSupported {
                if DataScannerViewController.isAvailable {
                    QRScannerRepresentable(
                        onResult: onResult,
                        onRuntimeFailure: { transition(to: .scannerUnavailable, error: .scannerUnavailable) }
                    )
                        .frame(minHeight: 320)
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                } else {
                    Color.clear
                        .frame(maxWidth: .infinity, minHeight: 320)
                        .task {
                            transition(to: .scannerUnavailable, error: .scannerUnavailable)
                        }
                }
            } else {
                Color.clear
                    .frame(maxWidth: .infinity, minHeight: 320)
                    .task {
                        transition(to: .unsupportedDevice, error: .unsupportedDevice)
                    }
            }
        } else {
            Color.clear
                .frame(maxWidth: .infinity, minHeight: 320)
                .task {
                    transition(to: .unsupportedDevice, error: .unsupportedDevice)
                }
        }
    }

    @MainActor
    private func transition(to state: QRScannerScreenState, error: QRScannerError) {
        guard screenState != state else {
            return
        }

        screenState = state
        onResult(.failure(error))
    }
}

@available(iOS 17.0, *)
private struct QRScannerRepresentable: UIViewControllerRepresentable {
    let onResult: (Result<QRCardPayload, QRScannerError>) -> Void
    let onRuntimeFailure: @MainActor () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onResult: onResult, onRuntimeFailure: onRuntimeFailure)
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator

        do {
            try scanner.startScanning()
        } catch {
            context.coordinator.handleRuntimeFailure()
        }

        return scanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}

    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) {
        uiViewController.stopScanning()
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onResult: (Result<QRCardPayload, QRScannerError>) -> Void
        let onRuntimeFailure: @MainActor () -> Void
        private var lastInvalidPayload = ""
        private var hasDeliveredValidPayload = false

        init(
            onResult: @escaping (Result<QRCardPayload, QRScannerError>) -> Void,
            onRuntimeFailure: @escaping @MainActor () -> Void
        ) {
            self.onResult = onResult
            self.onRuntimeFailure = onRuntimeFailure
        }

        @MainActor
        func handleRuntimeFailure() {
            onRuntimeFailure()
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didAdd addedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            guard !hasDeliveredValidPayload else { return }

            for item in addedItems {
                guard case .barcode(let barcode) = item, let payloadString = barcode.payloadStringValue else {
                    continue
                }

                do {
                    let payload = try QRCardCodec.decode(payloadString)
                    hasDeliveredValidPayload = true
                    dataScanner.stopScanning()
                    onResult(.success(payload))
                    return
                } catch {
                    guard payloadString != lastInvalidPayload else { return }
                    lastInvalidPayload = payloadString
                    onResult(.failure(.invalidPayload(error.localizedDescription)))
                }
            }
        }
    }
}
