import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

enum QRCodeImageGenerator {
    enum GeneratorError: Error, LocalizedError {
        case failedToCreateFilter
        case failedToCreateImage

        var errorDescription: String? {
            switch self {
            case .failedToCreateFilter:
                "QR 생성 필터를 준비할 수 없어요."
            case .failedToCreateImage:
                "QR 이미지를 만들 수 없어요."
            }
        }
    }

    private static let context = CIContext()
    private static let quietZone: CGFloat = 16

    static func makeImage(from payload: QRCardPayload, dimension: CGFloat = 280) throws -> UIImage {
        try makeImage(from: QRCardCodec.encode(payload), dimension: dimension)
    }

    static func makeImage(from string: String, dimension: CGFloat = 280) throws -> UIImage {
        guard dimension > 0 else {
            throw GeneratorError.failedToCreateImage
        }

        let filter = CIFilter.qrCodeGenerator()
        filter.setValue(Data(string.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")

        guard let outputImage = filter.outputImage else {
            throw GeneratorError.failedToCreateFilter
        }

        let scale = max(1, floor((dimension - (quietZone * 2)) / outputImage.extent.width))
        let scaledImage = outputImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let paddedExtent = CGRect(
            origin: .zero,
            size: CGSize(
                width: scaledImage.extent.width + (quietZone * 2),
                height: scaledImage.extent.height + (quietZone * 2)
            )
        )
        let background = CIImage(color: .white).cropped(to: paddedExtent)
        let translatedImage = scaledImage.transformed(by: CGAffineTransform(translationX: quietZone, y: quietZone))
        let compositedImage = translatedImage.composited(over: background)

        guard let cgImage = context.createCGImage(compositedImage, from: paddedExtent) else {
            throw GeneratorError.failedToCreateImage
        }

        return UIImage(cgImage: cgImage)
    }
}
