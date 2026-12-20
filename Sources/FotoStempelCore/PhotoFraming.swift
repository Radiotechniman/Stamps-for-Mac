import CoreGraphics
import Foundation

/// Per-photo framing state in stable cutting-mat millimeter coordinates (top-left origin, +X right, +Y down).
/// Independent of stamp size, window size, and DPI so changing stamp dimensions or zooming never jumps the top-left anchor!
public struct PhotoTransform: Equatable, Codable, Sendable {
    /// Top-left corner of the stamp on the cutting mat in millimeters.
    public var stampOriginXMM: Double
    public var stampOriginYMM: Double

    /// Top-left corner of the photo on the cutting mat in millimeters.
    /// Stays fixed when zooming the photo in or out!
    public var photoOriginXMM: Double
    public var photoOriginYMM: Double

    /// Scale multiplier of the photo (`1.0` = base physical size on the mat).
    public var photoZoom: Double

    /// Clockwise rotation of the photo around its center in degrees (`-180...180`).
    public var photoRotationDegrees: Double

    public static let defaultPhotoOriginMM: Double = 20.0

    public static let `default` = PhotoTransform(
        stampOriginXMM: 45.0,
        stampOriginYMM: 45.0,
        photoOriginXMM: defaultPhotoOriginMM,
        photoOriginYMM: defaultPhotoOriginMM,
        photoZoom: 1.0,
        photoRotationDegrees: 0
    )

    public init(
        stampOriginXMM: Double = 45.0,
        stampOriginYMM: Double = 45.0,
        photoOriginXMM: Double = defaultPhotoOriginMM,
        photoOriginYMM: Double = defaultPhotoOriginMM,
        photoZoom: Double = 1.0,
        photoRotationDegrees: Double = 0
    ) {
        self.stampOriginXMM = stampOriginXMM
        self.stampOriginYMM = stampOriginYMM
        self.photoOriginXMM = photoOriginXMM
        self.photoOriginYMM = photoOriginYMM
        self.photoZoom = photoZoom
        self.photoRotationDegrees = photoRotationDegrees
    }
}

/// Shared cutting-mat millimeter geometry between the interactive SwiftUI canvas and CoreGraphics export.
public enum WorldGeometry {
    /// Fixed reference shorter-side length of a photo on the mat at `photoZoom == 1.0`.
    /// Completely independent of `StampConfiguration`, so changing stamp dimensions never rescales or shifts the photo!
    public static let basePhotoShortSideMM: Double = 100.0

    /// Minimum cutting-mat extent in millimeters so typical stamp sizes (e.g. 50×50 up to 50×150 mm)
    /// keep a 100% constant on-screen zoom scale with zero canvas jump.
    public static let minimumMatExtentMM: Double = 210.0

    /// Base size of a photo in millimeters at `photoZoom == 1.0`. Depends ONLY on the photo's aspect ratio.
    public static func basePhotoSizeMM(imageSize: CGSize) -> CGSize {
        let w = max(Double(imageSize.width), 1.0)
        let h = max(Double(imageSize.height), 1.0)
        let shortSide = min(w, h)
        let scale = basePhotoShortSideMM / shortSide
        return CGSize(width: w * scale, height: h * scale)
    }

    /// Current size of a photo in millimeters for a given `zoom`.
    public static func photoSizeMM(imageSize: CGSize, zoom: Double) -> CGSize {
        let base = basePhotoSizeMM(imageSize: imageSize)
        let safeZoom = max(0.05, zoom)
        return CGSize(width: base.width * safeZoom, height: base.height * safeZoom)
    }

    /// Initial transform that places the photo cleanly near the top-left of the mat
    /// and centers the stamp over the photo.
    public static func initialTransform(imageSize: CGSize, stampSizeMM: CGSize) -> PhotoTransform {
        let photoSize = basePhotoSizeMM(imageSize: imageSize)
        let photoX = PhotoTransform.defaultPhotoOriginMM
        let photoY = PhotoTransform.defaultPhotoOriginMM
        let stampX = max(8.0, photoX + (Double(photoSize.width) - Double(stampSizeMM.width)) / 2.0)
        let stampY = max(8.0, photoY + (Double(photoSize.height) - Double(stampSizeMM.height)) / 2.0)
        return PhotoTransform(
            stampOriginXMM: stampX,
            stampOriginYMM: stampY,
            photoOriginXMM: photoX,
            photoOriginYMM: photoY,
            photoZoom: 1.0,
            photoRotationDegrees: 0
        )
    }

    /// Zoom factor that fits the entire photo cleanly inside the stamp bounding box.
    public static func fitInsideStampZoom(imageSize: CGSize, stampSizeMM: CGSize) -> Double {
        let base = basePhotoSizeMM(imageSize: imageSize)
        let scaleW = Double(stampSizeMM.width) / max(Double(base.width), 0.001)
        let scaleH = Double(stampSizeMM.height) / max(Double(base.height), 0.001)
        return max(0.1, min(8.0, min(scaleW, scaleH)))
    }

    /// Zoom factor that completely fills the stamp bounding box with no empty margin.
    public static func fillStampZoom(imageSize: CGSize, stampSizeMM: CGSize) -> Double {
        let base = basePhotoSizeMM(imageSize: imageSize)
        let scaleW = Double(stampSizeMM.width) / max(Double(base.width), 0.001)
        let scaleH = Double(stampSizeMM.height) / max(Double(base.height), 0.001)
        return max(0.1, min(8.0, max(scaleW, scaleH)))
    }

    /// Stable screen points per millimeter for the editor canvas.
    /// Does NOT change for normal stamp size edits (e.g. 50×50 -> 50×120 mm), keeping the photo and top-left anchor rock-solid!
    public static func pixelsPerMM(
        viewportSize: CGSize,
        imageSize: CGSize,
        stampSizeMM: CGSize,
        transform: PhotoTransform
    ) -> CGFloat {
        let basePhoto = basePhotoSizeMM(imageSize: imageSize)
        let baseMatW = max(minimumMatExtentMM, Double(basePhoto.width) + 60.0)
        let baseMatH = max(minimumMatExtentMM, Double(basePhoto.height) + 60.0)

        let neededW = max(baseMatW, transform.stampOriginXMM + Double(stampSizeMM.width) + 20.0)
        let neededH = max(baseMatH, transform.stampOriginYMM + Double(stampSizeMM.height) + 20.0)

        let usableW = max(Double(viewportSize.width) - 48.0, 120.0)
        let usableH = max(Double(viewportSize.height) - 96.0, 120.0)

        return CGFloat(max(0.25, min(usableW / neededW, usableH / neededH)))
    }
}
