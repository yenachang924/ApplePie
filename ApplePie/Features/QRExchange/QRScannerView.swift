import AVFoundation
import SwiftUI
import UIKit
import VisionKit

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
    let onResult: (Result<QRCardPayload, QRScannerError>) -> Void

    @State private var permissionState = PermissionState.checking

    var body: some View {
        Group {
            switch permissionState {
            case .checking:
                ProgressView("카메라 준비 중")
                    .task { await resolvePermissionState() }
            case .denied:
                scannerMessageView(
                    title: "카메라 권한이 필요해요",
                    systemImage: "camera.fill.badge.ellipsis",
                    description: "설정에서 ApplePie의 카메라 접근을 허용해 주세요."
                )
            case .ready:
                QRScannerCameraView(onResult: onResult)
            }
        }
    }

    @MainActor
    private func resolvePermissionState() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permissionState = .ready
        case .denied, .restricted:
            permissionState = .denied
            onResult(.failure(.cameraPermissionDenied))
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            permissionState = granted ? .ready : .denied
            if !granted {
                onResult(.failure(.cameraPermissionDenied))
            }
        @unknown default:
            permissionState = .denied
            onResult(.failure(.cameraPermissionDenied))
        }
    }

    private func scannerMessageView(title: String, systemImage: String, description: String) -> some View {
        ContentUnavailableView(
            title,
            systemImage: systemImage,
            description: Text(description)
        )
        .frame(maxWidth: .infinity, minHeight: 260)
    }

    private enum PermissionState {
        case checking
        case denied
        case ready
    }
}

private struct QRScannerCameraView: View {
    let onResult: (Result<QRCardPayload, QRScannerError>) -> Void

    var body: some View {
        if #available(iOS 17.0, *) {
            if DataScannerViewController.isSupported {
                if DataScannerViewController.isAvailable {
                    QRScannerRepresentable(onResult: onResult)
                        .frame(minHeight: 320)
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                } else {
                    scannerUnavailableView(for: .scannerUnavailable)
                }
            } else {
                scannerUnavailableView(for: .unsupportedDevice)
            }
        } else {
            scannerUnavailableView(for: .unsupportedDevice)
        }
    }

    @ViewBuilder
    private func scannerUnavailableView(for error: QRScannerError) -> some View {
        ContentUnavailableView(
            "QR 스캔을 사용할 수 없어요",
            systemImage: "qrcode.viewfinder",
            description: Text(error.localizedDescription)
        )
        .frame(maxWidth: .infinity, minHeight: 260)
        .task {
            onResult(.failure(error))
        }
    }
}

@available(iOS 17.0, *)
private struct QRScannerRepresentable: UIViewControllerRepresentable {
    let onResult: (Result<QRCardPayload, QRScannerError>) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onResult: onResult)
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
            context.coordinator.onResult(.failure(.scannerUnavailable))
        }

        return scanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}

    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) {
        uiViewController.stopScanning()
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onResult: (Result<QRCardPayload, QRScannerError>) -> Void
        private var lastInvalidPayload = ""
        private var hasDeliveredValidPayload = false

        init(onResult: @escaping (Result<QRCardPayload, QRScannerError>) -> Void) {
            self.onResult = onResult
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
