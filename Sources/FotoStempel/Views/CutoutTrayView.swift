import SwiftUI

struct CutoutTrayView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        let l10n = viewModel.l10n

        VStack(spacing: 0) {
            Divider()

            HStack(spacing: 10) {
                Label(l10n.cutoutsHeader(viewModel.cutouts.count), systemImage: "square.stack.3d.up")
                    .font(.subheadline.weight(.semibold))

                Spacer()

                if viewModel.photos.count > 1 {
                    Button {
                        viewModel.stampAllPhotosToTray()
                    } label: {
                        Label(l10n.stampAllPhotos, systemImage: "rectangle.stack.badge.plus")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help(l10n.stampAllPhotosTooltip)
                }

                if !viewModel.cutouts.isEmpty {
                    Button {
                        viewModel.saveAllCutoutsToFolder()
                    } label: {
                        Label(l10n.saveAllPNG, systemImage: "folder.badge.plus")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button {
                        viewModel.activeTab = .print
                    } label: {
                        Label(l10n.printPreviewButton, systemImage: "printer")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    Button(role: .destructive) {
                        viewModel.clearAllCutouts()
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .help(l10n.clearAllCutoutsTooltip)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlBackgroundColor))

            if viewModel.cutouts.isEmpty {
                HStack {
                    Text(l10n.emptyTrayHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
            } else {
                ScrollView(.horizontal, showsIndicators: true) {
                    LazyHStack(spacing: 10) {
                        ForEach(viewModel.cutouts) { cutout in
                            CutoutCardView(
                                cutout: cutout,
                                l10n: l10n,
                                onSavePNG: { viewModel.saveSingleCutoutAsPNG(cutout) },
                                onDuplicate: { viewModel.duplicateCutout(cutout) },
                                onDelete: { viewModel.removeCutout(id: cutout.id) }
                            )
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                }
                .frame(height: 118)
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
    }
}

private struct CutoutCardView: View {
    let cutout: SavedCutout
    let l10n: L10n
    let onSavePNG: () -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                ZStack {
                    CheckerboardView(tileSize: 6)
                    Image(nsImage: cutout.nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(5)
                }
                .frame(width: 78, height: 68)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(Color.primary.opacity(0.16), lineWidth: 1)
                )

                if isHovering {
                    HStack(spacing: 2) {
                        Button(action: onSavePNG) {
                            Image(systemName: "square.and.arrow.down")
                                .font(.system(size: 10, weight: .semibold))
                                .padding(4)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .help(l10n.saveSinglePNGTooltip)

                        Button(action: onDuplicate) {
                            Image(systemName: "plus.square.on.square")
                                .font(.system(size: 10, weight: .semibold))
                                .padding(4)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .help(l10n.duplicateTooltip)

                        Button(action: onDelete) {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.red)
                                .padding(4)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .help(l10n.deleteTooltip)
                    }
                    .padding(3)
                }
            }

            Text(cutout.name)
                .font(.caption2)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: 82)

            Text(cutout.dimensionsLabel)
                .font(.system(size: 9.5).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
