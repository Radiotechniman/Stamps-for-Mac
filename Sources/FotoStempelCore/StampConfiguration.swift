import CoreGraphics
import Foundation

public enum StampUnit: String, CaseIterable, Identifiable, Codable, Sendable {
    case millimeters
    case centimeters
    case pixels

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .millimeters: return "mm"
        case .centimeters: return "cm"
        case .pixels: return "px"
        }
    }
}

public struct StampConfiguration: Equatable, Codable, Sendable {
    public var shape: StampShapeKind
    public var shapeOptions: StampShapeOptions
    public var unit: StampUnit
    public var widthValue: Double
    public var heightValue: Double
    public var lockAspectRatio: Bool
    public var dpi: Double

    public static let minPixelDimension: Double = 16
    public static let maxPixelDimension: Double = 8000

    public static let `default` = StampConfiguration(
        shape: .rectangle,
        shapeOptions: .default,
        unit: .millimeters,
        widthValue: 50.0,
        heightValue: 50.0,
        lockAspectRatio: true,
        dpi: 300.0
    )

    public init(
        shape: StampShapeKind = .rectangle,
        shapeOptions: StampShapeOptions = .default,
        unit: StampUnit = .millimeters,
        widthValue: Double = 50.0,
        heightValue: Double = 50.0,
        lockAspectRatio: Bool = true,
        dpi: Double = 300.0
    ) {
        self.shape = shape
        self.shapeOptions = shapeOptions
        self.unit = unit
        self.widthValue = widthValue
        self.heightValue = heightValue
        self.lockAspectRatio = lockAspectRatio
        self.dpi = dpi
    }

    public var safeDPI: Double {
        max(72.0, min(1200.0, dpi))
    }

    public var widthMM: Double {
        let val = max(0.1, widthValue)
        switch unit {
        case .millimeters: return val
        case .centimeters: return val * 10.0
        case .pixels: return (val / safeDPI) * 25.4
        }
    }

    public var heightMM: Double {
        let val = max(0.1, heightValue)
        switch unit {
        case .millimeters: return val
        case .centimeters: return val * 10.0
        case .pixels: return (val / safeDPI) * 25.4
        }
    }

    public var physicalSizeMM: CGSize {
        CGSize(width: widthMM, height: heightMM)
    }

    public var physicalPointsSize: CGSize {
        CGSize(
            width: (widthMM / 25.4) * 72.0,
            height: (heightMM / 25.4) * 72.0
        )
    }

    public var outputPixelSize: CGSize {
        let rawW: Double
        let rawH: Double
        switch unit {
        case .millimeters:
            rawW = (widthValue / 25.4) * safeDPI
            rawH = (heightValue / 25.4) * safeDPI
        case .centimeters:
            rawW = (widthValue / 2.54) * safeDPI
            rawH = (heightValue / 2.54) * safeDPI
        case .pixels:
            rawW = widthValue
            rawH = heightValue
        }
        let clampedW = max(Self.minPixelDimension, min(Self.maxPixelDimension, rawW.rounded()))
        let clampedH = max(Self.minPixelDimension, min(Self.maxPixelDimension, rawH.rounded()))
        return CGSize(width: clampedW, height: clampedH)
    }

    /// Converts current width/height cleanly into `newUnit` while keeping physical/pixel dimensions equivalent.
    public mutating func switchUnit(to newUnit: StampUnit) {
        guard newUnit != unit else { return }
        let currentWidthMM = widthMM
        let currentHeightMM = heightMM
        unit = newUnit
        switch newUnit {
        case .millimeters:
            widthValue = (currentWidthMM * 10.0).rounded() / 10.0
            heightValue = (currentHeightMM * 10.0).rounded() / 10.0
        case .centimeters:
            widthValue = ((currentWidthMM / 10.0) * 100.0).rounded() / 100.0
            heightValue = ((currentHeightMM / 10.0) * 100.0).rounded() / 100.0
        case .pixels:
            widthValue = ((currentWidthMM / 25.4) * safeDPI).rounded()
            heightValue = ((currentHeightMM / 25.4) * safeDPI).rounded()
        }
    }

    public var formattedSummary: String {
        let px = outputPixelSize
        let wMM = String(format: "%.1f", widthMM)
        let hMM = String(format: "%.1f", heightMM)
        return "\(wMM) × \(hMM) mm  •  \(Int(px.width)) × \(Int(px.height)) px (\(Int(safeDPI)) DPI)"
    }
}
