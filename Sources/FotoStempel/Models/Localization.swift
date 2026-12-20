import FotoStempelCore
import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case dutch = "nl"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .dutch: return "Nederlands"
        }
    }
}

struct L10n {
    let lang: AppLanguage

    private func t(_ en: String, _ nl: String) -> String {
        lang == .english ? en : nl
    }

    // Tabs & Navigation
    var tabStamp: String { t("Stamp", "Stempelen") }
    var tabPrint: String { t("Print & Preview", "Printen & Voorbeeld") }
    var openPhotos: String { t("Open Photos", "Foto's openen") }
    var openPhotosEllipsis: String { t("Open Photos...", "Foto's openen...") }
    var openPhotosTooltip: String { t("Load one or more photos (⌘O)", "Eén of meerdere foto's inladen (⌘O)") }
    var addCutout: String { t("Add Cutout", "Uitsnede toevoegen") }
    var addCutoutTooltip: String { t("Add current cutout to your collection", "Voeg de huidige uitsnede toe aan de verzameling") }
    var savePNG: String { t("Save PNG", "Bewaar PNG") }
    var savePNGTooltip: String { t("Save current cutout as transparent PNG (⌘S)", "Huidige uitsnede opslaan als transparante PNG (⌘S)") }
    var printButton: String { t("Print", "Printen") }
    var printEllipsis: String { t("Print...", "Printen...") }
    var printTooltip: String { t("Open print dialog (⌘P)", "Open het printvenster (⌘P)") }
    var aboutStamps: String { t("About Stamps", "Over Stamps") }
    var alertTitle: String { t("Notice", "Melding") }
    var ok: String { t("OK", "OK") }

    // Menu bar
    var menuSaveCurrentPNG: String { t("Save Current Cutout as PNG...", "Huidige uitsnede opslaan als PNG...") }
    var menuSaveAllPNG: String { t("Save All Cutouts as PNG...", "Alle uitsnedes opslaan als PNG...") }
    var menuExportPDF: String { t("Save Print Sheet as PDF...", "Printvel opslaan als PDF...") }
    var menuView: String { t("View", "Weergave") }
    var menuLanguage: String { t("Language", "Taal") }
    var menuZoomInView: String { t("Zoom In View", "Weergave inzoomen") }
    var menuZoomOutView: String { t("Zoom Out View", "Weergave uitzoomen") }
    var menuResetViewZoom: String { t("Reset View Zoom (100%)", "Weergave herstellen (100%)") }
    var viewZoomLabel: String { t("View", "Weergave") }
    var viewZoomTooltip: String {
        t("Zoom the whole workspace (⌘+ / ⌘− / ⌘0 or ⌘+Scroll)",
          "Zoom in op het hele werkvlak (⌘+ / ⌘− / ⌘0 of ⌘+scrollen)")
    }
    var fitViewShort: String { t("Fit", "Pas") }

    // Sidebar
    func photosHeader(_ count: Int) -> String {
        t("Photos (\(count))", "Foto's (\(count))")
    }
    var addPhotosTooltip: String { t("Add photos", "Foto's toevoegen") }
    var dropPhotosTitle: String { t("Drop photos here", "Sleep foto's hierheen") }
    var dropPhotosSubtitle: String {
        t("or click below to choose one or more photos.", "of klik op de knop hieronder om één of meerdere foto's te kiezen.")
    }
    var addPhotosButton: String { t("Add Photos...", "Foto's toevoegen...") }
    var addShort: String { t("Add", "Toevoegen") }
    var removeAllPhotosTooltip: String { t("Remove all photos", "Alle foto's verwijderen") }
    var removePhotoTooltip: String { t("Remove photo", "Foto verwijderen") }

    // Canvas
    var emptyCanvasTitle: String { t("Load one or more photos", "Laad één of meerdere foto's in") }
    var emptyCanvasSubtitle: String {
        t("Drag photos into this window or click below to start stamping.", "Sleep foto's naar dit venster of klik op de knop hieronder om te beginnen met stempelen.")
    }
    var dragModeStamp: String { t("Move Stamp", "Stempel") }
    var dragModePhoto: String { t("Move Photo", "Foto") }
    var canvasHintStamp: String {
        t("Drag inside to move stamp • Drag outside to move photo • Scroll to zoom",
          "Sleep binnen voor stempel • Sleep buiten voor foto • Scroll om te zoomen")
    }
    var canvasHintPhoto: String {
        t("Drag anywhere to move photo • Scroll to zoom",
          "Sleep overal om de foto te verplaatsen • Scroll om te zoomen")
    }
    var movingPhotoBadge: String { t("Moving photo", "Foto verplaatsen") }
    var movingStampBadge: String { t("Moving stamp", "Stempel verplaatsen") }

    // Inspector
    var stampShapeHeader: String { t("Stamp Shape", "Stempelvorm") }
    var cornerRadius: String { t("Corner Radius", "Hoekradius") }
    var pointCount: String { t("Points", "Aantal punten") }
    var pointDepth: String { t("Point Depth", "Puntdiepte") }
    var scallopCount: String { t("Scallops", "Aantal boogjes") }
    var postageNotches: String { t("Perforations", "Tandingen") }
    func specialsHeader(_ count: Int) -> String {
        t("Specials (\(count))", "Specials (\(count))")
    }
    var stampSizeHeader: String { t("Stamp Size", "Stempelgrootte") }
    var applyToAllButton: String { t("Apply to All", "Op alle foto's") }
    var applyToAllTooltip: String {
        t("Apply this photo's stamp shape & size to all loaded photos",
          "Pas de stempelvorm en -grootte van deze foto toe op alle geladen foto's")
    }
    func appliedToAllStatus(count: Int, dims: String) -> String {
        t("Applied \(dims) to all \(count) photos", "\(dims) toegepast op alle \(count) foto's")
    }
    var perPhotoBadgeHint: String { t("Per photo", "Per foto") }
    func widthLabel(_ symbol: String) -> String { t("Width (\(symbol))", "Breedte (\(symbol))") }
    func heightLabel(_ symbol: String) -> String { t("Height (\(symbol))", "Hoogte (\(symbol))") }
    var lockRatioLocked: String { t("Aspect ratio locked", "Verhouding vergrendeld") }
    var lockRatioUnlocked: String { t("Aspect ratio unlocked", "Verhouding vrij aanpasbaar") }
    var printResolution: String { t("Print Resolution", "Resolutie (print)") }
    var photoFramingHeader: String { t("Photo Framing", "Foto kaderen") }
    var reset: String { t("Reset", "Reset") }
    var zoom: String { t("Zoom", "Zoom") }
    var rotation: String { t("Rotation", "Rotatie") }
    var centerBoth: String { t("Center", "Centreer") }
    var fitPhoto: String { t("Fit Photo", "Pas foto") }
    var fillStamp: String { t("Fill Stamp", "Vul stempel") }
    var livePreviewHeader: String { t("Cutout Preview (Transparent)", "Voorbeeld uitsnede (transparant)") }
    var noPhotoSelected: String { t("No photo selected", "Geen foto geselecteerd") }

    // Cutout tray
    func cutoutsHeader(_ count: Int) -> String {
        t("Cutouts (\(count))", "Gemaakte uitsnedes (\(count))")
    }
    var stampAllPhotos: String { t("Stamp All Photos", "Alle foto's uitsnijden") }
    var stampAllPhotosTooltip: String {
        t("Create a cutout from every loaded photo using the current stamp size",
          "Maak van elke geladen foto een uitsnede met de huidige stempelgrootte")
    }
    var saveAllPNG: String { t("Save All (PNG)...", "Alles opslaan (PNG)...") }
    var printPreviewButton: String { t("Print Preview", "Printvoorbeeld") }
    var clearAllCutoutsTooltip: String { t("Clear all cutouts", "Alle uitsnedes wissen") }
    var emptyTrayHint: String {
        t("Click 'Add Cutout' to collect cutouts here for batch PNG export or printing together on one or more pages.",
          "Klik op 'Uitsnede toevoegen' om je uitsnedes hier te verzamelen voor batch-export of om ze samen op één of meer pagina's te printen.")
    }
    var saveSinglePNGTooltip: String { t("Save as transparent PNG", "Opslaan als transparante PNG") }
    var duplicateTooltip: String { t("Duplicate", "Dupliceren") }
    var deleteTooltip: String { t("Delete", "Verwijderen") }

    // Print Workspace
    var printPreviewTitle: String { t("Print Preview", "Printvoorbeeld") }
    func printSummary(pages: Int, items: Int) -> String {
        if lang == .english {
            let pWord = pages == 1 ? "page" : "pages"
            let cWord = items == 1 ? "cutout" : "cutouts"
            return "\(pages) \(pWord) • \(items) \(cWord)"
        } else {
            let pWord = pages == 1 ? "pagina" : "pagina's"
            let cWord = items == 1 ? "uitsnede" : "uitsnedes"
            return "\(pages) \(pWord) • \(items) \(cWord)"
        }
    }
    func pageFooter(page: Int, total: Int, count: Int) -> String {
        if lang == .english {
            let cWord = count == 1 ? "cutout" : "cutouts"
            return "Page \(page) of \(total)  •  \(count) \(cWord)"
        } else {
            let cWord = count == 1 ? "uitsnede" : "uitsnedes"
            return "Pagina \(page) van \(total)  •  \(count) \(cWord)"
        }
    }
    var showMarginGuide: String { t("Margin guides", "Marge-hulplijn") }
    var emptyPrintTitle: String { t("No cutouts in print preview yet", "Nog geen uitsnedes voor het printvoorbeeld") }
    var emptyPrintSubtitle: String {
        t("Create one or more cutouts in the 'Stamp' tab, or stamp all loaded photos in one click.",
          "Maak eerst één of meerdere uitsnedes in het tabblad 'Stempelen', of stempel alle geladen foto's direct met één klik.")
    }
    var backToStamp: String { t("Back to Stamp", "Terug naar Stempelen") }
    var stampAllNow: String { t("Stamp All Photos Now", "Alle foto's nu uitsnijden") }
    var pageSettingsHeader: String { t("Page Settings", "Pagina-instellingen") }
    var paperSizeLabel: String { t("Paper Size", "Papierformaat") }
    var orientationLabel: String { t("Orientation", "Oriëntatie") }
    var pageMarginLabel: String { t("Page Margin", "Paginamarge") }
    var spacingLabel: String { t("Spacing", "Tussenruimte") }
    var centerOnPageToggle: String { t("Center on page", "Gecentreerd op pagina") }
    var cutLinesToggle: String { t("Print cut lines (dashed)", "Kniprand (stippellijn) printen") }
    var addAllPhotosShort: String { t("+ All photos", "+ Alle foto's") }
    var noCutoutsYet: String { t("No cutouts added yet.", "Nog geen uitsnedes toegevoegd.") }
    var oversizedWarning: String {
        t("One or more cutouts are larger than the printable area and were automatically scaled to fit.",
          "Eén of meer uitsnedes zijn groter dan het afdrukbare gebied en zijn automatisch passend geschaald.")
    }
    var saveAsPDFEllipsis: String { t("Save as PDF...", "Opslaan als PDF...") }

    // Panels & Status Messages
    var openPanelTitle: String { t("Select Photos", "Foto's selecteren") }
    var openPanelMessage: String { t("Choose one or more photos to load", "Kies één of meerdere foto's om in te laden") }
    var savePNGPanelTitle: String { t("Save Cutout as Transparent PNG", "Uitsnede opslaan als transparante PNG") }
    var saveAllFolderTitle: String { t("Choose Folder for Transparent PNGs", "Kies map voor alle transparante PNG's") }
    var saveHerePrompt: String { t("Save Here", "Hier opslaan") }
    var savePDFPanelTitle: String { t("Save Print Sheet as PDF", "Printvel opslaan als PDF") }

    func loadedPhotosStatus(_ count: Int) -> String {
        if lang == .english {
            return count == 1 ? "Loaded 1 photo" : "Loaded \(count) photos"
        }
        return count == 1 ? "1 foto ingeladen" : "\(count) foto's ingeladen"
    }
    func failedToLoad(_ names: String) -> String {
        t("Could not load: \(names)", "Kon niet laden: \(names)")
    }
    func cutoutAddedStatus(_ dims: String) -> String {
        t("Cutout added (\(dims))", "Uitsnede toegevoegd (\(dims))")
    }
    func cutoutsAddedStatus(_ count: Int) -> String {
        if lang == .english {
            return count == 1 ? "1 cutout added" : "\(count) cutouts added"
        }
        return count == 1 ? "1 uitsnede toegevoegd" : "\(count) uitsnedes toegevoegd"
    }
    func savedFileStatus(_ name: String) -> String {
        t("Saved: \(name)", "Opgeslagen: \(name)")
    }
    func savedBatchStatus(_ count: Int, folder: String) -> String {
        t("Saved \(count) PNG files in \(folder)", "\(count) PNG-bestanden opgeslagen in \(folder)")
    }
    func savedPDFStatus(_ name: String) -> String {
        t("PDF saved: \(name)", "PDF opgeslagen: \(name)")
    }
    var errCutoutRender: String { t("Could not render cutout.", "Kon de uitsnede niet renderen.") }
    func errSaveFailed(_ reason: String) -> String { t("Save failed: \(reason)", "Opslaan mislukt: \(reason)") }
    var errNoPrintCutouts: String {
        t("Add one or more cutouts before printing.", "Voeg eerst één of meer uitsnedes toe voordat je gaat printen.")
    }
    var errNoPDFCutouts: String {
        t("No cutouts selected to export as PDF.", "Geen uitsnedes geselecteerd om als PDF op te slaan.")
    }
    var errPDFCreate: String { t("Could not create PDF document.", "Kon het PDF-bestand niet aanmaken.") }
    var copySuffix: String { t("copy", "kopie") }

    // Shapes, Paper sizes & Orientations
    func shapeName(_ kind: StampShapeKind) -> String {
        switch kind {
        case .rectangle: return t("Square", "Vierkant")
        case .roundedRectangle: return t("Rounded", "Afgerond")
        case .ellipse: return t("Circle / Oval", "Cirkel / Ovaal")
        case .triangle: return t("Triangle", "Driehoek")
        case .star: return t("Star", "Ster")
        case .heart: return t("Heart", "Hart")
        case .hexagon: return t("Hexagon", "Zeshoek")
        case .diamond: return t("Diamond", "Ruit")
        case .postageStamp: return t("Stamp", "Postzegel")
        case .ticket: return t("Ticket", "Ticket")
        case .arch: return t("Arch", "Boog")
        case .scallopedBadge: return t("Seal", "Zegel")
        case .cloud: return t("Cloud", "Wolk")
        case .clover: return t("Clover", "Klaver")
        case .shield: return t("Shield", "Schild")
        case .speechBubble: return t("Bubble", "Ballon")
        case .tag: return t("Tag", "Label")
        case .teardrop: return t("Drop", "Druppel")
        case .banner: return t("Banner", "Vaandel")
        case .octagon: return t("Octagon", "Achthoek")
        }
    }

    func paperSizeName(_ size: PaperSize) -> String {
        switch size {
        case .a4: return "A4 (210 × 297 mm)"
        case .a5: return "A5 (148 × 210 mm)"
        case .letter: return "US Letter (216 × 279 mm)"
        case .photo10x15: return t("Photo 10 × 15 cm", "Foto 10 × 15 cm")
        case .photo13x18: return t("Photo 13 × 18 cm", "Foto 13 × 18 cm")
        }
    }

    func orientationName(_ orientation: PageOrientation) -> String {
        switch orientation {
        case .portrait: return t("Portrait", "Staand")
        case .landscape: return t("Landscape", "Liggend")
        }
    }

    // About Stamps
    var aboutTagline: String {
        t("Precision shape cutouts with transparent PNG export and multi-page printing.",
          "Maatvaste foto-uitsnedes met transparante PNG-export en printvoorbeeld.")
    }
    var aboutCredit: String {
        t("Made by Radiotechniman • 2026 • The Netherlands",
          "Gemaakt door Radiotechniman • 2026 • Nederland")
    }
    var aboutVersion: String { t("Version 1.0", "Versie 1.0") }
    var closeButton: String { t("Close", "Sluiten") }
}
