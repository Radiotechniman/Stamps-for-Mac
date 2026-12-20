import AppKit
import FotoStempelCore
import Foundation

@MainActor
enum PrintService {
    static func runPrintDialog(pages: [PrintPageLayout], settings: PrintSettings) {
        guard !pages.isEmpty else { return }

        let printInfo = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo()
        let portraitMM = settings.paperSize.portraitSizeMM
        printInfo.paperSize = NSSize(
            width: PrintSettings.mmToPoints(portraitMM.width),
            height: PrintSettings.mmToPoints(portraitMM.height)
        )
        printInfo.orientation = (settings.orientation == .landscape) ? .landscape : .portrait
        printInfo.topMargin = 0
        printInfo.bottomMargin = 0
        printInfo.leftMargin = 0
        printInfo.rightMargin = 0
        printInfo.isHorizontallyCentered = false
        printInfo.isVerticallyCentered = false
        printInfo.horizontalPagination = .clip
        printInfo.verticalPagination = .clip

        let documentView = CutoutPrintDocumentView(pages: pages, settings: settings)
        let operation = NSPrintOperation(view: documentView, printInfo: printInfo)
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        operation.printPanel.options.formUnion([
            .showsCopies,
            .showsPageRange,
            .showsPreview
        ])

        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
        } else {
            operation.run()
        }
    }
}

private final class CutoutPrintDocumentView: NSView {
    private let pages: [PrintPageLayout]
    private let settings: PrintSettings
    private let pageSize: CGSize

    init(pages: [PrintPageLayout], settings: PrintSettings) {
        self.pages = pages
        self.settings = settings
        self.pageSize = pages.first?.pageSizePoints ?? settings.pageSizePoints
        let totalHeight = self.pageSize.height * CGFloat(max(1, pages.count))
        super.init(frame: NSRect(x: 0, y: 0, width: self.pageSize.width, height: totalHeight))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var isFlipped: Bool { true }

    override func knowsPageRange(_ range: NSRangePointer) -> Bool {
        range.pointee = NSRange(location: 1, length: max(1, pages.count))
        return true
    }

    override func rectForPage(_ page: Int) -> NSRect {
        let index = max(0, min(pages.count - 1, page - 1))
        return NSRect(
            x: 0,
            y: CGFloat(index) * pageSize.height,
            width: pageSize.width,
            height: pageSize.height
        )
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }

        for (index, page) in pages.enumerated() {
            let pageFrame = NSRect(
                x: 0,
                y: CGFloat(index) * pageSize.height,
                width: pageSize.width,
                height: pageSize.height
            )
            guard dirtyRect.intersects(pageFrame) else { continue }

            ctx.saveGState()
            ctx.translateBy(x: 0, y: pageFrame.origin.y)
            PrintPDFRenderer.drawPage(page, in: ctx, settings: settings, flippedYDown: true)
            ctx.restoreGState()
        }
    }
}
