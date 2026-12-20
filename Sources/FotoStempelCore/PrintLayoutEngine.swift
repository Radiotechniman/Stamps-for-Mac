import CoreGraphics
import Foundation

public enum PaperSize: String, CaseIterable, Identifiable, Codable, Sendable {
    case a4
    case a5
    case letter
    case photo10x15
    case photo13x18

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .a4: return "A4 (210 × 297 mm)"
        case .a5: return "A5 (148 × 210 mm)"
        case .letter: return "US Letter (216 × 279 mm)"
        case .photo10x15: return "Foto 10 × 15 cm"
        case .photo13x18: return "Foto 13 × 18 cm"
        }
    }

    public var portraitSizeMM: CGSize {
        switch self {
        case .a4: return CGSize(width: 210.0, height: 297.0)
        case .a5: return CGSize(width: 148.0, height: 210.0)
        case .letter: return CGSize(width: 215.9, height: 279.4)
        case .photo10x15: return CGSize(width: 100.0, height: 150.0)
        case .photo13x18: return CGSize(width: 130.0, height: 180.0)
        }
    }
}

public enum PageOrientation: String, CaseIterable, Identifiable, Codable, Sendable {
    case portrait
    case landscape

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .portrait: return "Staand"
        case .landscape: return "Liggend"
        }
    }
}

public struct PrintSettings: Equatable, Codable, Sendable {
    public var paperSize: PaperSize
    public var orientation: PageOrientation
    public var marginMM: Double
    public var spacingMM: Double
    public var showCutLines: Bool
    public var centerOnPage: Bool

    public static let `default` = PrintSettings(
        paperSize: .a4,
        orientation: .portrait,
        marginMM: 10.0,
        spacingMM: 5.0,
        showCutLines: false,
        centerOnPage: true
    )

    public init(
        paperSize: PaperSize = .a4,
        orientation: PageOrientation = .portrait,
        marginMM: Double = 10.0,
        spacingMM: Double = 5.0,
        showCutLines: Bool = false,
        centerOnPage: Bool = true
    ) {
        self.paperSize = paperSize
        self.orientation = orientation
        self.marginMM = marginMM
        self.spacingMM = spacingMM
        self.showCutLines = showCutLines
        self.centerOnPage = centerOnPage
    }

    public var pageSizeMM: CGSize {
        let base = paperSize.portraitSizeMM
        switch orientation {
        case .portrait:
            return base
        case .landscape:
            return CGSize(width: base.height, height: base.width)
        }
    }

    public var pageSizePoints: CGSize {
        CGSize(
            width: Self.mmToPoints(pageSizeMM.width),
            height: Self.mmToPoints(pageSizeMM.height)
        )
    }

    public static func mmToPoints(_ mm: Double) -> Double {
        (mm / 25.4) * 72.0
    }
}

public struct PrintCutoutInput: Identifiable {
    public let id: UUID
    public let name: String
    public let cgImage: CGImage
    public let widthMM: Double
    public let heightMM: Double
    public let shape: StampShapeKind
    public let shapeOptions: StampShapeOptions
    public let copies: Int

    public init(
        id: UUID = UUID(),
        name: String,
        cgImage: CGImage,
        widthMM: Double,
        heightMM: Double,
        shape: StampShapeKind,
        shapeOptions: StampShapeOptions = .default,
        copies: Int = 1
    ) {
        self.id = id
        self.name = name
        self.cgImage = cgImage
        self.widthMM = widthMM
        self.heightMM = heightMM
        self.shape = shape
        self.shapeOptions = shapeOptions
        self.copies = max(0, copies)
    }
}

public struct PlacedCutout: Identifiable {
    public let id: UUID
    public let sourceId: UUID
    public let name: String
    public let cgImage: CGImage
    public let shape: StampShapeKind
    public let shapeOptions: StampShapeOptions
    /// Rect in millimeters from top-left of the page.
    public let rectMM: CGRect
    /// Rect in PDF points (72 pt/inch) from top-left of the page.
    public let rectPoints: CGRect
    public let wasScaledToFit: Bool

    public init(
        id: UUID = UUID(),
        sourceId: UUID,
        name: String,
        cgImage: CGImage,
        shape: StampShapeKind,
        shapeOptions: StampShapeOptions,
        rectMM: CGRect,
        wasScaledToFit: Bool
    ) {
        self.id = id
        self.sourceId = sourceId
        self.name = name
        self.cgImage = cgImage
        self.shape = shape
        self.shapeOptions = shapeOptions
        self.rectMM = rectMM
        self.rectPoints = CGRect(
            x: PrintSettings.mmToPoints(rectMM.origin.x),
            y: PrintSettings.mmToPoints(rectMM.origin.y),
            width: PrintSettings.mmToPoints(rectMM.width),
            height: PrintSettings.mmToPoints(rectMM.height)
        )
        self.wasScaledToFit = wasScaledToFit
    }
}

public struct PrintPageLayout: Identifiable {
    public var id: Int { pageIndex }
    public let pageIndex: Int
    public let pageSizeMM: CGSize
    public let pageSizePoints: CGSize
    public let printableRectMM: CGRect
    public let placements: [PlacedCutout]

    public init(
        pageIndex: Int,
        pageSizeMM: CGSize,
        printableRectMM: CGRect,
        placements: [PlacedCutout]
    ) {
        self.pageIndex = pageIndex
        self.pageSizeMM = pageSizeMM
        self.pageSizePoints = CGSize(
            width: PrintSettings.mmToPoints(pageSizeMM.width),
            height: PrintSettings.mmToPoints(pageSizeMM.height)
        )
        self.printableRectMM = printableRectMM
        self.placements = placements
    }
}

public struct PrintLayoutResult {
    public let pages: [PrintPageLayout]
    public let totalItemsPlaced: Int
    public let hasOversizedItems: Bool

    public init(pages: [PrintPageLayout], totalItemsPlaced: Int, hasOversizedItems: Bool) {
        self.pages = pages
        self.totalItemsPlaced = totalItemsPlaced
        self.hasOversizedItems = hasOversizedItems
    }
}

public enum PrintLayoutEngine {
    /// Packs all enabled cutouts (expanded by `copies`) onto 1 or more pages at exact physical mm sizes.
    public static func layout(
        items: [PrintCutoutInput],
        settings: PrintSettings
    ) -> PrintLayoutResult {
        let pageSize = settings.pageSizeMM
        let margin = max(0.0, min(settings.marginMM, min(pageSize.width, pageSize.height) * 0.4))
        let spacing = max(0.0, settings.spacingMM)

        let printableRect = CGRect(
            x: margin,
            y: margin,
            width: max(10.0, pageSize.width - margin * 2.0),
            height: max(10.0, pageSize.height - margin * 2.0)
        )

        var expanded: [PrintCutoutInput] = []
        for item in items where item.copies > 0 {
            for _ in 0..<item.copies {
                expanded.append(item)
            }
        }

        guard !expanded.isEmpty else {
            return PrintLayoutResult(pages: [], totalItemsPlaced: 0, hasOversizedItems: false)
        }

        struct RowItem {
            let input: PrintCutoutInput
            let widthMM: Double
            let heightMM: Double
            let wasScaled: Bool
        }

        struct PageBuilder {
            var rows: [[RowItem]] = []
            var rowHeights: [Double] = []
            var usedHeight: Double = 0
        }

        var pageBuilders: [PageBuilder] = [PageBuilder()]
        var currentRow: [RowItem] = []
        var currentRowWidth: Double = 0
        var currentRowHeight: Double = 0
        var hasOversized = false

        func commitCurrentRow() {
            guard !currentRow.isEmpty else { return }
            let lastIdx = pageBuilders.count - 1
            let neededHeight = pageBuilders[lastIdx].rows.isEmpty
                ? currentRowHeight
                : spacing + currentRowHeight

            if !pageBuilders[lastIdx].rows.isEmpty &&
                pageBuilders[lastIdx].usedHeight + neededHeight > printableRect.height + 0.001 {
                pageBuilders.append(PageBuilder())
            }

            let targetIdx = pageBuilders.count - 1
            let addedHeight = pageBuilders[targetIdx].rows.isEmpty
                ? currentRowHeight
                : spacing + currentRowHeight
            pageBuilders[targetIdx].rows.append(currentRow)
            pageBuilders[targetIdx].rowHeights.append(currentRowHeight)
            pageBuilders[targetIdx].usedHeight += addedHeight

            currentRow = []
            currentRowWidth = 0
            currentRowHeight = 0
        }

        for input in expanded {
            var w = max(1.0, input.widthMM)
            var h = max(1.0, input.heightMM)
            var scaled = false

            if w > printableRect.width || h > printableRect.height {
                let scale = min(printableRect.width / w, printableRect.height / h)
                w *= scale
                h *= scale
                scaled = true
                hasOversized = true
            }

            let candidateWidth = currentRow.isEmpty ? w : currentRowWidth + spacing + w
            if !currentRow.isEmpty && candidateWidth > printableRect.width + 0.001 {
                commitCurrentRow()
            }

            currentRow.append(RowItem(input: input, widthMM: w, heightMM: h, wasScaled: scaled))
            currentRowWidth = currentRow.count == 1 ? w : currentRowWidth + spacing + w
            currentRowHeight = max(currentRowHeight, h)
        }
        commitCurrentRow()

        var pages: [PrintPageLayout] = []
        pages.reserveCapacity(pageBuilders.count)

        for (pageIndex, builder) in pageBuilders.enumerated() {
            var placements: [PlacedCutout] = []

            let verticalOffset: Double
            if settings.centerOnPage {
                verticalOffset = max(0.0, (printableRect.height - builder.usedHeight) / 2.0)
            } else {
                verticalOffset = 0.0
            }

            var cursorY = printableRect.minY + verticalOffset
            for (rowIdx, row) in builder.rows.enumerated() {
                let rowHeight = builder.rowHeights[rowIdx]
                let totalRowWidth = row.reduce(0.0) { $0 + $1.widthMM }
                    + spacing * Double(max(0, row.count - 1))

                let horizontalOffset: Double
                if settings.centerOnPage {
                    horizontalOffset = max(0.0, (printableRect.width - totalRowWidth) / 2.0)
                } else {
                    horizontalOffset = 0.0
                }

                var cursorX = printableRect.minX + horizontalOffset
                for entry in row {
                    let itemY = cursorY + (rowHeight - entry.heightMM) / 2.0
                    let rectMM = CGRect(
                        x: cursorX,
                        y: itemY,
                        width: entry.widthMM,
                        height: entry.heightMM
                    )
                    placements.append(
                        PlacedCutout(
                            sourceId: entry.input.id,
                            name: entry.input.name,
                            cgImage: entry.input.cgImage,
                            shape: entry.input.shape,
                            shapeOptions: entry.input.shapeOptions,
                            rectMM: rectMM,
                            wasScaledToFit: entry.wasScaled
                        )
                    )
                    cursorX += entry.widthMM + spacing
                }
                cursorY += rowHeight + spacing
            }

            pages.append(
                PrintPageLayout(
                    pageIndex: pageIndex,
                    pageSizeMM: pageSize,
                    printableRectMM: printableRect,
                    placements: placements
                )
            )
        }

        return PrintLayoutResult(
            pages: pages,
            totalItemsPlaced: expanded.count,
            hasOversizedItems: hasOversized
        )
    }
}

public enum PrintPDFRenderer {
    /// Draws a single print page at exact PDF points (72 pt/inch).
    /// Set `flippedYDown` to `true` if `context` is already top-left Y-down (e.g. flipped NSView).
    public static func drawPage(
        _ page: PrintPageLayout,
        in context: CGContext,
        settings: PrintSettings,
        flippedYDown: Bool = false
    ) {
        let pageRect = CGRect(origin: .zero, size: page.pageSizePoints)

        context.saveGState()
        // White paper background
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(pageRect)

        if !flippedYDown {
            context.translateBy(x: 0, y: pageRect.height)
            context.scaleBy(x: 1, y: -1)
        }

        context.interpolationQuality = .high
        context.setAllowsAntialiasing(true)
        context.setShouldAntialias(true)

        for placement in page.placements {
            let rect = placement.rectPoints

            context.saveGState()
            context.translateBy(x: rect.midX, y: rect.midY)
            context.scaleBy(x: 1, y: -1)
            context.draw(
                placement.cgImage,
                in: CGRect(
                    x: -rect.width / 2,
                    y: -rect.height / 2,
                    width: rect.width,
                    height: rect.height
                )
            )
            context.restoreGState()

            if settings.showCutLines {
                context.saveGState()
                let cutPath = placement.shape.cgPath(in: rect, options: placement.shapeOptions)
                context.addPath(cutPath)
                context.setStrokeColor(CGColor(gray: 0.45, alpha: 0.85))
                context.setLineWidth(0.6)
                context.setLineDash(phase: 0, lengths: [3.0, 2.5])
                context.strokePath()
                context.restoreGState()
            }
        }

        context.restoreGState()
    }

    /// Generates a multi-page PDF document ready for printing or archiving.
    public static func renderPDF(pages: [PrintPageLayout], settings: PrintSettings) -> Data? {
        guard !pages.isEmpty else { return nil }
        let mutableData = NSMutableData()
        guard let consumer = CGDataConsumer(data: mutableData as CFMutableData) else {
            return nil
        }

        var firstMediaBox = CGRect(origin: .zero, size: pages[0].pageSizePoints)
        guard let pdfContext = CGContext(consumer: consumer, mediaBox: &firstMediaBox, nil) else {
            return nil
        }

        for page in pages {
            var mediaBox = CGRect(origin: .zero, size: page.pageSizePoints)
            let boxData = Data(bytes: &mediaBox, count: MemoryLayout<CGRect>.size)
            let pageInfo: [CFString: Any] = [
                kCGPDFContextMediaBox: boxData
            ]
            pdfContext.beginPDFPage(pageInfo as CFDictionary)
            drawPage(page, in: pdfContext, settings: settings, flippedYDown: false)
            pdfContext.endPDFPage()
        }

        pdfContext.closePDF()
        return mutableData as Data
    }
}
