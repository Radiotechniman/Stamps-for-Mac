import AppKit
import Combine
import FotoStempelCore
import SwiftUI
import UniformTypeIdentifiers

public enum AppTab: String, CaseIterable, Identifiable {
    case stamp
    case print

    public var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .stamp: return "seal"
        case .print: return "printer"
        }
    }
}

enum CanvasDragMode: String, CaseIterable, Identifiable {
    case moveStamp
    case movePhoto

    var id: String { rawValue }
}

struct LoadedPhoto: Identifiable {
    let id: UUID
    let url: URL
    let name: String
    let fullImage: CGImage
    let previewNSImage: NSImage
    var stampConfig: StampConfiguration
    var transform: PhotoTransform

    var pixelSize: CGSize {
        CGSize(width: CGFloat(fullImage.width), height: CGFloat(fullImage.height))
    }

    var resolutionLabel: String {
        "\(fullImage.width) × \(fullImage.height) px"
    }

    var stampSummaryBadge: String {
        switch stampConfig.unit {
        case .millimeters:
            return String(format: "%.0f × %.0f mm", stampConfig.widthValue, stampConfig.heightValue)
        case .centimeters:
            return String(format: "%.1f × %.1f cm", stampConfig.widthValue, stampConfig.heightValue)
        case .pixels:
            return String(format: "%.0f × %.0f px", stampConfig.widthValue, stampConfig.heightValue)
        }
    }
}

struct SavedCutout: Identifiable {
    let id: UUID
    let sourcePhotoID: UUID?
    var name: String
    let cgImage: CGImage
    let nsImage: NSImage
    let widthMM: Double
    let heightMM: Double
    let dpi: Double
    let shape: StampShapeKind
    let shapeOptions: StampShapeOptions
    var isIncludedInPrint: Bool = true
    var printCopies: Int = 1

    var dimensionsLabel: String {
        String(format: "%.0f × %.0f mm", widthMM, heightMM)
    }

    var pixelLabel: String {
        "\(cgImage.width) × \(cgImage.height) px"
    }
}

@MainActor
final class AppViewModel: ObservableObject {
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "StampsAppLanguage")
        }
    }
    @Published var activeTab: AppTab = .stamp
    @Published var canvasDragMode: CanvasDragMode = .moveStamp
    @Published var canvasViewZoom: CGFloat = 1.0
    @Published var canvasViewFocalMM: CGPoint? = nil
    @Published var showAboutSheet: Bool = false
    @Published var photos: [LoadedPhoto] = []
    @Published var selectedPhotoID: UUID?
    @Published var defaultStampConfig: StampConfiguration = .default
    @Published var cutouts: [SavedCutout] = []
    @Published var printSettings: PrintSettings = .default
    @Published var statusMessage: String?
    @Published var errorMessage: String?

    private var statusDismissTask: Task<Void, Never>?

    init() {
        if let saved = UserDefaults.standard.string(forKey: "StampsAppLanguage"),
           let parsed = AppLanguage(rawValue: saved) {
            self.language = parsed
        } else {
            self.language = .english
        }
    }

    var l10n: L10n {
        L10n(lang: language)
    }

    var selectedPhotoIndex: Int? {
        guard let id = selectedPhotoID else { return nil }
        return photos.firstIndex(where: { $0.id == id })
    }

    var selectedPhoto: LoadedPhoto? {
        guard let idx = selectedPhotoIndex else { return nil }
        return photos[idx]
    }

    /// Reads/writes the stamp configuration for the currently selected photo only (or default when no photo is loaded).
    var stampConfig: StampConfiguration {
        get {
            if let idx = selectedPhotoIndex {
                return photos[idx].stampConfig
            }
            return defaultStampConfig
        }
        set {
            if let idx = selectedPhotoIndex {
                photos[idx].stampConfig = newValue
            } else {
                defaultStampConfig = newValue
            }
        }
    }

    var selectedPhotoTransform: PhotoTransform {
        get { selectedPhoto?.transform ?? .default }
        set {
            guard let idx = selectedPhotoIndex else { return }
            photos[idx].transform = newValue
        }
    }

    var printLayout: PrintLayoutResult {
        let inputs: [PrintCutoutInput] = cutouts.compactMap { item in
            guard item.isIncludedInPrint, item.printCopies > 0 else { return nil }
            return PrintCutoutInput(
                id: item.id,
                name: item.name,
                cgImage: item.cgImage,
                widthMM: item.widthMM,
                heightMM: item.heightMM,
                shape: item.shape,
                shapeOptions: item.shapeOptions,
                copies: item.printCopies
            )
        }
        return PrintLayoutEngine.layout(items: inputs, settings: printSettings)
    }

    // MARK: - Photo Loading

    func openPhotosPanel() {
        let panel = NSOpenPanel()
        panel.title = l10n.openPanelTitle
        panel.message = l10n.openPanelMessage
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        if panel.runModal() == .OK {
            loadPhotos(from: panel.urls)
        }
    }

    func loadPhotos(from urls: [URL]) {
        guard !urls.isEmpty else { return }
        var loadedCount = 0
        var failedNames: [String] = []
        let initialConfig = stampConfig

        for url in urls {
            do {
                let cgImage = try ImageProcessingService.loadNormalizedCGImage(from: url)
                let previewCG = ImageProcessingService.makePreviewImage(from: cgImage, maxDimension: 1800)
                let previewNS = NSImage(
                    cgImage: previewCG,
                    size: NSSize(width: previewCG.width, height: previewCG.height)
                )
                let imgSize = CGSize(width: CGFloat(cgImage.width), height: CGFloat(cgImage.height))
                let initialTransform = WorldGeometry.initialTransform(
                    imageSize: imgSize,
                    stampSizeMM: initialConfig.physicalSizeMM
                )
                let photo = LoadedPhoto(
                    id: UUID(),
                    url: url,
                    name: url.deletingPathExtension().lastPathComponent,
                    fullImage: cgImage,
                    previewNSImage: previewNS,
                    stampConfig: initialConfig,
                    transform: initialTransform
                )
                photos.append(photo)
                if selectedPhotoID == nil {
                    selectedPhotoID = photo.id
                }
                loadedCount += 1
            } catch {
                failedNames.append(url.lastPathComponent)
            }
        }

        if loadedCount > 0 {
            showStatus(l10n.loadedPhotosStatus(loadedCount))
        }
        if !failedNames.isEmpty {
            errorMessage = l10n.failedToLoad(failedNames.joined(separator: ", "))
        }
    }

    func removePhoto(id: UUID) {
        guard let idx = photos.firstIndex(where: { $0.id == id }) else { return }
        photos.remove(at: idx)
        if selectedPhotoID == id {
            selectedPhotoID = photos.indices.contains(idx) ? photos[idx].id : photos.last?.id
        }
    }

    func clearAllPhotos() {
        photos.removeAll()
        selectedPhotoID = nil
    }

    // MARK: - Per-Photo Stamp Helpers

    func applyCurrentStampToAllPhotos() {
        guard !photos.isEmpty else { return }
        let current = stampConfig
        defaultStampConfig = current
        for idx in photos.indices {
            photos[idx].stampConfig = current
        }
        let summary: String
        switch current.unit {
        case .millimeters:
            summary = String(format: "%.0f × %.0f mm", current.widthValue, current.heightValue)
        case .centimeters:
            summary = String(format: "%.1f × %.1f cm", current.widthValue, current.heightValue)
        case .pixels:
            summary = String(format: "%.0f × %.0f px", current.widthValue, current.heightValue)
        }
        showStatus(l10n.appliedToAllStatus(count: photos.count, dims: summary))
    }

    // MARK: - Canvas View Zoom (Zooms entire workspace: photo + stamp together)

    func zoomViewIn() {
        ensureViewFocalPoint()
        canvasViewZoom = min(4.0, (canvasViewZoom * 1.25 * 20).rounded() / 20)
    }

    func zoomViewOut() {
        ensureViewFocalPoint()
        let next = max(0.5, (canvasViewZoom / 1.25 * 20).rounded() / 20)
        if abs(next - 1.0) < 0.08 {
            resetViewZoom()
        } else {
            canvasViewZoom = next
        }
    }

    func adjustViewZoom(byFactor factor: CGFloat) {
        ensureViewFocalPoint()
        let next = max(0.5, min(4.0, canvasViewZoom * factor))
        canvasViewZoom = next
    }

    func resetViewZoom() {
        canvasViewZoom = 1.0
        canvasViewFocalMM = nil
    }

    func focusViewOnStamp() {
        guard let photo = selectedPhoto else { return }
        let stampSize = photo.stampConfig.physicalSizeMM
        canvasViewFocalMM = CGPoint(
            x: photo.transform.stampOriginXMM + Double(stampSize.width) / 2.0,
            y: photo.transform.stampOriginYMM + Double(stampSize.height) / 2.0
        )
    }

    private func ensureViewFocalPoint() {
        if canvasViewFocalMM == nil {
            focusViewOnStamp()
        }
    }

    // MARK: - Transform Actions

    func resetSelectedTransform() {
        guard let photo = selectedPhoto else { return }
        selectedPhotoTransform = WorldGeometry.initialTransform(
            imageSize: photo.pixelSize,
            stampSizeMM: photo.stampConfig.physicalSizeMM
        )
    }

    func centerSelectedStampAndPhoto() {
        guard let photo = selectedPhoto else { return }
        var t = photo.transform
        let photoSize = WorldGeometry.photoSizeMM(imageSize: photo.pixelSize, zoom: t.photoZoom)
        let stampSize = photo.stampConfig.physicalSizeMM
        // Center the stamp over the current photo without moving the photo or changing zoom
        t.stampOriginXMM = t.photoOriginXMM + (Double(photoSize.width) - Double(stampSize.width)) / 2.0
        t.stampOriginYMM = t.photoOriginYMM + (Double(photoSize.height) - Double(stampSize.height)) / 2.0
        selectedPhotoTransform = t
    }

    func fitSelectedPhotoInsideStamp() {
        guard let photo = selectedPhoto else { return }
        var t = photo.transform
        let stampSize = photo.stampConfig.physicalSizeMM
        let fitZoom = WorldGeometry.fitInsideStampZoom(
            imageSize: photo.pixelSize,
            stampSizeMM: stampSize
        )
        t.photoZoom = fitZoom
        let newPhotoSize = WorldGeometry.photoSizeMM(imageSize: photo.pixelSize, zoom: fitZoom)
        let stampCenterX = t.stampOriginXMM + Double(stampSize.width) / 2.0
        let stampCenterY = t.stampOriginYMM + Double(stampSize.height) / 2.0
        t.photoOriginXMM = stampCenterX - Double(newPhotoSize.width) / 2.0
        t.photoOriginYMM = stampCenterY - Double(newPhotoSize.height) / 2.0
        selectedPhotoTransform = t
    }

    func fillSelectedStampWithPhoto() {
        guard let photo = selectedPhoto else { return }
        var t = photo.transform
        let stampSize = photo.stampConfig.physicalSizeMM
        let fillZoom = WorldGeometry.fillStampZoom(
            imageSize: photo.pixelSize,
            stampSizeMM: stampSize
        )
        t.photoZoom = fillZoom
        let newPhotoSize = WorldGeometry.photoSizeMM(imageSize: photo.pixelSize, zoom: fillZoom)
        let stampCenterX = t.stampOriginXMM + Double(stampSize.width) / 2.0
        let stampCenterY = t.stampOriginYMM + Double(stampSize.height) / 2.0
        t.photoOriginXMM = stampCenterX - Double(newPhotoSize.width) / 2.0
        t.photoOriginYMM = stampCenterY - Double(newPhotoSize.height) / 2.0
        selectedPhotoTransform = t
    }

    func rotateSelectedPhoto(by deltaDegrees: Double) {
        var t = selectedPhotoTransform
        var next = t.photoRotationDegrees + deltaDegrees
        while next > 180 { next -= 360 }
        while next < -180 { next += 360 }
        t.photoRotationDegrees = next
        selectedPhotoTransform = t
    }

    // MARK: - Stamp Dimension Helpers (Per-Photo!)

    func updateWidth(_ newWidth: Double) {
        var cfg = stampConfig
        let clamped = max(1.0, min(8000.0, newWidth))
        if cfg.lockAspectRatio, cfg.widthValue > 0 {
            let ratio = cfg.heightValue / cfg.widthValue
            cfg.widthValue = clamped
            cfg.heightValue = max(1.0, ((clamped * ratio) * 100.0).rounded() / 100.0)
        } else {
            cfg.widthValue = clamped
        }
        stampConfig = cfg
    }

    func updateHeight(_ newHeight: Double) {
        var cfg = stampConfig
        let clamped = max(1.0, min(8000.0, newHeight))
        if cfg.lockAspectRatio, cfg.heightValue > 0 {
            let ratio = cfg.widthValue / cfg.heightValue
            cfg.heightValue = clamped
            cfg.widthValue = max(1.0, ((clamped * ratio) * 100.0).rounded() / 100.0)
        } else {
            cfg.heightValue = clamped
        }
        stampConfig = cfg
    }

    func applyPreset(width: Double, height: Double, unit: StampUnit) {
        var cfg = stampConfig
        cfg.unit = unit
        cfg.widthValue = width
        cfg.heightValue = height
        cfg.lockAspectRatio = abs(width - height) < 0.001
        stampConfig = cfg
    }

    // MARK: - Cutout Generation & Export

    func makePreviewCutout(maxDimension: CGFloat = 320) -> NSImage? {
        guard let photo = selectedPhoto else { return nil }
        guard let cg = ImageProcessingService.renderCutout(
            sourceImage: photo.fullImage,
            config: photo.stampConfig,
            transform: photo.transform,
            maxDimensionOverride: maxDimension
        ) else {
            return nil
        }
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
    }

    func addCurrentCutoutToTray() {
        guard let photo = selectedPhoto else { return }
        guard let rendered = createCutout(for: photo) else {
            errorMessage = l10n.errCutoutRender
            return
        }
        cutouts.append(rendered)
        showStatus(l10n.cutoutAddedStatus(rendered.dimensionsLabel))
    }

    func stampAllPhotosToTray() {
        guard !photos.isEmpty else { return }
        var added = 0
        for photo in photos {
            if let rendered = createCutout(for: photo) {
                cutouts.append(rendered)
                added += 1
            }
        }
        if added > 0 {
            showStatus(l10n.cutoutsAddedStatus(added))
        }
    }

    private func createCutout(for photo: LoadedPhoto) -> SavedCutout? {
        let cfg = photo.stampConfig
        guard let cg = ImageProcessingService.renderCutout(
            sourceImage: photo.fullImage,
            config: cfg,
            transform: photo.transform
        ) else {
            return nil
        }
        let ns = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        let existingCount = cutouts.filter { $0.sourcePhotoID == photo.id }.count
        let suffix = existingCount > 0 ? " (\(existingCount + 1))" : ""
        return SavedCutout(
            id: UUID(),
            sourcePhotoID: photo.id,
            name: "\(photo.name)\(suffix)",
            cgImage: cg,
            nsImage: ns,
            widthMM: cfg.widthMM,
            heightMM: cfg.heightMM,
            dpi: cfg.safeDPI,
            shape: cfg.shape,
            shapeOptions: cfg.shapeOptions
        )
    }

    func saveCurrentCutoutAsPNG() {
        guard let photo = selectedPhoto else { return }
        let cfg = photo.stampConfig
        guard let cg = ImageProcessingService.renderCutout(
            sourceImage: photo.fullImage,
            config: cfg,
            transform: photo.transform
        ) else {
            errorMessage = l10n.errCutoutRender
            return
        }
        savePNGWithPanel(
            cgImage: cg,
            dpi: cfg.safeDPI,
            suggestedName: "\(photo.name)_stamp.png"
        )
    }

    func saveSingleCutoutAsPNG(_ cutout: SavedCutout) {
        savePNGWithPanel(
            cgImage: cutout.cgImage,
            dpi: cutout.dpi,
            suggestedName: "\(cutout.name)_stamp.png"
        )
    }

    private func savePNGWithPanel(cgImage: CGImage, dpi: Double, suggestedName: String) {
        let panel = NSSavePanel()
        panel.title = l10n.savePNGPanelTitle
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try ImageProcessingService.encodePNG(cgImage: cgImage, dpi: dpi)
                try data.write(to: url, options: .atomic)
                showStatus(l10n.savedFileStatus(url.lastPathComponent))
            } catch {
                errorMessage = l10n.errSaveFailed(error.localizedDescription)
            }
        }
    }

    func saveAllCutoutsToFolder() {
        guard !cutouts.isEmpty else { return }
        let panel = NSOpenPanel()
        panel.title = l10n.saveAllFolderTitle
        panel.prompt = l10n.saveHerePrompt
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let folderURL = panel.url {
            var savedCount = 0
            var usedNames: Set<String> = []
            do {
                for cutout in cutouts {
                    let sanitized = cutout.name
                        .replacingOccurrences(of: "/", with: "-")
                        .replacingOccurrences(of: ":", with: "-")
                    var baseName = "\(sanitized)_stamp"
                    var counter = 2
                    while usedNames.contains(baseName.lowercased()) {
                        baseName = "\(sanitized)_stamp_\(counter)"
                        counter += 1
                    }
                    usedNames.insert(baseName.lowercased())

                    let targetURL = folderURL.appendingPathComponent("\(baseName).png")
                    let data = try ImageProcessingService.encodePNG(cgImage: cutout.cgImage, dpi: cutout.dpi)
                    try data.write(to: targetURL, options: .atomic)
                    savedCount += 1
                }
                showStatus(l10n.savedBatchStatus(savedCount, folder: folderURL.lastPathComponent))
            } catch {
                errorMessage = l10n.errSaveFailed(error.localizedDescription)
            }
        }
    }

    func removeCutout(id: UUID) {
        cutouts.removeAll(where: { $0.id == id })
    }

    func duplicateCutout(_ cutout: SavedCutout) {
        let copy = SavedCutout(
            id: UUID(),
            sourcePhotoID: cutout.sourcePhotoID,
            name: "\(cutout.name) \(l10n.copySuffix)",
            cgImage: cutout.cgImage,
            nsImage: cutout.nsImage,
            widthMM: cutout.widthMM,
            heightMM: cutout.heightMM,
            dpi: cutout.dpi,
            shape: cutout.shape,
            shapeOptions: cutout.shapeOptions,
            isIncludedInPrint: cutout.isIncludedInPrint,
            printCopies: cutout.printCopies
        )
        cutouts.append(copy)
    }

    func clearAllCutouts() {
        cutouts.removeAll()
    }

    // MARK: - Print & PDF Export

    func openPrintDialog() {
        let layout = printLayout
        guard !layout.pages.isEmpty else {
            errorMessage = l10n.errNoPrintCutouts
            return
        }
        PrintService.runPrintDialog(pages: layout.pages, settings: printSettings)
    }

    func exportPrintPDF() {
        let layout = printLayout
        guard !layout.pages.isEmpty else {
            errorMessage = l10n.errNoPDFCutouts
            return
        }
        guard let pdfData = PrintPDFRenderer.renderPDF(pages: layout.pages, settings: printSettings) else {
            errorMessage = l10n.errPDFCreate
            return
        }

        let panel = NSSavePanel()
        panel.title = l10n.savePDFPanelTitle
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "Stamps_print_sheet.pdf"
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            do {
                try pdfData.write(to: url, options: .atomic)
                showStatus(l10n.savedPDFStatus(url.lastPathComponent))
            } catch {
                errorMessage = l10n.errSaveFailed(error.localizedDescription)
            }
        }
    }

    // MARK: - Status Banner

    func showStatus(_ message: String) {
        statusMessage = message
        statusDismissTask?.cancel()
        statusDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_200_000_000)
            if !Task.isCancelled {
                self?.statusMessage = nil
            }
        }
    }
}
