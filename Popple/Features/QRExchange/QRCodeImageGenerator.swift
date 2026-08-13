import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

enum QRCodeImageGenerator {
    struct LayoutPlan: Equatable {
        let moduleCount: Int
        let quietZoneModules: Int
        let paddedModuleCount: Int
        let scale: Int
    }

    enum GeneratorError: Error, LocalizedError {
        case failedToCreateFilter
        case failedToCreateImage
        case invalidBaseExtent

        var errorDescription: String? {
            switch self {
            case .failedToCreateFilter:
                "QR 생성 필터를 준비할 수 없어요."
            case .failedToCreateImage:
                "QR 이미지를 만들 수 없어요."
            case .invalidBaseExtent:
                "QR 기준 이미지를 해석할 수 없어요."
            }
        }
    }

    private static let context = CIContext()
    private static let quietZoneModules = 4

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

        let layoutPlan = try makeLayoutPlan(baseExtent: outputImage.extent, dimension: dimension)
        let translatedImage = outputImage.transformed(
            by: CGAffineTransform(
                translationX: CGFloat(layoutPlan.quietZoneModules),
                y: CGFloat(layoutPlan.quietZoneModules)
            )
        )
        let paddedExtent = CGRect(
            origin: .zero,
            size: CGSize(
                width: layoutPlan.paddedModuleCount,
                height: layoutPlan.paddedModuleCount
            )
        )
        let background = CIImage(color: .white).cropped(to: paddedExtent)
        let compositedImage = translatedImage
            .composited(over: background)
            .transformed(by: CGAffineTransform(scaleX: CGFloat(layoutPlan.scale), y: CGFloat(layoutPlan.scale)))

        let finalExtent = CGRect(
            origin: .zero,
            size: CGSize(
                width: layoutPlan.paddedModuleCount * layoutPlan.scale,
                height: layoutPlan.paddedModuleCount * layoutPlan.scale
            )
        )

        guard let cgImage = context.createCGImage(compositedImage, from: finalExtent) else {
            throw GeneratorError.failedToCreateImage
        }

        return UIImage(cgImage: cgImage)
    }

    static func makeLayoutPlan(baseExtent: CGRect, dimension: CGFloat) throws -> LayoutPlan {
        guard baseExtent.width > 0, baseExtent.height > 0, baseExtent.width == baseExtent.height else {
            throw GeneratorError.invalidBaseExtent
        }

        let moduleCount = Int(baseExtent.width.rounded(.toNearestOrEven))
        guard moduleCount > 0 else {
            throw GeneratorError.invalidBaseExtent
        }

        let paddedModuleCount = moduleCount + (quietZoneModules * 2)
        let scale = max(1, Int(floor(dimension / CGFloat(paddedModuleCount))))

        return LayoutPlan(
            moduleCount: moduleCount,
            quietZoneModules: quietZoneModules,
            paddedModuleCount: paddedModuleCount,
            scale: scale
        )
    }
}
