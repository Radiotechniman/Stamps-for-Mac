import FotoStempelCore
import SwiftUI

struct PrintWorkspaceView: View {
    @ObservedObject var viewModel: AppViewModel

    @State private var previewScale: CGFloat = 1.0
    @State private var showMarginGuides: Bool = true

    var body: some View {
        let layout = viewModel.printLayout
        let l10n = viewModel.l10n

        HSplitView {
            VStack(spacing: 0) {
                previewToolbar(layout: layout, l10n: l10n)
                Divider()

                ZStack {
                    Color(NSColor(calibratedWhite: 0.22, alpha: 1.0))

                    if layout.pages.isEmpty {
                        emptyPrintPreview(l10n: l10n)
                    } else {
                        ScrollView([.vertical, .horizontal]) {
                            LazyVStack(spacing: 28) {
                                ForEach(layout.pages) { page in
                                    VStack(spacing: 8) {
                                        PrintPagePreviewCard(
                                            page: page,
                                            settings: viewModel.printSettings,
                                            scale: previewScale,
                                            showMarginGuides: showMarginGuides
                                        )

                                        Text(l10n.pageFooter(page: page.pageIndex + 1, total: layout.pages.count, count: page.placements.count))
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.75))
                                    }
                                }
                            }
                            .padding(32)
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .frame(minWidth: 460, maxWidth: .infinity, maxHeight: .infinity)

            printInspector(layout: layout, l10n: l10n)
                .frame(minWidth: 290, idealWidth: 315, maxWidth: 360)
        }
    }

    private func previewToolbar(layout: PrintLayoutResult, l10n: L10n) -> some View {
        HStack(spacing: 12) {
            Label(
                layout.pages.isEmpty
                    ? l10n.printPreviewTitle
                    : l10n.printSummary(pages: layout.pages.count, items: layout.totalItemsPlaced),
                systemImage: "doc.plaintext"
            )
            .font(.subheadline.weight(.medium))

            Spacer()

            Toggle(l10n.showMarginGuide, isOn: $showMarginGuides)
                .toggleStyle(.checkbox)
                .controlSize(.small)

            Divider()
                .frame(height: 16)

            HStack(spacing: 6) {
                Button {
                    previewScale = max(0.5, previewScale - 0.15)
                } label: {
                    Image(systemName: "minus.magnifyingglass")
                }
                .buttonStyle(.borderless)

                Text("\(Int((previewScale * 100).rounded()))%")
                    .font(.caption.monospacedDigit())
                    .frame(width: 40)

                Button {
                    previewScale = min(2.0, previewScale + 0.15)
                } label: {
                    Image(systemName: "plus.magnifyingglass")
                }
                .buttonStyle(.borderless)

                Button("100%") {
                    previewScale = 1.0
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor))
    }

    private func emptyPrintPreview(l10n: L10n) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "printer.dotmatrix")
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.6))
            Text(l10n.emptyPrintTitle)
                .font(.headline)
                .foregroundStyle(.white)
            Text(l10n.emptyPrintSubtitle)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)

            HStack(spacing: 10) {
                Button(l10n.backToStamp) {
                    viewModel.activeTab = .stamp
                }
                .buttonStyle(.bordered)
                .tint(.white)

                if !viewModel.photos.isEmpty {
                    Button(l10n.stampAllNow) {
                        viewModel.stampAllPhotosToTray()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(32)
    }

    private func printInspector(layout: PrintLayoutResult, l10n: L10n) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(l10n.pageSettingsHeader, systemImage: "doc.badge.gearshape")
                            .font(.headline)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(l10n.paperSizeLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Picker("", selection: $viewModel.printSettings.paperSize) {
                                ForEach(PaperSize.allCases) { size in
                                    Text(l10n.paperSizeName(size)).tag(size)
                                }
                            }
                            .labelsHidden()
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(l10n.orientationLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Picker("", selection: $viewModel.printSettings.orientation) {
                                ForEach(PageOrientation.allCases) { orientation in
                                    Text(l10n.orientationName(orientation)).tag(orientation)
                                }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(l10n.pageMarginLabel)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(Int(viewModel.printSettings.marginMM.rounded())) mm")
                                    .font(.caption.monospacedDigit())
                            }
                            Slider(value: $viewModel.printSettings.marginMM, in: 0...40, step: 1)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(l10n.spacingLabel)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(Int(viewModel.printSettings.spacingMM.rounded())) mm")
                                    .font(.caption.monospacedDigit())
                            }
                            Slider(value: $viewModel.printSettings.spacingMM, in: 0...30, step: 1)
                        }

                        Toggle(l10n.centerOnPageToggle, isOn: $viewModel.printSettings.centerOnPage)
                        Toggle(l10n.cutLinesToggle, isOn: $viewModel.printSettings.showCutLines)
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label(l10n.cutoutsHeader(viewModel.cutouts.count), systemImage: "square.stack.3d.up")
                                .font(.headline)
                            Spacer()
                            if !viewModel.photos.isEmpty {
                                Button(l10n.addAllPhotosShort) {
                                    viewModel.stampAllPhotosToTray()
                                }
                                .buttonStyle(.borderless)
                                .font(.caption)
                            }
                        }

                        if viewModel.cutouts.isEmpty {
                            Text(l10n.noCutoutsYet)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            VStack(spacing: 6) {
                                ForEach($viewModel.cutouts) { $cutout in
                                    HStack(spacing: 8) {
                                        Toggle("", isOn: $cutout.isIncludedInPrint)
                                            .labelsHidden()

                                        ZStack {
                                            CheckerboardView(tileSize: 4)
                                            Image(nsImage: cutout.nsImage)
                                                .resizable()
                                                .aspectRatio(contentMode: .fit)
                                                .padding(2)
                                        }
                                        .frame(width: 34, height: 34)
                                        .clipShape(RoundedRectangle(cornerRadius: 5))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 5)
                                                .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                                        )

                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(cutout.name)
                                                .font(.caption.weight(.medium))
                                                .lineLimit(1)
                                            Text(cutout.dimensionsLabel)
                                                .font(.caption2.monospacedDigit())
                                                .foregroundStyle(.secondary)
                                        }

                                        Spacer(minLength: 4)

                                        Stepper(value: $cutout.printCopies, in: 1...50) {
                                            Text("\(cutout.printCopies)×")
                                                .font(.caption.monospacedDigit().weight(.medium))
                                                .frame(minWidth: 24, alignment: .trailing)
                                        }
                                        .controlSize(.small)
                                        .disabled(!cutout.isIncludedInPrint)
                                    }
                                    .padding(6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 7)
                                            .fill(Color.primary.opacity(0.04))
                                    )
                                }
                            }
                        }
                    }

                    if layout.hasOversizedItems {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text(l10n.oversizedWarning)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.orange.opacity(0.12))
                        )
                    }
                }
                .padding(14)
            }

            Divider()

            VStack(spacing: 8) {
                Button {
                    viewModel.openPrintDialog()
                } label: {
                    Label(l10n.printEllipsis, systemImage: "printer.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(layout.pages.isEmpty)

                Button {
                    viewModel.exportPrintPDF()
                } label: {
                    Label(l10n.saveAsPDFEllipsis, systemImage: "doc.richtext")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .disabled(layout.pages.isEmpty)
            }
            .padding(14)
            .background(Color(NSColor.controlBackgroundColor))
        }
        .background(Color(NSColor.windowBackgroundColor))
    }
}

private struct PrintPagePreviewCard: View {
    let page: PrintPageLayout
    let settings: PrintSettings
    let scale: CGFloat
    let showMarginGuides: Bool

    private let basePointsPerMM: CGFloat = 2.4

    var body: some View {
        let ppmm = basePointsPerMM * scale
        let pageW = page.pageSizeMM.width * ppmm
        let pageH = page.pageSizeMM.height * ppmm

        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color.white)

            if showMarginGuides {
                Rectangle()
                    .stroke(Color.blue.opacity(0.28), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                    .frame(
                        width: page.printableRectMM.width * ppmm,
                        height: page.printableRectMM.height * ppmm
                    )
                    .offset(
                        x: page.printableRectMM.minX * ppmm,
                        y: page.printableRectMM.minY * ppmm
                    )
            }

            ForEach(page.placements) { placement in
                let rect = CGRect(
                    x: placement.rectMM.minX * ppmm,
                    y: placement.rectMM.minY * ppmm,
                    width: placement.rectMM.width * ppmm,
                    height: placement.rectMM.height * ppmm
                )

                ZStack {
                    Image(nsImage: NSImage(
                        cgImage: placement.cgImage,
                        size: NSSize(width: placement.cgImage.width, height: placement.cgImage.height)
                    ))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: rect.width, height: rect.height)

                    if settings.showCutLines {
                        StampSwiftUIShape(kind: placement.shape, options: placement.shapeOptions)
                            .stroke(
                                Color(white: 0.45, opacity: 0.85),
                                style: StrokeStyle(lineWidth: max(0.7, 0.6 * scale), dash: [4 * scale, 3 * scale])
                            )
                            .frame(width: rect.width, height: rect.height)
                    }
                }
                .offset(x: rect.minX, y: rect.minY)
            }
        }
        .frame(width: pageW, height: pageH)
        .shadow(color: .black.opacity(0.38), radius: 14, y: 6)
    }
}
