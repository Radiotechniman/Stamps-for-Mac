import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum ImageProcessingError: Error, LocalizedError {
    case unreadableImage(URL)
    case contextCreationFailed
    case pngEncodingFailed

    public var errorDescription: String? {
        switch self {
        case .unreadableImage(let url):
            return "Kan afbeelding niet laden: \(url.lastPathComponent)"
        case .contextCreationFailed:
            return "Kan grafische context niet aanmaken voor de uitsnede."
        case .pngEncodingFailed:
            return "Kan de uitsnede niet als PNG opslaan."
        }
    }
}

public enum ImageProcessingService {
    private static let ciContext = CIContext(options: [
        .workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB) as Any,
        .useSoftwareRenderer: false
    ])

    /// Loads an image from disk, applies EXIF orientation, and returns an upright CGImage.
    public static func loadNormalizedCGImage(from url: URL) throws -> CGImage {
        if let ciImage = CIImage(contentsOf: url, options: [.applyOrientationProperty: true]),
           !ciImage.extent.isEmpty,
           let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) {
            return cgImage
        }

        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let rawImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw ImageProcessingError.unreadableImage(url)
        }
        return rawImage
    }

    /// Creates a downscaled CGImage for responsive interactive editing without sacrificing export quality.
    public static func makePreviewImage(from source: CGImage, maxDimension: CGFloat = 1800) -> CGImage {
        let w = CGFloat(source.width)
        let h = CGFloat(source.height)
        let longest = max(w, h)
        guard longest > maxDimension else { return source }

        let scale = maxDimension / longest
        let targetW = max(1, Int((w * scale).rounded()))
        let targetH = max(1, Int((h * scale).rounded()))

        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(
                data: nil,
                width: targetW,
                height: targetH,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            return source
        }
        ctx.interpolationQuality = .high
        ctx.draw(source, in: CGRect(x: 0, y: 0, width: targetW, height: targetH))
        return ctx.makeImage() ?? source
    }

    /// Renders a pixel-exact cutout clipped to the stamp shape on a transparent RGBA background.
    public static func renderCutout(
        sourceImage: CGImage,
        config: StampConfiguration,
        transform: PhotoTransform,
        maxDimensionOverride: CGFloat? = nil
    ) -> CGImage? {
        let targetPixelSize: CGSize
        if let maxOverride = maxDimensionOverride {
            let full = config.outputPixelSize
            let longest = max(full.width, full.height, 1.0)
            let factor = min(1.0, maxOverride / longest)
            targetPixelSize = CGSize(
                width: max(1, (full.width * factor).rounded()),
                height: max(1, (full.height * factor).rounded())
            )
        } else {
            targetPixelSize = config.outputPixelSize
        }

        let width = Int(targetPixelSize.width)
        let height = Int(targetPixelSize.height)
        guard width > 0, height > 0 else { return nil }

        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            return nil
        }

        let outRect = CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height))
        ctx.clear(outRect)
        ctx.interpolationQuality = .high
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)

        // Flip to top-left Y-down coordinate space to match SwiftUI & StampShapeKind.cgPath exactly.
        ctx.translateBy(x: 0, y: outRect.height)
        ctx.scaleBy(x: 1, y: -1)

        // Clip to the stamp shape.
        let clipPath = config.shape.cgPath(in: outRect, options: config.shapeOptions)
        ctx.addPath(clipPath)
        ctx.clip()

        // Map cutting-mat millimeter space to Output Pixel Space (top-left of stamp == (0, 0)).
        let imageSize = CGSize(width: CGFloat(sourceImage.width), height: CGFloat(sourceImage.height))
        let stampWMM = max(config.widthMM, 0.1)
        let stampHMM = max(config.heightMM, 0.1)
        let pxPerMMX = outRect.width / CGFloat(stampWMM)
        let pxPerMMY = outRect.height / CGFloat(stampHMM)

        let photoSizeMM = WorldGeometry.photoSizeMM(imageSize: imageSize, zoom: transform.photoZoom)
        let drawW = photoSizeMM.width * pxPerMMX
        let drawH = photoSizeMM.height * pxPerMMY

        // Photo center in cutting-mat mm relative to stamp top-left corner:
        let photoCenterMMX = CGFloat(transform.photoOriginXMM) + photoSizeMM.width / 2.0
        let photoCenterMMY = CGFloat(transform.photoOriginYMM) + photoSizeMM.height / 2.0
        let photoCenterX = (photoCenterMMX - CGFloat(transform.stampOriginXMM)) * pxPerMMX
        let photoCenterY = (photoCenterMMY - CGFloat(transform.stampOriginYMM)) * pxPerMMY

        ctx.saveGState()
        ctx.translateBy(x: photoCenterX, y: photoCenterY)
        ctx.rotate(by: CGFloat(transform.photoRotationDegrees) * .pi / 180.0)
        // Locally un-flip Y so CGContext.draw renders the CGImage upright.
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(sourceImage, in: CGRect(x: -drawW / 2, y: -drawH / 2, width: drawW, height: drawH))
        ctx.restoreGState()

        return ctx.makeImage()
    }

    /// Encodes a CGImage as PNG data with alpha transparency and embedded DPI metadata.
    public static func encodePNG(cgImage: CGImage, dpi: Double) throws -> Data {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw ImageProcessingError.pngEncodingFailed
        }

        let safeDPI = max(72.0, min(1200.0, dpi))
        let properties: [CFString: Any] = [
            kCGImagePropertyDPIWidth: safeDPI,
            kCGImagePropertyDPIHeight: safeDPI
        ]

        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw ImageProcessingError.pngEncodingFailed
        }
        return data as Data
    }
}
