import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct PhotoSidebarView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var isDropTargeted = false

    var body: some View {
        let l10n = viewModel.l10n

        VStack(spacing: 0) {
            HStack {
                Label(l10n.photosHeader(viewModel.photos.count), systemImage: "photo.on.rectangle.angled")
                    .font(.headline)
                Spacer()
                Button {
                    viewModel.openPhotosPanel()
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderless)
                .help(l10n.addPhotosTooltip)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()

            if viewModel.photos.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 34))
                        .foregroundStyle(.secondary)
                    Text(l10n.dropPhotosTitle)
                        .font(.subheadline.weight(.medium))
                    Text(l10n.dropPhotosSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                    Button(l10n.addPhotosButton) {
                        viewModel.openPhotosPanel()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(viewModel.photos) { photo in
                            PhotoRowView(
                                photo: photo,
                                isSelected: photo.id == viewModel.selectedPhotoID,
                                deleteTooltip: l10n.removePhotoTooltip,
                                onSelect: { viewModel.selectedPhotoID = photo.id },
                                onDelete: { viewModel.removePhoto(id: photo.id) }
                            )
                        }
                    }
                    .padding(8)
                }

                Divider()

                HStack {
                    Button {
                        viewModel.openPhotosPanel()
                    } label: {
                        Label(l10n.addShort, systemImage: "plus")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Spacer()

                    Button(role: .destructive) {
                        viewModel.clearAllPhotos()
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .help(l10n.removeAllPhotosTooltip)
                }
                .padding(10)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 0)
                .fill(isDropTargeted ? Color.accentColor.opacity(0.12) : Color.clear)
        )
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    .padding(6)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleFileDrop(providers: providers)
        }
    }

    private func handleFileDrop(providers: [NSItemProvider]) -> Bool {
        let group = DispatchGroup()
        var urls: [URL] = []
        let lock = NSLock()

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                if let data = item as? Data,
                   let url = URL(dataRepresentation: data, relativeTo: nil) {
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                } else if let url = item as? URL {
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                }
            }
        }

        group.notify(queue: .main) {
            viewModel.loadPhotos(from: urls)
        }
        return !providers.isEmpty
    }
}

private struct PhotoRowView: View {
    let photo: LoadedPhoto
    let isSelected: Bool
    let deleteTooltip: String
    let onSelect: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: photo.previewNSImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(photo.name)
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
                    .lineLimit(1)
                    .truncationMode(.middle)
                HStack(spacing: 4) {
                    StampSwiftUIShape(kind: photo.stampConfig.shape, options: photo.stampConfig.shapeOptions)
                        .fill(Color.accentColor.opacity(0.85))
                        .frame(width: 9, height: 9)
                    Text(photo.stampSummaryBadge)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 4)

            if isHovering || isSelected {
                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(deleteTooltip)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.18) : (isHovering ? Color.primary.opacity(0.06) : Color.clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.accentColor.opacity(0.6) : Color.clear, lineWidth: 1.5)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
